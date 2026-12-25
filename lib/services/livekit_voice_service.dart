import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:permission_handler/permission_handler.dart';

import '../core/livekit_config.dart';
import '../models/room_member.dart';
import 'voice_service.dart';

/// LiveKit Cloud voice engine with the same surface as
/// [VoiceService] (WebRTC), so [HybridVoiceService] can swap
/// between them.
///
/// Room model (Firebase owns seats/permissions, LiveKit owns audio):
/// - Everyone joins the room's LiveKit room and auto-subscribes to
///   all remote microphone tracks, so seated speakers are heard by
///   the whole room.
/// - Publishing is a token grant, not just a UI state: the token
///   server issues canPublish (microphone source only) only while
///   the Firestore member doc holds a mic seat. Audience tokens are
///   subscribe-only, so a listener can never leak mic audio.
/// - Taking or leaving a seat changes the grant, so the service
///   fetches a fresh token and reconnects with it. The mic track
///   itself is enabled only while seated, unmuted, and after the
///   microphone permission is granted.
/// - Speaking glow comes from LiveKit active-speaker audio levels;
///   participant identity is the Firebase UID, so levels map
///   straight back to room members.
///
/// Tokens: short-lived, fetched from [LiveKitConfig.tokenEndpoint]
/// with the Firebase ID token. The LiveKit API secret is never in
/// the app. LiveKit Cloud refreshes the token in-session before it
/// expires; a seat change always re-issues through the server.
class LiveKitVoiceService {
  LiveKitVoiceService({http.Client? httpClient, FirebaseAuth? auth})
    : _http = httpClient ?? http.Client(),
      _auth = auth;

  final http.Client _http;
  final FirebaseAuth? _auth;

  void Function(VoiceStatus status, String? error)? onStatus;
  void Function(Set<String> speakingUids)? onSpeaking;
  void Function(Map<String, double> speakingLevels)? onSpeakingLevels;

  lk.Room? _room;
  lk.EventsListener<lk.RoomEvent>? _listener;
  bool _joined = false;
  bool _joining = false;
  bool _intentionalDisconnect = false;
  String? _roomId;
  String? _myUid;
  bool _localSeated = false;
  bool _localMuted = true;
  bool _publishing = false;
  bool _speakerOn = true;
  bool _permissionGranted = false;
  bool? _tokenCanPublish;
  VoiceStatus _status = VoiceStatus.idle;
  String? _lastError;
  int _generation = 0;
  Future<void> _syncChain = Future.value();
  Timer? _levelTimer;
  final Map<String, double> _levels = {};

  VoiceStatus get status => _status;
  String? get roomId => _roomId;
  bool get speakerOn => _speakerOn;
  bool get isPublishing => _publishing && !_localMuted;

  String get diagnostic {
    final seat = _localSeated ? 'seat yes' : 'listener';
    final mic = _localMuted ? 'mic muted' : 'mic open';
    final join = _joined
        ? 'room joined'
        : _joining
        ? 'room joining'
        : 'room not joined';
    final grant = _tokenCanPublish == true
        ? 'publish grant yes'
        : 'publish grant no';
    final publish = _publishing ? 'publishing' : 'not publishing';
    final permission = _permissionGranted
        ? 'mic permission granted'
        : 'mic permission NOT granted';
    final remote = _room?.remoteParticipants.length ?? 0;
    return '${LiveKitConfig.buildDiagnostic}, $join, $seat, $mic, '
        '$grant, $publish, $permission, $remote remote participants'
        '${_lastError == null ? '' : ', last error $_lastError'}';
  }

  /// Seated users who may publish. LiveKit handles all 20 mic
  /// seats; the token server enforces the same seat check.
  static Set<String> allowedPublishers(List<RoomMember> members) {
    final seated =
        members
            .where((member) => member.online && member.seatIndex >= 0)
            .map((member) => member.uid)
            .toList()
          ..sort();
    return seated.take(20).toSet();
  }

  void _setStatus(VoiceStatus status, [String? error]) {
    _status = status;
    if (error != null) _lastError = error;
    onStatus?.call(status, error);
  }

  void _refreshStatus() {
    if (!_joined) return;
    if (_localSeated && !_localMuted && !_permissionGranted) {
      _setStatus(VoiceStatus.permissionDenied, 'Microphone permission denied');
    } else if (_localMuted || !_localSeated) {
      _setStatus(VoiceStatus.muted);
    } else {
      _setStatus(VoiceStatus.connected);
    }
  }

  /// Returns false when LiveKit cannot be used (not configured,
  /// token fetch failed, join rejected/timed out, SDK error) so the
  /// caller can fall back to WebRTC instead of leaving the room
  /// silent.
  Future<bool> start(String roomId, String myUid) async {
    if (!LiveKitConfig.isConfigured || roomId.isEmpty || myUid.isEmpty) {
      return false;
    }
    if (_roomId == roomId && _myUid == myUid && _joined) return true;
    await stop();
    final generation = ++_generation;
    _roomId = roomId;
    _myUid = myUid;
    _joining = true;
    _setStatus(VoiceStatus.connecting);
    try {
      await _connectWithFreshToken(generation);
      if (generation != _generation) return false;
      _joined = true;
      _joining = false;
      _lastError = null;
      _startLevelTimer();
      await _applySpeakerRoute();
      await _syncPublish();
      _refreshStatus();
      return true;
    } catch (error) {
      final detail = '$error';
      _lastError =
          'LiveKit unavailable: '
          '${detail.length > 140 ? detail.substring(0, 140) : detail}';
      final stillCurrent = generation == _generation;
      await stop();
      if (stillCurrent) _setStatus(VoiceStatus.error, _lastError);
      return false;
    }
  }

  Future<void> _connectWithFreshToken(int generation) async {
    final grant = await _fetchToken();
    if (generation != _generation) {
      throw StateError('Voice join superseded');
    }
    final room = lk.Room(
      roomOptions: const lk.RoomOptions(
        adaptiveStream: false,
        dynacast: false,
        defaultAudioCaptureOptions: lk.AudioCaptureOptions(
          noiseSuppression: true,
          echoCancellation: true,
          autoGainControl: true,
          highPassFilter: true,
        ),
      ),
    );
    _room = room;
    _listener = room.createListener()
      ..on<lk.RoomReconnectingEvent>((_) {
        if (_joined) _setStatus(VoiceStatus.connecting);
      })
      ..on<lk.RoomReconnectedEvent>((_) {
        if (!_joined) return;
        _lastError = null;
        unawaited(_syncPublish());
        _refreshStatus();
      })
      ..on<lk.RoomDisconnectedEvent>((event) {
        // Our own stop()/seat-change reconnect disconnects on
        // purpose; anything else after a successful join is a real
        // failure and HybridVoiceService falls back to WebRTC.
        // Internet drops are handled by the SDK's own reconnect
        // (RoomReconnectingEvent) before this ever fires.
        if (_intentionalDisconnect || !_joined) return;
        _joined = false;
        _publishing = false;
        _levels.clear();
        _emitSpeaking();
        _setStatus(
          VoiceStatus.error,
          'LiveKit disconnected (${event.reason?.name ?? 'unknown'})',
        );
      })
      ..on<lk.ParticipantDisconnectedEvent>((event) {
        if (_levels.remove(event.participant.identity) != null) {
          _emitSpeaking();
        }
      })
      ..on<lk.ActiveSpeakersChangedEvent>((_) => _pollLevels());
    await room
        .connect(
          grant.url,
          grant.token,
          connectOptions: const lk.ConnectOptions(autoSubscribe: true),
        )
        .timeout(const Duration(seconds: 20));
    _tokenCanPublish = grant.canPublish;
  }

  void _startLevelTimer() {
    _levelTimer?.cancel();
    // Active-speaker events fire on change; the timer keeps the
    // glow decaying smoothly and clears levels for silent users.
    _levelTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _pollLevels(),
    );
  }

  void _pollLevels() {
    final room = _room;
    if (room == null || !_joined) return;
    final seen = <String>{};
    final local = room.localParticipant;
    if (local != null && _myUid != null) {
      seen.add(_myUid!);
      _levels[_myUid!] = isPublishing ? local.audioLevel : 0;
    }
    for (final participant in room.remoteParticipants.values) {
      seen.add(participant.identity);
      _levels[participant.identity] = participant.isMicrophoneEnabled()
          ? participant.audioLevel
          : 0;
    }
    _levels.removeWhere((uid, _) => !seen.contains(uid));
    _emitSpeaking();
  }

  void _emitSpeaking() {
    final speaking = <String>{};
    _levels.forEach((uid, level) {
      if (VoiceService.isAudibleLevel(level)) speaking.add(uid);
    });
    onSpeaking?.call(speaking);
    onSpeakingLevels?.call(Map<String, double>.from(_levels));
  }

  /// Token POST that survives a free-host cold start. The token
  /// server runs on Render's free plan, which spins down after
  /// ~15 idle minutes and can take about a minute to wake; a single
  /// short timeout made the first join after idle fail and fall
  /// back to WebRTC. First attempt is short (warm server answers
  /// fast); on timeout / connection error / 502-504 it retries once
  /// with a long wait while the service wakes. Auth/permission
  /// answers (401/403) are never retried.
  static Future<http.Response> postTokenWithColdStartRetry(
    Future<http.Response> Function() send, {
    List<Duration> attemptTimeouts = const [
      Duration(seconds: 15),
      Duration(seconds: 65),
    ],
  }) async {
    for (var attempt = 0; attempt < attemptTimeouts.length; attempt++) {
      final lastAttempt = attempt == attemptTimeouts.length - 1;
      try {
        final response = await send().timeout(attemptTimeouts[attempt]);
        final waking =
            response.statusCode == 502 ||
            response.statusCode == 503 ||
            response.statusCode == 504;
        if (!waking || lastAttempt) return response;
      } on TimeoutException {
        if (lastAttempt) rethrow;
      } on http.ClientException {
        if (lastAttempt) rethrow;
      }
    }
    throw StateError('Voice token request failed');
  }

  /// Short-lived LiveKit token + server URL from the secure
  /// endpoint. Throws with a readable message on any failure so
  /// start() can fall back instead of joining silently.
  Future<_LiveKitGrant> _fetchToken() async {
    final endpoint = LiveKitConfig.tokenEndpointUri;
    if (endpoint == null) {
      throw StateError('LiveKit token endpoint is not configured');
    }
    final user = (_auth ?? FirebaseAuth.instance).currentUser;
    if (user == null) {
      throw StateError('Sign in again to join voice');
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Sign in again to join voice');
    }
    final roomName = LiveKitConfig.roomNameFor(_roomId!);
    final identity = LiveKitConfig.identityFor(_myUid!);
    final response = await postTokenWithColdStartRetry(
      () => _http.post(
        endpoint,
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'roomId': _roomId,
          'roomName': roomName,
          'identity': identity,
          // Publisher grant only while seated; the server re-checks
          // the Firestore seat before issuing it.
          'role': _localSeated ? 'publisher' : 'subscriber',
        }),
      ),
    );
    if (response.statusCode != 200) {
      throw StateError('Voice token request failed (${response.statusCode})');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw StateError('Voice token response was invalid');
    }
    final token = decoded['token']?.toString() ?? '';
    final url = decoded['url']?.toString() ?? '';
    if (token.isEmpty || !url.startsWith('wss://')) {
      throw StateError('Voice token response was invalid');
    }
    if (decoded['identity']?.toString() != identity ||
        decoded['roomName']?.toString() != roomName) {
      throw StateError('Voice token did not match this account/room');
    }
    return _LiveKitGrant(
      token: token,
      url: url,
      canPublish: decoded['role']?.toString() == 'publisher',
    );
  }

  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
  }) async {
    _localSeated = localSeated;
    _localMuted = localMuted;
    if (requestPermission && localSeated && !localMuted) {
      // Request even while the join is still in flight: returning
      // early here meant unmute during join never asked, the UI
      // showed mic open, and publish later ran without permission.
      final permission = await Permission.microphone.request();
      _permissionGranted = permission.isGranted;
      if (!permission.isGranted) {
        _setStatus(
          VoiceStatus.permissionDenied,
          'Microphone permission denied',
        );
        await _syncPublish();
        return false;
      }
    } else if (localSeated && !localMuted) {
      final permission = await Permission.microphone.status;
      _permissionGranted = permission.isGranted;
    }
    if (!_joined) return true;
    await _syncPublish();
    _refreshStatus();
    return _permissionGranted || localMuted || !localSeated;
  }

  /// Serialized: heartbeat member updates, seat changes and mute
  /// toggles all call this; concurrent runs could race the
  /// seat-change reconnect against itself.
  Future<void> _syncPublish() {
    final run = _syncChain.then((_) => _syncPublishNow());
    _syncChain = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<void> _syncPublishNow() async {
    if (!_joined || _room == null) return;
    if (_localSeated && !_localMuted && !_permissionGranted) {
      final permission = await Permission.microphone.status;
      _permissionGranted = permission.isGranted;
    }
    try {
      if (_tokenCanPublish != null && _tokenCanPublish != _localSeated) {
        // Seat taken/left: the publish grant lives in the token,
        // so re-issue through the server (which re-checks the
        // Firestore seat) and reconnect with the new grant. Mic
        // goes off first so leaving a seat stops audio at once.
        await _setMicEnabled(false);
        final generation = _generation;
        _intentionalDisconnect = true;
        try {
          await _room?.disconnect();
          await _listener?.dispose();
          _room = null;
          _listener = null;
          await _connectWithFreshToken(generation);
        } finally {
          _intentionalDisconnect = false;
        }
        if (generation != _generation) return;
        await _applySpeakerRoute();
      }
      final shouldPublish =
          _localSeated && !_localMuted && _permissionGranted;
      await _setMicEnabled(shouldPublish);
      _publishing = shouldPublish;
      if (!shouldPublish && _myUid != null) {
        _levels[_myUid!] = 0;
        _emitSpeaking();
      }
    } catch (error) {
      _publishing = false;
      _setStatus(VoiceStatus.error, 'LiveKit publish update failed');
    }
  }

  Future<void> _setMicEnabled(bool enabled) async {
    final local = _room?.localParticipant;
    if (local == null) return;
    if (local.isMicrophoneEnabled() == enabled) return;
    await local.setMicrophoneEnabled(enabled);
  }

  void setMuted(bool muted) {
    _localMuted = muted;
    if (_joined) {
      unawaited(_syncPublish());
      _refreshStatus();
    }
  }

  Future<void> _applySpeakerRoute() async {
    try {
      await lk.AudioManager.instance.setSpeakerOutputPreferred(_speakerOn);
    } catch (_) {
      // External headset routing is owned by the SDK/system; a
      // failed speakerphone flip must not break the voice session.
    }
  }

  Future<void> setSpeakerphone(bool on) async {
    _speakerOn = on;
    await _applySpeakerRoute();
  }

  Future<void> stop() async {
    _generation++;
    _levelTimer?.cancel();
    _levelTimer = null;
    _joined = false;
    _joining = false;
    _publishing = false;
    _roomId = null;
    _myUid = null;
    _localSeated = false;
    _localMuted = true;
    _tokenCanPublish = null;
    _levels.clear();
    final room = _room;
    final listener = _listener;
    _room = null;
    _listener = null;
    if (room != null) {
      _intentionalDisconnect = true;
      try {
        await room.localParticipant?.setMicrophoneEnabled(false);
      } catch (_) {}
      try {
        await room.disconnect();
      } catch (_) {}
      _intentionalDisconnect = false;
      await listener?.dispose();
      await room.dispose();
    }
    _setStatus(VoiceStatus.idle);
  }

  void dispose() {
    unawaited(stop());
  }
}

class _LiveKitGrant {
  const _LiveKitGrant({
    required this.token,
    required this.url,
    required this.canPublish,
  });

  final String token;
  final String url;
  final bool canPublish;
}
