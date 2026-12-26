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
  Timer? _publishRetryTimer;
  int _publishRetryCount = 0;
  DateTime? _lastGrantAttemptAt;
  bool? _lastGrantAttemptSeated;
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
      _setStatus(
        VoiceStatus.permissionDenied,
        'Microphone access is turned off. Please allow microphone access in your phone settings to speak.',
      );
    } else if (_localMuted || !_localSeated) {
      _setStatus(VoiceStatus.muted);
    } else if (_tokenCanPublish == true && _publishing) {
      _setStatus(VoiceStatus.connected);
    } else {
      // Seated + unmuted is not connected until the publish grant
      // landed and the mic track is actually publishing. Showing
      // connected here made the mic look open while no voice went
      // out.
      _setStatus(
        VoiceStatus.connecting,
        'Voice connecting: mic seat is being confirmed...',
      );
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
      if (stillCurrent) {
        _setStatus(
          VoiceStatus.error,
          'Voice could not connect. Please tap Retry voice.',
        );
      }
      return false;
    }
  }

  Future<void> _connectWithFreshToken(
    int generation, {
    _LiveKitGrant? prefetchedGrant,
  }) async {
    final grant = prefetchedGrant ?? await _fetchTokenWithSeatRetry(generation);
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
          'Voice disconnected. Please tap Retry voice.',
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
    if (generation != _generation) {
      // Superseded while connecting (stop/room switch): do not
      // leak a ghost participant into the room.
      try {
        await room.disconnect();
      } catch (_) {}
      try {
        await room.dispose();
      } catch (_) {}
      throw StateError('Voice join superseded');
    }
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

  /// Retries a token fetch while the token server answers 403.
  ///
  /// Genuine race this fixes: taking a seat writes Firestore
  /// (unawaited, so the other phone sees the seat fast) and
  /// immediately asks voice to publish. The token server re-checks
  /// the Firestore member doc, which may not show the seat yet, so
  /// it answered 403 "Take a mic seat before publishing voice".
  /// That single 403 used to surface as a voice error and the
  /// hybrid router fell back to the WebRTC mesh for the whole room
  /// session - voice neither way, even though LiveKit and the
  /// token server were both healthy. The same race hit the first
  /// join when the member doc was still landing. A 403 here is
  /// usually "seat/member write not visible yet", so retry with
  /// backoff; every other failure is final.
  static Future<T> retryOnSeatNotVisible<T>(
    Future<T> Function() attempt, {
    List<Duration> delays = const [
      Duration(milliseconds: 700),
      Duration(milliseconds: 1400),
      Duration(milliseconds: 2800),
      Duration(milliseconds: 4000),
    ],
  }) async {
    for (var i = 0; ; i++) {
      try {
        return await attempt();
      } on LiveKitTokenRequestException catch (error) {
        if ((error.statusCode != 403 && error.statusCode != 429) ||
            i >= delays.length) {
          rethrow;
        }
        await Future<void>.delayed(delays[i]);
      }
    }
  }

  Future<_LiveKitGrant> _fetchTokenWithSeatRetry(int generation) {
    final seatedAtStart = _localSeated;
    return retryOnSeatNotVisible(() async {
      if (generation != _generation || _localSeated != seatedAtStart) {
        throw StateError('Voice join superseded');
      }
      return _fetchToken();
    });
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
      throw LiveKitTokenRequestException(response.statusCode);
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
    if (localSeated != _localSeated) {
      // Fresh seat state gets a fresh publish-retry budget.
      _publishRetryCount = 0;
      _publishRetryTimer?.cancel();
    }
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
          'Microphone access is turned off. Please allow microphone access in your phone settings to speak.',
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
  Future<void> _syncPublish({bool forceGrantAttempt = false}) {
    final run = _syncChain.then(
      (_) => _syncPublishNow(forceGrantAttempt: forceGrantAttempt),
    );
    _syncChain = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  /// A transient publish-sync failure (seat write not visible to
  /// the token server yet, brief network drop during the grant
  /// reconnect) must not kill LiveKit for the room: the old code
  /// emitted VoiceStatus.error here and the hybrid router fell
  /// back to WebRTC permanently. Retry a few times first; only a
  /// failure that survives every retry is a real error.
  void _schedulePublishRetry(Object error, {bool countFailure = true}) {
    _lastError = 'LiveKit publish update failed: $error';
    if (!_joined) return;
    if (countFailure && _publishRetryCount >= 6) {
      _setStatus(
        VoiceStatus.error,
        'Voice could not connect. Please tap Retry voice.',
      );
      return;
    }
    if (countFailure) _publishRetryCount++;
    _publishRetryTimer?.cancel();
    _publishRetryTimer = Timer(const Duration(seconds: 3), () {
      if (_joined) unawaited(_syncPublish(forceGrantAttempt: true));
    });
  }

  Future<void> _syncPublishNow({bool forceGrantAttempt = false}) async {
    if (!_joined || _room == null) return;
    if (_localSeated && !_localMuted && !_permissionGranted) {
      final permission = await Permission.microphone.status;
      _permissionGranted = permission.isGranted;
    }
    try {
      if (_tokenCanPublish != null && _tokenCanPublish != _localSeated) {
        // Seat taken/left: the publish grant lives in the token,
        // so re-issue through the server (which re-checks the
        // Firestore seat) and reconnect with the new grant.
        //
        // Fetch the new token BEFORE disconnecting: the seat write
        // may not be visible to the server yet (403, retried in
        // _fetchTokenWithSeatRetry), and disconnecting first left
        // the user out of the LiveKit room - hearing nobody - for
        // the whole retry, or for good when the fetch failed.
        // Leaving a seat still stops audio at once via mic-off.
        if (!_localSeated) await _setMicEnabled(false);
        final lastAttempt = _lastGrantAttemptAt;
        final coolingDown =
            !forceGrantAttempt &&
            lastAttempt != null &&
            _lastGrantAttemptSeated == _localSeated &&
            DateTime.now().difference(lastAttempt) < const Duration(seconds: 8);
        if (coolingDown) {
          // Heartbeat/member snapshots call this constantly; do
          // not hammer the token server (or disconnect-loop) while
          // a grant attempt for this same seat state is fresh.
          // The scheduled retry makes the next attempt.
          _schedulePublishRetry(
            'publish grant not ready yet',
            countFailure: false,
          );
          return;
        }
        _lastGrantAttemptAt = DateTime.now();
        _lastGrantAttemptSeated = _localSeated;
        final generation = _generation;
        final grant = await _fetchTokenWithSeatRetry(generation);
        if (generation != _generation) return;
        if (_tokenCanPublish == _localSeated) {
          // Seat flipped back while fetching; current grant is
          // already right, keep the existing connection.
        } else if (grant.canPublish != _localSeated) {
          // Seat changed again while fetching, so this grant is
          // already stale; the next sync fetches the right one.
          _schedulePublishRetry('seat changed during grant fetch');
          return;
        } else {
          await _setMicEnabled(false);
          _intentionalDisconnect = true;
          try {
            await _room?.disconnect();
            await _listener?.dispose();
            _room = null;
            _listener = null;
            await _connectWithFreshToken(generation, prefetchedGrant: grant);
          } finally {
            _intentionalDisconnect = false;
          }
          if (generation != _generation) return;
          await _applySpeakerRoute();
        }
      }
      // Never enable the mic without the publish grant: on a
      // subscribe-only token setMicrophoneEnabled throws, which
      // used to be reported as a fatal voice error.
      final shouldPublish =
          _localSeated &&
          !_localMuted &&
          _permissionGranted &&
          _tokenCanPublish == true;
      await _setMicEnabled(shouldPublish);
      _publishing = shouldPublish;
      _publishRetryCount = 0;
      _publishRetryTimer?.cancel();
      if (!shouldPublish && _myUid != null) {
        _levels[_myUid!] = 0;
        _emitSpeaking();
      }
      _refreshStatus();
    } catch (error) {
      _publishing = false;
      _schedulePublishRetry(error);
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
    _publishRetryTimer?.cancel();
    _publishRetryTimer = null;
    _publishRetryCount = 0;
    _lastGrantAttemptAt = null;
    _lastGrantAttemptSeated = null;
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

/// Token endpoint answered non-200. 403 usually means the
/// Firestore seat/member write is not visible to the token server
/// yet and is retried; other codes are final.
class LiveKitTokenRequestException implements Exception {
  const LiveKitTokenRequestException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Voice token request failed ($statusCode)';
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
