// ignore_for_file: experimental_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:permission_handler/permission_handler.dart';

import '../core/livekit_config.dart';
import '../models/room_member.dart';

enum VoiceStatus {
  idle,
  connecting,
  connected,
  muted,
  permissionDenied,
  limit,
  error,
}

/// Voice, official LiveKit Flutter flow only
/// (livekit/client-sdk-flutter, Apache-2.0):
///
///   LiveKitClient.initialize() once at app start (main.dart)
///   -> fetch token from the secure token server
///   -> room.connect(url, token, autoSubscribe: true)
///   -> localParticipant.setMicrophoneEnabled(true/false)
///   -> remote audio tracks play automatically when subscribed
///   -> AudioManager speaker preference
///
/// There is no second engine, no WebRTC mesh fallback, no hybrid
/// router, and no reconnect when a seat changes. The token server
/// grants microphone publish to any live room member; this app
/// enables the mic only while the user holds a mic seat, is
/// unmuted, and is not host-muted. Taking or leaving a seat is a
/// single setMicrophoneEnabled call on the same connection, so
/// seat, mute, and host-mute changes can never tear the room
/// connection down. Firebase still owns rooms, seats, and host
/// mute state; LiveKit owns audio.
class LiveKitVoiceService {
  LiveKitVoiceService({http.Client? httpClient, FirebaseAuth? auth})
    : _http = httpClient ?? http.Client(),
      _auth = auth;

  final http.Client _http;
  final FirebaseAuth? _auth;

  void Function(VoiceStatus status, String? error)? onStatus;
  void Function(Set<String> speakingUids)? onSpeaking;
  void Function(Map<String, double> speakingLevels)? onSpeakingLevels;
  void Function(String diagnostic)? onDiagnostic;

  lk.Room? _room;
  lk.EventsListener<lk.RoomEvent>? _listener;
  Timer? _levelTimer;
  String? _roomId;
  String? _myUid;
  bool _joined = false;
  bool _connecting = false;
  bool _seated = false;
  bool _muted = true;
  bool _hostMuted = false;
  bool _permissionGranted = false;
  bool _speakerOn = true;
  bool _playbackPlaying = false;
  VoiceStatus _status = VoiceStatus.idle;
  String? _lastError;
  int _generation = 0;
  Future<void> _micChain = Future.value();
  final Map<String, double> _levels = {};
  final List<String> _events = [];

  VoiceStatus get status => _status;
  String? get roomId => _roomId;
  bool get speakerOn => _speakerOn;
  bool get joined => _joined;
  bool get micOpen =>
      _joined &&
      _seated &&
      !_muted &&
      !_hostMuted &&
      (_room?.localParticipant?.isMicrophoneEnabled() ?? false);

  static bool isAudibleLevel(double level) => level >= 0.01;

  static String statusLabel(VoiceStatus status) => switch (status) {
    VoiceStatus.idle => 'Voice idle',
    VoiceStatus.connecting => 'Voice connecting',
    VoiceStatus.connected => 'Voice connected',
    VoiceStatus.muted => 'Voice muted',
    VoiceStatus.permissionDenied => 'Microphone access off',
    VoiceStatus.limit => 'Voice limit reached',
    VoiceStatus.error => 'Voice error',
  };

  /// The one decision that opens the mic. Seat, own mute, host
  /// mute, and permission all gate it; nothing else does.
  static bool shouldOpenMic({
    required bool seated,
    required bool muted,
    required bool hostMuted,
    required bool permissionGranted,
  }) => seated && !muted && !hostMuted && permissionGranted;

  static String voiceStage({
    required bool joined,
    required bool seated,
    required bool muted,
    required bool hostMuted,
    required bool permissionGranted,
    required bool micPublishing,
    required int remotePublished,
    required int remoteSubscribed,
  }) {
    if (!joined) return 'not joined';
    if (!seated) return 'not seated';
    if (hostMuted) return 'host muted';
    if (muted) return 'mic muted';
    if (!permissionGranted) return 'mic permission missing';
    if (!micPublishing) return 'mic not publishing';
    if (remotePublished == 0) return 'waiting for other mic';
    if (remoteSubscribed == 0) return 'remote mic not subscribed';
    return 'voice path ready';
  }

  String get diagnostic {
    final room = _room;
    var remotePublished = 0;
    var remoteSubscribed = 0;
    var remoteUnmuted = 0;
    for (final participant
        in room?.remoteParticipants.values ?? const <lk.RemoteParticipant>[]) {
      for (final publication in participant.audioTrackPublications) {
        if (publication.source != lk.TrackSource.microphone) continue;
        remotePublished++;
        if (!publication.muted) remoteUnmuted++;
        if (publication.subscribed && publication.track != null) {
          remoteSubscribed++;
        }
      }
    }
    final micPublishing =
        room?.localParticipant?.isMicrophoneEnabled() ?? false;
    final stage = voiceStage(
      joined: _joined,
      seated: _seated,
      muted: _muted,
      hostMuted: _hostMuted,
      permissionGranted: _permissionGranted,
      micPublishing: micPublishing,
      remotePublished: remotePublished,
      remoteSubscribed: remoteSubscribed,
    );
    return 'stage=$stage, ${LiveKitConfig.buildDiagnostic}, '
        '${_joined ? 'room joined' : 'room not joined'}, '
        '${_seated ? 'seat yes' : 'listener'}, '
        '${_hostMuted ? 'host muted, ' : ''}'
        '${_muted ? 'mic muted' : 'mic open'}, '
        'mic publishing $micPublishing, '
        'mic permission ${_permissionGranted ? 'granted' : 'NOT granted'}, '
        '${room?.remoteParticipants.length ?? 0} remote participants, '
        'remote mic published $remotePublished, '
        'subscribed $remoteSubscribed, unmuted $remoteUnmuted, '
        'can publish '
        '${room?.localParticipant?.permissions.canPublish ?? false}, '
        'connection ${room?.connectionState.name ?? 'none'}, '
        'audio playback ${_playbackPlaying ? 'playing' : 'not confirmed'}, '
        'speaker ${_speakerOn ? 'on' : 'off'}'
        '${_events.isEmpty ? '' : ', events: ${_events.join(' > ')}'}'
        '${_lastError == null ? '' : ', last error $_lastError'}';
  }

  void _log(String event) {
    final stamp = DateTime.now().toIso8601String().substring(11, 19);
    _events.add('$stamp $event');
    if (_events.length > 12) _events.removeRange(0, _events.length - 12);
    developer.log(event, name: 'MiniVoicePartyVoice');
    onDiagnostic?.call(diagnostic);
  }

  void _setStatus(VoiceStatus status, [String? error]) {
    _status = status;
    if (error != null) _lastError = error;
    onStatus?.call(status, error);
  }

  void _refreshStatus() {
    if (!_joined) return;
    if (_seated && !_muted && !_hostMuted && !_permissionGranted) {
      _setStatus(
        VoiceStatus.permissionDenied,
        'Microphone access is turned off. Please allow microphone '
        'access in your phone settings to speak.',
      );
    } else if (micOpen) {
      _setStatus(VoiceStatus.connected);
    } else if (_seated && !_muted && !_hostMuted) {
      _setStatus(VoiceStatus.connecting);
    } else {
      _setStatus(VoiceStatus.muted);
    }
  }

  Future<void> start(String roomId, String myUid) async {
    if (roomId.isEmpty || myUid.isEmpty) return;
    if (_roomId == roomId && _myUid == myUid && (_joined || _connecting)) {
      return;
    }
    // Keep seat/mute state: updates may arrive while joining and
    // are applied to the mic right after connect.
    await stop(keepIdentity: true);
    final generation = ++_generation;
    _connecting = true;
    _roomId = roomId;
    _myUid = myUid;
    _setStatus(VoiceStatus.connecting);
    if (!LiveKitConfig.isConfigured) {
      _connecting = false;
      _log('livekit not configured in this build');
      _setStatus(
        VoiceStatus.error,
        'Voice is not available in this build. Please install the '
        'latest app version.',
      );
      return;
    }
    try {
      final grant = await _fetchToken();
      if (generation != _generation) return;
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
        ..on<lk.RoomConnectedEvent>((event) {
          _log('room connected remote=${event.room.remoteParticipants.length}');
        })
        ..on<lk.RoomReconnectingEvent>((_) {
          _log('room reconnecting');
          if (_joined) _setStatus(VoiceStatus.connecting);
        })
        ..on<lk.RoomAttemptReconnectEvent>((event) {
          _log('room reconnect attempt ${event.attempt}/${event.maxAttemptsRetry}');
        })
        ..on<lk.RoomReconnectedEvent>((_) {
          _log('room reconnected');
          unawaited(() async {
            await _applySpeaker();
            await _applyMic();
            await refreshAudioRoute();
          }());
          _refreshStatus();
        })
        ..on<lk.RoomDisconnectedEvent>((event) {
          _log('room disconnected reason=${event.reason}');
          if (generation != _generation || !_joined) return;
          _joined = false;
          _playbackPlaying = false;
          _levels.clear();
          _emitSpeaking();
          _setStatus(
            VoiceStatus.error,
            event.reason?.name == 'duplicateIdentity'
                ? 'Voice is active on another device for this account. '
                      'Please tap Retry voice to use it here.'
                : 'Voice disconnected. Please tap Retry voice.',
          );
        })
        ..on<lk.ParticipantConnectedEvent>((event) {
          _log('remote joined ${event.participant.identity}');
        })
        ..on<lk.ParticipantDisconnectedEvent>((event) {
          _log('remote left ${event.participant.identity}');
          _levels.remove(event.participant.identity);
          _emitSpeaking();
        })
        ..on<lk.TrackPublishedEvent>((event) {
          _log(
            'remote track published ${event.participant.identity} '
            'source=${event.publication.source} '
            'muted=${event.publication.muted}',
          );
        })
        ..on<lk.TrackUnpublishedEvent>((event) {
          _log(
            'remote track unpublished ${event.participant.identity} '
            'source=${event.publication.source}',
          );
        })
        ..on<lk.TrackMutedEvent>((event) {
          _log(
            'track muted ${event.participant.identity} '
            'source=${event.publication.source}',
          );
          _pollLevels();
        })
        ..on<lk.TrackUnmutedEvent>((event) {
          _log(
            'track unmuted ${event.participant.identity} '
            'source=${event.publication.source}',
          );
          unawaited(refreshAudioRoute());
        })
        ..on<lk.LocalTrackPublishedEvent>((event) {
          _log('local track published source=${event.publication.source}');
          _refreshStatus();
        })
        ..on<lk.LocalTrackUnpublishedEvent>((event) {
          _log('local track unpublished source=${event.publication.source}');
          _refreshStatus();
        })
        ..on<lk.ParticipantPermissionsUpdatedEvent>((event) {
          _log(
            'permissions updated ${event.participant.identity} '
            'canPublish=${event.permissions.canPublish}',
          );
          if (event.participant.identity == _myUid) {
            unawaited(_applyMic());
          }
        })
        ..on<lk.TrackSubscribedEvent>((event) {
          _log(
            'remote track subscribed ${event.participant.identity} '
            'source=${event.publication.source}',
          );
          unawaited(refreshAudioRoute());
        })
        ..on<lk.TrackSubscriptionExceptionEvent>((event) {
          _log('remote subscription failed reason=${event.reason}');
          _lastError = 'Remote voice subscription failed: ${event.reason}';
        })
        ..on<lk.AudioPlaybackStatusChanged>((event) {
          _playbackPlaying = event.isPlaying;
          _log('audio playback playing=${event.isPlaying}');
        })
        ..on<lk.ActiveSpeakersChangedEvent>((_) => _pollLevels());
      // Official example flow: pre-warm DNS/TLS and, on LiveKit
      // Cloud, pick the best edge before connecting. A failure
      // here never blocks the real connect.
      try {
        await room
            .prepareConnection(grant.url, grant.token)
            .timeout(const Duration(seconds: 5));
      } catch (_) {}
      if (generation != _generation) {
        await room.disconnect();
        await room.dispose();
        return;
      }
      await room
          .connect(
            grant.url,
            grant.token,
            connectOptions: const lk.ConnectOptions(autoSubscribe: true),
          )
          .timeout(const Duration(seconds: 25));
      if (generation != _generation) {
        await room.disconnect();
        await room.dispose();
        return;
      }
      _joined = true;
      _connecting = false;
      _lastError = null;
      _log('joined ${LiveKitConfig.roomNameFor(roomId)}');
      await _applySpeaker();
      try {
        await room.startAudio();
        _playbackPlaying = room.canPlaybackAudio;
      } catch (_) {}
      _levelTimer?.cancel();
      _levelTimer = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _pollLevels(),
      );
      await _applyMic();
      _refreshStatus();
    } catch (error) {
      if (generation != _generation) return;
      _connecting = false;
      _log('join failed type=${error.runtimeType}');
      await stop(keepIdentity: true);
      _setStatus(
        VoiceStatus.error,
        'Voice could not connect. Please tap Retry voice.',
      );
    }
  }

  Future<void> retryVoice() async {
    final roomId = _roomId;
    final myUid = _myUid;
    if (roomId == null || myUid == null) return;
    _joined = false;
    await start(roomId, myUid);
  }

  /// Seat/mute state from Firebase. This never reconnects: it only
  /// opens or closes the mic on the live connection.
  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
    bool hostMuted = false,
  }) async {
    _seated = localSeated;
    _hostMuted = hostMuted;
    _muted = localMuted || hostMuted;
    if (_seated && !_muted) {
      _permissionGranted = await _micPermission(request: requestPermission);
    }
    await _applyMic();
    _refreshStatus();
    return !_seated || _muted || _permissionGranted;
  }

  void setMuted(bool muted) {
    _muted = muted || _hostMuted;
    unawaited(_applyMic());
    _refreshStatus();
  }

  Future<bool> _micPermission({bool request = false}) async {
    try {
      final permission = request
          ? await Permission.microphone.request()
          : await Permission.microphone.status;
      return permission.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<void> _applyMic() {
    final run = _micChain.then((_) => _applyMicNow());
    _micChain = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<void> _applyMicNow() async {
    final local = _room?.localParticipant;
    if (!_joined || local == null) return;
    if (_seated && !_muted && !_hostMuted) {
      // Permission can be revoked in phone settings mid-room; a
      // stale granted flag must never keep the mic open.
      _permissionGranted = await _micPermission();
    }
    final open = shouldOpenMic(
      seated: _seated,
      muted: _muted,
      hostMuted: _hostMuted,
      permissionGranted: _permissionGranted,
    );
    try {
      if (local.isMicrophoneEnabled() != open) {
        await local.setMicrophoneEnabled(open);
        _log('mic ${open ? 'published' : 'closed'}');
      }
    } catch (error) {
      _log('mic toggle failed type=${error.runtimeType}');
      _lastError = 'Microphone could not start: $error';
      if (open) {
        _setStatus(
          VoiceStatus.error,
          'Voice could not connect. Please tap Retry voice.',
        );
      }
    }
    _refreshStatus();
  }

  Future<void> _applySpeaker() async {
    try {
      await lk.AudioManager.instance.setSpeakerOutputPreferred(
        _speakerOn,
        force: _speakerOn,
      );
    } catch (error) {
      _log('speaker route failed type=${error.runtimeType}');
    }
  }

  Future<void> setSpeakerphone(bool on) async {
    _speakerOn = on;
    await _applySpeaker();
  }

  /// After room music stops: re-assert speaker route and playback.
  /// No manual audio-session switching; LiveKit owns the session.
  Future<void> refreshAudioRoute() async {
    if (!_joined) return;
    await _applySpeaker();
    try {
      await _room?.startAudio();
      _playbackPlaying = _room?.canPlaybackAudio ?? false;
    } catch (_) {}
    onDiagnostic?.call(diagnostic);
  }

  void _pollLevels() {
    final room = _room;
    if (room == null || !_joined) return;
    final seen = <String>{};
    if (_myUid != null) {
      seen.add(_myUid!);
      _levels[_myUid!] = micOpen ? (room.localParticipant?.audioLevel ?? 0) : 0;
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
    final speaking = <String>{
      for (final entry in _levels.entries)
        if (isAudibleLevel(entry.value)) entry.key,
    };
    onSpeaking?.call(speaking);
    onSpeakingLevels?.call(Map<String, double>.from(_levels));
  }

  /// Token fetch that survives a free-host cold start: first try
  /// short, retry once long while Render wakes. Auth answers are
  /// never retried.
  static Future<http.Response> postTokenWithColdStartRetry(
    Future<http.Response> Function() send, {
    List<Duration> attemptTimeouts = const [
      Duration(seconds: 15),
      Duration(seconds: 65),
    ],
  }) async {
    for (var attempt = 0; attempt < attemptTimeouts.length; attempt++) {
      final last = attempt == attemptTimeouts.length - 1;
      try {
        final response = await send().timeout(attemptTimeouts[attempt]);
        final waking = const {502, 503, 504}.contains(response.statusCode);
        if (!waking || last) return response;
      } on TimeoutException {
        if (last) rethrow;
      } on http.ClientException {
        if (last) rethrow;
      }
    }
    throw StateError('Voice token request failed');
  }

  Future<({String token, String url})> _fetchToken() async {
    final endpoint = LiveKitConfig.tokenEndpointUri;
    if (endpoint == null) {
      throw StateError('LiveKit token endpoint is not configured');
    }
    final user = (_auth ?? FirebaseAuth.instance).currentUser;
    final idToken = await user?.getIdToken();
    if (user == null || idToken == null || idToken.isEmpty) {
      throw StateError('Sign in again to join voice');
    }
    final roomName = LiveKitConfig.roomNameFor(_roomId!);
    final identity = LiveKitConfig.identityFor(_myUid!);
    // Member doc may still be landing on first join; the server
    // answers 403 until it is visible, so retry briefly.
    for (var attempt = 0; ; attempt++) {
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
            'role': 'publisher',
          }),
        ),
      );
      if (response.statusCode == 403 && attempt < 4) {
        await Future<void>.delayed(Duration(milliseconds: 700 * (attempt + 1)));
        continue;
      }
      if (response.statusCode != 200) {
        throw StateError(
          'Voice token request failed '
          '(${response.statusCode})',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw StateError('Voice token response was invalid');
      }
      final token = decoded['token']?.toString() ?? '';
      final url = decoded['url']?.toString() ?? '';
      if (token.isEmpty ||
          !url.startsWith('wss://') ||
          decoded['identity']?.toString() != identity ||
          decoded['roomName']?.toString() != roomName) {
        throw StateError('Voice token response was invalid');
      }
      return (token: token, url: url);
    }
  }

  Future<void> stop({bool keepIdentity = false}) async {
    _generation++;
    _levelTimer?.cancel();
    _levelTimer = null;
    _joined = false;
    _connecting = false;
    _playbackPlaying = false;
    _levels.clear();
    if (!keepIdentity) {
      _roomId = null;
      _myUid = null;
      _seated = false;
      _muted = true;
      _hostMuted = false;
    }
    final room = _room;
    final listener = _listener;
    _room = null;
    _listener = null;
    try {
      await listener?.dispose();
    } catch (_) {}
    if (room != null) {
      try {
        await room.disconnect();
      } catch (_) {}
      try {
        await room.dispose();
      } catch (_) {}
    }
    _emitSpeaking();
    if (!keepIdentity) _setStatus(VoiceStatus.idle);
  }

  void dispose() {
    unawaited(stop());
  }
}
