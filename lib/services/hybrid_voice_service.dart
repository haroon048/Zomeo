import 'dart:async';

import 'package:http/http.dart' as http;

import '../core/livekit_config.dart';
import '../models/room_member.dart';
import 'voice_service.dart';
import 'livekit_voice_service.dart';

/// Voice engine router: LiveKit Cloud when configured (see
/// [LiveKitConfig]), otherwise the free WebRTC mesh.
///
/// Split-brain guard: when LiveKit is configured, a LiveKit
/// failure must NOT silently drop this phone to WebRTC while the
/// other phone stays on LiveKit — that left both sides silent
/// with no error shown. Instead the failure surfaces as a clear
/// voice error with a Retry voice action that re-joins LiveKit.
/// WebRTC is only used when LiveKit is not configured in the
/// build at all, so every phone in the room uses one engine.
class HybridVoiceService {
  HybridVoiceService({bool? preferLiveKit})
    : _preferLiveKit = preferLiveKit ?? LiveKitConfig.isConfigured {
    _webrtc.onStatus = (status, error) {
      if (!_usingLiveKit) onStatus?.call(status, error);
    };
    _webrtc.onSpeaking = (uids) {
      if (!_usingLiveKit) onSpeaking?.call(uids);
    };
    _webrtc.onSpeakingLevels = (levels) {
      if (!_usingLiveKit) onSpeakingLevels?.call(levels);
    };
    _livekit.onStatus = (status, error) {
      if (!_usingLiveKit) return;
      if (status == VoiceStatus.error) {
        _lastLiveKitError = error;
        onStatus?.call(
          VoiceStatus.error,
          'Voice could not connect. Please tap Retry voice.',
        );
        return;
      }
      onStatus?.call(status, error);
    };
    _livekit.onSpeaking = (uids) {
      if (_usingLiveKit) onSpeaking?.call(uids);
    };
    _livekit.onSpeakingLevels = (levels) {
      if (_usingLiveKit) onSpeakingLevels?.call(levels);
    };
    _livekit.onDiagnostic = (diagnostic) {
      if (_usingLiveKit || _preferLiveKit) onDiagnostic?.call(diagnostic);
    };
  }

  final bool _preferLiveKit;
  final VoiceService _webrtc = VoiceService();
  final LiveKitVoiceService _livekit = LiveKitVoiceService();

  void Function(VoiceStatus status, String? error)? onStatus;
  void Function(Set<String> speakingUids)? onSpeaking;
  void Function(Map<String, double> speakingLevels)? onSpeakingLevels;
  void Function(String diagnostic)? onDiagnostic;

  bool _usingLiveKit = false;
  String? _lastLiveKitError;
  bool _fellBack = false;
  int _generation = 0;
  String? _roomId;
  String? _myUid;
  List<RoomMember> _lastMembers = [];
  bool _hasMemberUpdate = false;
  bool _lastSeated = false;
  bool _lastMuted = true;
  bool _lastHostMuted = false;
  bool _lastRequestPermission = false;

  bool get usingLiveKit => _usingLiveKit;
  VoiceStatus get status => _usingLiveKit ? _livekit.status : _webrtc.status;
  String? get roomId => _roomId;
  bool get speakerOn => _usingLiveKit ? _livekit.speakerOn : _webrtc.speakerOn;
  String get diagnostic {
    if (_usingLiveKit) {
      return _lastLiveKitError == null
          ? _livekit.diagnostic
          : '${_livekit.diagnostic}; earlier LiveKit error $_lastLiveKitError';
    }
    final livekitNote = _lastLiveKitError != null
        ? 'LiveKit failed ($_lastLiveKitError), retry voice needed'
        : LiveKitConfig.buildDiagnostic;
    return '$livekitNote; ${_webrtc.diagnostic}';
  }

  Future<void> start(String roomId, String myUid) async {
    final generation = ++_generation;
    _roomId = roomId;
    _myUid = myUid;
    _fellBack = false;
    // Always tear down BOTH engines first. After a mid-room fallback
    // the WebRTC engine holds an open mic track and live peers in the
    // old room; starting LiveKit on top of it left two engines fighting
    // over the microphone and voice went silent on the next join.
    // The seat/member state lives here and is replayed below, so
    // stopping both loses nothing.
    // Route seat/mute updates to LiveKit from the first moment of
    // start. Updates arriving while the engines stop used to go to
    // the idle WebRTC engine, then replay had to repair the race.
    _usingLiveKit = _preferLiveKit;
    await _webrtc.stop();
    await _livekit.stop();
    if (generation != _generation) return;
    if (_preferLiveKit) {
      _usingLiveKit = true;
      unawaited(_prewarmTokenServer());
      final ok = await _livekit.start(
        roomId,
        myUid,
        initialSeated: _hasMemberUpdate && _lastSeated,
        initialMuted: _hasMemberUpdate ? _lastMuted : true,
        initialHostMuted: _hasMemberUpdate && _lastHostMuted,
      );
      if (generation != _generation) return;
      if (ok) {
        await _replayMembers();
        return;
      }
      // No silent WebRTC fallback: the other phone is on LiveKit,
      // so WebRTC here would be silent both ways with no error.
      _fellBack = true;
      onStatus?.call(
        VoiceStatus.error,
        'Voice could not connect. Please tap Retry voice.',
      );
      return;
    }
    if (generation != _generation) return;
    await _webrtc.start(roomId, myUid);
    if (generation != _generation) return;
    // The initial-LiveKit-failure path used to skip this replay, so the
    // WebRTC fallback started with no members and sat at peers 0/0
    // (voice neither way) until some later member change arrived.
    await _replayMembers();
  }

  /// Re-send the latest seat/member state to whichever engine is
  /// live. Updates that arrive while an engine is still starting
  /// (LiveKit join, WebRTC init) only update the stored state, so the
  /// engine must be told again once it is actually up. Replay even
  /// with an empty member list when seated: publish depends on the
  /// local seat flag, not on the list being non-empty.
  Future<void> _replayMembers() async {
    if (!_hasMemberUpdate && !_lastSeated) return;
    if (_usingLiveKit) {
      await _livekit.updateMembers(
        _lastMembers,
        localSeated: _lastSeated,
        localMuted: _lastMuted,
        requestPermission: _lastRequestPermission,
        hostMuted: _lastHostMuted,
      );
    } else {
      await _webrtc.updateMembers(
        _lastMembers,
        localSeated: _lastSeated,
        localMuted: _lastMuted,
        requestPermission: _lastRequestPermission,
        hostMuted: _lastHostMuted,
      );
    }
  }

  /// Wake a sleeping free token server before the first token
  /// request, so cold start overlaps the join instead of adding
  /// to it. Fire-and-forget; the token retry still covers a slow
  /// wake.
  Future<void> _prewarmTokenServer() async {
    final uri = LiveKitConfig.healthUri;
    if (uri == null) return;
    try {
      await http.get(uri).timeout(const Duration(seconds: 20));
    } catch (_) {}
  }

  /// User-tapped recovery after a LiveKit failure: re-join the
  /// same room on LiveKit and replay seat/member state.
  Future<void> retryVoice() async {
    final roomId = _roomId;
    final myUid = _myUid;
    if (roomId == null || myUid == null) return;
    await start(roomId, myUid);
  }

  bool get liveKitFailed => _preferLiveKit && _fellBack;

  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
    bool hostMuted = false,
  }) {
    _lastMembers = members;
    _hasMemberUpdate = true;
    _lastSeated = localSeated;
    _lastMuted = localMuted || hostMuted;
    _lastHostMuted = hostMuted;
    _lastRequestPermission = requestPermission;
    if (_preferLiveKit) {
      _usingLiveKit = true;
      return _livekit.updateMembers(
        members,
        localSeated: localSeated,
        localMuted: localMuted,
        requestPermission: requestPermission,
        hostMuted: hostMuted,
      );
    }
    return _webrtc.updateMembers(
      members,
      localSeated: localSeated,
      localMuted: localMuted,
      requestPermission: requestPermission,
      hostMuted: hostMuted,
    );
  }

  void setMuted(bool muted) {
    // Host mute wins in the stored replay state too, so a retry
    // can never replay an unmute against a host mute.
    _lastMuted = muted || _lastHostMuted;
    muted = _lastMuted;
    if (_preferLiveKit) {
      _livekit.setMuted(muted);
    } else {
      _webrtc.setMuted(muted);
    }
  }

  Future<void> refreshAudioRoute() async {
    if (_preferLiveKit) await _livekit.refreshAudioRoute();
  }

  Future<void> setSpeakerphone(bool on) {
    return _preferLiveKit
        ? _livekit.setSpeakerphone(on)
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
    _lastHostMuted = false;
    _usingLiveKit = false;
    // Stop both: a start may still be in flight on the other engine,
    // and a leaked native session/mic track silences the next join.
    await _livekit.stop();
    await _webrtc.stop();
  }

  void dispose() {
    _webrtc.dispose();
    _livekit.dispose();
  }
}
