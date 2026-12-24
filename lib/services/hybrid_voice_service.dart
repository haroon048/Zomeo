import 'dart:async';

import '../core/agora_config.dart';
import '../models/room_member.dart';
import 'voice_service.dart';
import 'agora_voice_service.dart';

/// Voice engine router: Agora RTC when configured (see
/// [AgoraConfig]), otherwise the free WebRTC mesh. If Agora join
/// or connection fails mid-room, it falls back to WebRTC for that
/// room instead of leaving the room silent.
class HybridVoiceService {
  HybridVoiceService({bool? preferAgora})
    : _preferAgora = preferAgora ?? AgoraConfig.isConfigured {
    _webrtc.onStatus = (status, error) {
      if (!_usingAgora) onStatus?.call(status, error);
    };
    _webrtc.onSpeaking = (uids) {
      if (!_usingAgora) onSpeaking?.call(uids);
    };
    _webrtc.onSpeakingLevels = (levels) {
      if (!_usingAgora) onSpeakingLevels?.call(levels);
    };
    _agora.onStatus = (status, error) {
      if (!_usingAgora) return;
      if (status == VoiceStatus.error) {
        _lastAgoraError = error;
        // During the initial start() the return value already
        // drives the WebRTC fallback. Falling back here too raced
        // two WebRTC starts against each other and left peers 0.
        if (_agoraLive) unawaited(_fallbackToWebRtc());
        return;
      }
      onStatus?.call(status, error);
    };
    _agora.onSpeaking = (uids) {
      if (_usingAgora) onSpeaking?.call(uids);
    };
    _agora.onSpeakingLevels = (levels) {
      if (_usingAgora) onSpeakingLevels?.call(levels);
    };
  }

  final bool _preferAgora;
  final VoiceService _webrtc = VoiceService();
  final AgoraVoiceService _agora = AgoraVoiceService();

  void Function(VoiceStatus status, String? error)? onStatus;
  void Function(Set<String> speakingUids)? onSpeaking;
  void Function(Map<String, double> speakingLevels)? onSpeakingLevels;

  bool _usingAgora = false;
  bool _agoraLive = false;
  String? _lastAgoraError;
  bool _fellBack = false;
  int _generation = 0;
  String? _roomId;
  String? _myUid;
  List<RoomMember> _lastMembers = [];
  bool _hasMemberUpdate = false;
  bool _lastSeated = false;
  bool _lastMuted = true;
  bool _lastRequestPermission = false;

  bool get usingAgora => _usingAgora;
  VoiceStatus get status => _usingAgora ? _agora.status : _webrtc.status;
  String? get roomId => _roomId;
  bool get speakerOn => _usingAgora ? _agora.speakerOn : _webrtc.speakerOn;
  String get diagnostic {
    if (_usingAgora) {
      return _lastAgoraError == null
          ? _agora.diagnostic
          : '${_agora.diagnostic}; earlier Agora error $_lastAgoraError';
    }
    final agoraNote = _lastAgoraError != null
        ? 'Agora failed ($_lastAgoraError), WebRTC fallback'
        : AgoraConfig.buildDiagnostic;
    return '$agoraNote; ${_webrtc.diagnostic}';
  }

  Future<void> start(String roomId, String myUid) async {
    final generation = ++_generation;
    _roomId = roomId;
    _myUid = myUid;
    _fellBack = false;
    // Always tear down BOTH engines first. After a mid-room fallback
    // the WebRTC engine holds an open mic track and live peers in the
    // old room; starting Agora on top of it left two engines fighting
    // over the microphone and voice went silent on the next join.
    // The seat/member state lives here and is replayed below, so
    // stopping both loses nothing.
    await _webrtc.stop();
    await _agora.stop();
    if (generation != _generation) return;
    if (_preferAgora) {
      _usingAgora = true;
      _agoraLive = false;
      final ok = await _agora.start(roomId, myUid);
      if (generation != _generation) return;
      if (ok) {
        _agoraLive = true;
        await _replayMembers();
        return;
      }
      _usingAgora = false;
      _fellBack = true;
    }
    if (generation != _generation) return;
    await _webrtc.start(roomId, myUid);
    if (generation != _generation) return;
    // The initial-Agora-failure path used to skip this replay, so the
    // WebRTC fallback started with no members and sat at peers 0/0
    // (voice neither way) until some later member change arrived.
    await _replayMembers();
  }

  /// Re-send the latest seat/member state to whichever engine is
  /// live. Updates that arrive while an engine is still starting
  /// (Agora join, WebRTC init) only update the stored state, so the
  /// engine must be told again once it is actually up. Replay even
  /// with an empty member list when seated: publish depends on the
  /// local seat flag, not on the list being non-empty.
  Future<void> _replayMembers() async {
    if (!_hasMemberUpdate && !_lastSeated) return;
    if (_usingAgora) {
      await _agora.updateMembers(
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
    if (!_usingAgora || _fellBack || _roomId == null || _myUid == null) {
      return;
    }
    _fellBack = true;
    _usingAgora = false;
    _agoraLive = false;
    await _agora.stop();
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
    if (_usingAgora) {
      return _agora.updateMembers(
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
    if (_usingAgora) {
      _agora.setMuted(muted);
    } else {
      _webrtc.setMuted(muted);
    }
  }

  Future<void> setSpeakerphone(bool on) {
    return _usingAgora
        ? _agora.setSpeakerphone(on)
        : _webrtc.setSpeakerphone(on);
  }

  Future<void> stop() async {
    _generation++;
    _roomId = null;
    _myUid = null;
    _lastMembers = [];
    _hasMemberUpdate = false;
    _lastSeated = false;
    _lastMuted = true;
    _usingAgora = false;
    _agoraLive = false;
    // Stop both: a start may still be in flight on the other engine,
    // and a leaked native session/mic track silences the next join.
    await _agora.stop();
    await _webrtc.stop();
  }

  void dispose() {
    _webrtc.dispose();
    _agora.dispose();
  }
}
