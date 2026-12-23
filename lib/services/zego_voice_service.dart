import 'dart:async';

import 'package:permission_handler/permission_handler.dart';
import 'package:zego_express_engine/zego_express_engine.dart';

import '../core/zego_config.dart';
import '../models/room_member.dart';
import 'voice_service.dart';

/// ZEGOCLOUD voice engine with the same surface as [VoiceService]
/// (WebRTC), so [HybridVoiceService] can swap between them.
///
/// Everyone in the room logs in to the Zego room and plays every
/// remote mic stream; a user publishes only while seated, unmuted
/// and inside the publisher limit. Muting keeps the stream alive
/// with the mic muted, so unmute is instant.
class ZegoVoiceService {
  void Function(VoiceStatus status, String? error)? onStatus;
  void Function(Set<String> speakingUids)? onSpeaking;
  void Function(Map<String, double> speakingLevels)? onSpeakingLevels;

  static bool _engineCreated = false;

  String? _roomId;
  String? _myUid;
  bool _localSeated = false;
  bool _localMuted = true;
  bool _localAllowed = false;
  bool _publishing = false;
  bool _loggedIn = false;
  bool _speakerOn = true;
  VoiceStatus _status = VoiceStatus.idle;
  final Map<String, String> _remoteStreams = {};
  final Map<String, double> _levels = {};
  int _generation = 0;
  int _publishRetries = 0;

  VoiceStatus get status => _status;
  String? get roomId => _roomId;
  bool get speakerOn => _speakerOn;
  bool get isPublishing => _publishing && !_localMuted;

  String? _lastError;
  String get diagnostic {
    final seat = _localSeated ? 'seat yes' : 'listener';
    final mic = _localMuted ? 'mic muted' : 'mic open';
    final login = _loggedIn ? 'room joined' : 'room not joined';
    final publish = _publishing ? 'publishing' : 'not publishing';
    return '${ZegoConfig.buildDiagnostic}, $login, $seat, $mic, '
        '$publish, streams ${_remoteStreams.length} remote'
        '${_lastError == null ? '' : ', last error $_lastError'}';
  }

  /// Seated publishers for Zego: muted seated users still publish a
  /// muted stream so unmute is instant. The WebRTC list excludes
  /// muted members, which meant a user who sat down muted never
  /// published at all and unmuting raced stale member data.
  static Set<String> allowedPublishers(List<RoomMember> members) {
    final seated =
        members
            .where((member) => member.online && member.seatIndex >= 0)
            .map((member) => member.uid)
            .toList()
          ..sort();
    return seated.take(15).toSet();
  }

  void _setStatus(VoiceStatus status, [String? error]) {
    _status = status;
    if (error != null) _lastError = error;
    onStatus?.call(status, error);
  }

  void _refreshStatus() {
    if (!_loggedIn) return;
    if (_localSeated && !_localMuted && !_localAllowed) {
      _setStatus(VoiceStatus.limit);
    } else if (_localMuted) {
      _setStatus(VoiceStatus.muted);
    } else {
      _setStatus(VoiceStatus.connected);
    }
  }

  /// Returns false when Zego cannot be used (not configured, login
  /// rejected, SDK error) so the caller can fall back to WebRTC.
  Future<bool> start(String roomId, String myUid,
      {bool isRetry = false}) async {
    if (!ZegoConfig.isConfigured || roomId.isEmpty || myUid.isEmpty) {
      return false;
    }
    if (_roomId == roomId && _myUid == myUid && _loggedIn) return true;
    await stop();
    final generation = ++_generation;
    _roomId = roomId;
    _myUid = myUid;
    _setStatus(VoiceStatus.connecting);
    try {
      if (!_engineCreated) {
        await ZegoExpressEngine.createEngineWithProfile(
          ZegoEngineProfile(
            ZegoConfig.appId,
            ZegoScenario.HighQualityChatroom,
            appSign: ZegoConfig.appSignValue,
          ),
        );
        _engineCreated = true;
      }
      _bindCallbacks(generation);
      final engine = ZegoExpressEngine.instance;
      await engine.enableCamera(false);
      var result = await engine.loginRoom(
        ZegoConfig.roomIdFor(roomId),
        ZegoUser(ZegoConfig.sanitizeId(myUid), myUid),
        config: ZegoRoomConfig.defaultConfig()..isUserStatusNotify = true,
      );
      for (var attempt = 0;
          result.errorCode != 0 && attempt < 2 && generation == _generation;
          attempt++) {
        await Future<void>.delayed(const Duration(seconds: 2));
        if (generation != _generation) return false;
        result = await engine.loginRoom(
          ZegoConfig.roomIdFor(roomId),
          ZegoUser(ZegoConfig.sanitizeId(myUid), myUid),
          config: ZegoRoomConfig.defaultConfig()..isUserStatusNotify = true,
        );
      }
      if (generation != _generation) return false;
      if (result.errorCode != 0) {
        _lastError = 'Zego login ${result.errorCode}';
        await stop();
        if (!isRetry) {
          // A stale native engine/session can reject every login;
          // one fresh-engine retry before giving up to WebRTC.
          await _resetEngine();
          return await start(roomId, myUid, isRetry: true);
        }
        _setStatus(VoiceStatus.error, _lastError);
        return false;
      }
      _loggedIn = true;
      _lastError = null;
      await engine.setAudioRouteToSpeaker(_speakerOn);
      await engine.startSoundLevelMonitor(
        config: ZegoSoundLevelConfig(250, true),
      );
      _refreshStatus();
      await _syncPublish();
      return true;
    } catch (error) {
      // Keep the real exception for the Settings sound log instead
      // of a bare 'Zego unavailable' that hides the cause.
      final detail = '$error';
      _lastError =
          'Zego unavailable: ${detail.length > 140 ? detail.substring(0, 140) : detail}';
      final stillCurrent = generation == _generation;
      await stop();
      if (!isRetry && stillCurrent) {
        await _resetEngine();
        return await start(roomId, myUid, isRetry: true);
      }
      _setStatus(VoiceStatus.error, _lastError);
      return false;
    }
  }

  void _bindCallbacks(int generation) {
    ZegoExpressEngine.onRoomStreamUpdate =
        (roomID, updateType, streamList, extendedData) {
          if (generation != _generation) return;
          for (final stream in streamList) {
            if (stream.user.userID == ZegoConfig.sanitizeId(_myUid ?? '')) {
              continue;
            }
            if (updateType == ZegoUpdateType.Add) {
              _remoteStreams[stream.streamID] = stream.user.userID;
              unawaited(
                ZegoExpressEngine.instance.startPlayingStream(stream.streamID),
              );
            } else {
              _remoteStreams.remove(stream.streamID);
              _levels.remove(stream.user.userID);
              unawaited(
                ZegoExpressEngine.instance.stopPlayingStream(stream.streamID),
              );
              _emitSpeaking();
            }
          }
        };
    ZegoExpressEngine.onPublisherStateUpdate =
        (streamID, state, errorCode, extendedData) {
          if (generation != _generation) return;
          if (state == ZegoPublisherState.Publishing) {
            _publishRetries = 0;
          } else if (state == ZegoPublisherState.NoPublish &&
              errorCode != 0) {
            _publishing = false;
            if (_loggedIn && _localSeated && _publishRetries < 3) {
              _publishRetries++;
              Future<void>.delayed(const Duration(seconds: 2), () {
                if (generation == _generation && _loggedIn) {
                  unawaited(_syncPublish());
                }
              });
            } else {
              _setStatus(VoiceStatus.error, 'Zego publish $errorCode');
            }
          }
        };
    ZegoExpressEngine.onPlayerStateUpdate =
        (streamID, state, errorCode, extendedData) {
          if (generation != _generation) return;
          if (state == ZegoPlayerState.NoPlay &&
              errorCode != 0 &&
              _remoteStreams.containsKey(streamID)) {
            Future<void>.delayed(const Duration(seconds: 2), () {
              if (generation == _generation &&
                  _remoteStreams.containsKey(streamID)) {
                unawaited(
                  ZegoExpressEngine.instance.startPlayingStream(streamID),
                );
              }
            });
          }
        };
    ZegoExpressEngine.onRoomStateUpdate =
        (roomID, state, errorCode, extendedData) {
          if (generation != _generation) return;
          if (state == ZegoRoomState.Disconnected && errorCode != 0) {
            _setStatus(VoiceStatus.error, 'Zego room $errorCode');
          } else if (state == ZegoRoomState.Connected) {
            _refreshStatus();
          }
        };
    ZegoExpressEngine.onCapturedSoundLevelUpdate = (soundLevel) {
      if (generation != _generation || _myUid == null) return;
      _levels[_myUid!] = isPublishing ? soundLevel / 100 : 0;
      _emitSpeaking();
    };
    ZegoExpressEngine.onRemoteSoundLevelUpdate = (soundLevels) {
      if (generation != _generation) return;
      soundLevels.forEach((streamID, level) {
        final uid = _remoteStreams[streamID];
        if (uid != null) _levels[uid] = level / 100;
      });
      _emitSpeaking();
    };
  }

  void _emitSpeaking() {
    final speaking = <String>{};
    _levels.forEach((uid, level) {
      if (VoiceService.isAudibleLevel(level)) speaking.add(uid);
    });
    onSpeaking?.call(speaking);
    onSpeakingLevels?.call(Map<String, double>.from(_levels));
  }

  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
  }) async {
    _localSeated = localSeated;
    _localMuted = localMuted;
    // Local user seated means publish: own member doc may lag
    // (online flag / seat not yet mirrored), and gating on it left
    // the mic silent with no error. Zego handles all 15 seats.
    _localAllowed = localSeated && _myUid != null;
    if (!_loggedIn) return true;
    if (requestPermission && localSeated) {
      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        _setStatus(VoiceStatus.permissionDenied, 'Microphone permission denied');
        return false;
      }
    }
    await _syncPublish();
    _refreshStatus();
    return true;
  }

  Future<void> _syncPublish() async {
    if (!_loggedIn || _myUid == null) return;
    final engine = ZegoExpressEngine.instance;
    final shouldPublish = _localSeated && _localAllowed;
    try {
      if (shouldPublish && !_publishing) {
        await engine.enableCamera(false);
        await engine.enableAudioCaptureDevice(true);
        await engine.startPublishingStream(ZegoConfig.streamIdFor(_myUid!));
        await engine.muteMicrophone(_localMuted);
        _publishing = true;
      } else if (!shouldPublish && _publishing) {
        await engine.stopPublishingStream();
        _publishing = false;
      } else if (_publishing) {
        await engine.muteMicrophone(_localMuted);
      }
    } catch (_) {
      _setStatus(VoiceStatus.error, 'Zego publish failed');
    }
  }

  void setMuted(bool muted) {
    _localMuted = muted;
    if (_loggedIn) {
      unawaited(_syncPublish());
      _refreshStatus();
    }
  }

  Future<void> setSpeakerphone(bool on) async {
    _speakerOn = on;
    if (!_loggedIn) return;
    try {
      await ZegoExpressEngine.instance.setAudioRouteToSpeaker(on);
    } catch (_) {}
  }

  Future<void> stop() async {
    _generation++;
    final wasLoggedIn = _loggedIn;
    _loggedIn = false;
    _publishing = false;
    _roomId = null;
    _myUid = null;
    _localSeated = false;
    _localMuted = true;
    _localAllowed = false;
    _remoteStreams.clear();
    _levels.clear();
    if (!wasLoggedIn || !_engineCreated) {
      _setStatus(VoiceStatus.idle);
      return;
    }
    try {
      final engine = ZegoExpressEngine.instance;
      await engine.stopPublishingStream();
      await engine.stopSoundLevelMonitor();
      await engine.logoutRoom();
    } catch (_) {}
    _setStatus(VoiceStatus.idle);
  }

  Future<void> _resetEngine() async {
    if (!_engineCreated) return;
    _engineCreated = false;
    try {
      await ZegoExpressEngine.destroyEngine();
    } catch (_) {}
  }

  void dispose() {
    unawaited(stop());
    if (_engineCreated) {
      _engineCreated = false;
      ZegoExpressEngine.onRoomStreamUpdate = null;
      ZegoExpressEngine.onPublisherStateUpdate = null;
      ZegoExpressEngine.onPlayerStateUpdate = null;
      ZegoExpressEngine.onRoomStateUpdate = null;
      ZegoExpressEngine.onCapturedSoundLevelUpdate = null;
      ZegoExpressEngine.onRemoteSoundLevelUpdate = null;
      unawaited(ZegoExpressEngine.destroyEngine());
    }
  }
}
