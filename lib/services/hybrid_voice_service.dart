import 'dart:async';

import '../core/zego_config.dart';
import '../models/room_member.dart';
import 'voice_service.dart';
import 'zego_voice_service.dart';

/// Voice engine router: ZEGOCLOUD while testing when credentials
/// are configured (see [ZegoConfig]), otherwise the free WebRTC
/// mesh. If Zego login/publish fails mid-room, it falls back to
/// WebRTC for that room instead of leaving the room silent.
class HybridVoiceService {
  HybridVoiceService({bool? preferZego})
    : _preferZego = preferZego ?? ZegoConfig.isConfigured {
    _webrtc.onStatus = (status, error) {
      if (!_usingZego) onStatus?.call(status, error);
    };
    _webrtc.onSpeaking = (uids) {
      if (!_usingZego) onSpeaking?.call(uids);
    };
    _webrtc.onSpeakingLevels = (levels) {
      if (!_usingZego) onSpeakingLevels?.call(levels);
    };
    _zego.onStatus = (status, error) {
      if (!_usingZego) return;
      if (status == VoiceStatus.error) {
        _lastZegoError = error;
        // During the initial start() the return value already
        // drives the WebRTC fallback. Falling back here too raced
        // two WebRTC starts against each other and left peers 0.
        if (_zegoLive) unawaited(_fallbackToWebRtc());
        return;
      }
      onStatus?.call(status, error);
    };
    _zego.onSpeaking = (uids) {
      if (_usingZego) onSpeaking?.call(uids);
    };
    _zego.onSpeakingLevels = (levels) {
      if (_usingZego) onSpeakingLevels?.call(levels);
    };
  }

  final bool _preferZego;
  final VoiceService _webrtc = VoiceService();
  final ZegoVoiceService _zego = ZegoVoiceService();

  void Function(VoiceStatus status, String? error)? onStatus;
  void Function(Set<String> speakingUids)? onSpeaking;
  void Function(Map<String, double> speakingLevels)? onSpeakingLevels;

  bool _usingZego = false;
  bool _zegoLive = false;
  String? _lastZegoError;
  bool _fellBack = false;
  int _generation = 0;
  String? _roomId;
  String? _myUid;
  List<RoomMember> _lastMembers = [];
  bool _hasMemberUpdate = false;
  bool _lastSeated = false;
  bool _lastMuted = true;
  bool _lastRequestPermission = false;

  bool get usingZego => _usingZego;
  VoiceStatus get status => _usingZego ? _zego.status : _webrtc.status;
  String? get roomId => _roomId;
  bool get speakerOn => _usingZego ? _zego.speakerOn : _webrtc.speakerOn;
  String get diagnostic {
    if (_usingZego) {
      return _lastZegoError == null
          ? _zego.diagnostic
          : '${_zego.diagnostic}; earlier Zego error $_lastZegoError';
    }
    final zegoNote = _lastZegoError != null
        ? 'Zego failed ($_lastZegoError), WebRTC fallback'
        : ZegoConfig.buildDiagnostic;
    return '$zegoNote; ${_webrtc.diagnostic}';
  }

  Future<void> start(String roomId, String myUid) async {
    final generation = ++_generation;
    _roomId = roomId;
    _myUid = myUid;
    _fellBack = false;
    // Always tear down BOTH engines first. After a mid-room fallback
    // the WebRTC engine holds an open mic track and live peers in the
    // old room; starting Zego on top of it left two engines fighting
    // over the microphone and voice went silent on the next join.
    // The seat/member state lives here and is replayed below, so
    // stopping both loses nothing.
    await _webrtc.stop();
    await _zego.stop();
    if (generation != _generation) return;
    if (_preferZego) {
      _usingZego = true;
      _zegoLive = false;
      final ok = await _zego.start(roomId, myUid);
      if (generation != _generation) return;
      if (ok) {
        _zegoLive = true;
        await _replayMembers();
        return;
      }
      _usingZego = false;
      _fellBack = true;
    }
    if (generation != _generation) return;
    await _webrtc.start(roomId, myUid);
    if (generation != _generation) return;
    // The initial-Zego-failure path used to skip this replay, so the
    // WebRTC fallback started with no members and sat at peers 0/0
    // (voice neither way) until some later member change arrived.
    await _replayMembers();
  }

  /// Re-send the latest seat/member state to whichever engine is
  /// live. Updates that arrive while an engine is still starting
  /// (Zego login, WebRTC init) only update the stored state, so the
  /// engine must be told again once it is actually up. Replay even
  /// with an empty member list when seated: publish depends on the
  /// local seat flag, not on the list being non-empty.
  Future<void> _replayMembers() async {
    if (!_hasMemberUpdate && !_lastSeated) return;
    if (_usingZego) {
      await _zego.updateMembers(
        _lastMembers,
        localSeated: _lastSeated,
        localMuted: _lastMuted,
        requestPermission: _lastRequestPermission,
      );
    } else {
      await _webrtc.updateMembers(
        _lastMembers,
        localSeated: _lastSeated,
        localMuted: _lastMuted,
        requestPermission: _lastRequestPermission,
      );
    }
  }

  Future<void> _fallbackToWebRtc() async {
    if (!_usingZego || _fellBack || _roomId == null || _myUid == null) {
      return;
    }
    _fellBack = true;
    _usingZego = false;
    _zegoLive = false;
    await _zego.stop();
    await _webrtc.start(_roomId!, _myUid!);
    await _replayMembers();
  }

  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
  }) {
    _lastMembers = members;
    _hasMemberUpdate = true;
    _lastSeated = localSeated;
    _lastMuted = localMuted;
    _lastRequestPermission = requestPermission;
    if (_usingZego) {
      return _zego.updateMembers(
        members,
        localSeated: localSeated,
        localMuted: localMuted,
        requestPermission: requestPermission,
      );
    }
    return _webrtc.updateMembers(
      members,
      localSeated: localSeated,
      localMuted: localMuted,
      requestPermission: requestPermission,
    );
  }

  void setMuted(bool muted) {
    _lastMuted = muted;
    if (_usingZego) {
      _zego.setMuted(muted);
    } else {
      _webrtc.setMuted(muted);
    }
  }

  Future<void> setSpeakerphone(bool on) {
    return _usingZego ? _zego.setSpeakerphone(on) : _webrtc.setSpeakerphone(on);
  }

  Future<void> stop() async {
    _generation++;
    _roomId = null;
    _myUid = null;
    _lastMembers = [];
    _hasMemberUpdate = false;
    _lastSeated = false;
    _lastMuted = true;
    _usingZego = false;
    _zegoLive = false;
    // Stop both: a start may still be in flight on the other engine,
    // and a leaked native session/mic track silences the next join.
    await _zego.stop();
    await _webrtc.stop();
  }

  void dispose() {
    _webrtc.dispose();
    _zego.dispose();
  }
}
