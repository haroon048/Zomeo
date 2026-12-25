import 'dart:async';
import 'dart:convert';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';

import '../core/agora_config.dart';
import '../models/room_member.dart';
import 'voice_service.dart';

/// Agora RTC voice engine with the same surface as [VoiceService]
/// (WebRTC), so [HybridVoiceService] can swap between them.
///
/// Room model (Firebase owns seats/permissions, Agora owns audio):
/// - Everyone joins the room's Agora channel in live-broadcasting
///   profile and subscribes to all remote audio.
/// - A seated user is a broadcaster; an audience user cannot publish
///   at the SDK level, so a listener can never leak mic audio.
/// - A broadcaster publishes the microphone track only while seated,
///   unmuted, and after the microphone permission is granted.
///   Muted/audience keeps local capture disabled entirely.
/// - Speaking glow comes from Agora volume indication (local uid 0,
///   remote Agora UIDs mapped back to Firebase UIDs).
///
/// Tokens: secure mode fetches a short-lived token from
/// [AgoraConfig.tokenEndpoint] with the Firebase ID token; renewal
/// callbacks fetch a fresh one. Free testing mode joins with an
/// empty token and only works while the Agora project's
/// authentication mode is App ID only. A project created with
/// App ID + Token (including Agora's auto-created Default
/// Project, which has the App Certificate enabled) rejects an
/// empty-token join with errInvalidToken. The App Certificate
/// is never in the app.
class AgoraVoiceService {
  AgoraVoiceService({http.Client? httpClient, FirebaseAuth? auth})
    : _http = httpClient ?? http.Client(),
      _auth = auth;

  final http.Client _http;
  final FirebaseAuth? _auth;

  void Function(VoiceStatus status, String? error)? onStatus;
  void Function(Set<String> speakingUids)? onSpeaking;
  void Function(Map<String, double> speakingLevels)? onSpeakingLevels;

  RtcEngine? _engine;
  RtcEngineEventHandler? _handler;
  bool _engineReady = false;
  bool _joined = false;
  bool _joining = false;
  String? _roomId;
  String? _myUid;
  int? _agoraUid;
  String? _channel;
  bool _localSeated = false;
  bool _localMuted = true;
  bool _publishing = false;
  bool _speakerOn = true;
  bool _permissionGranted = false;
  bool? _tokenIsPublisher;
  VoiceStatus _status = VoiceStatus.idle;
  String? _lastError;
  int _generation = 0;
  Completer<bool>? _joinCompleter;
  Future<void> _syncChain = Future.value();
  Future<void> _tokenChain = Future.value();
  final Set<int> _remoteAgoraUids = {};
  final Map<int, String> _uidByAgoraUid = {};
  final Map<String, double> _levels = {};

  VoiceStatus get status => _status;
  String? get roomId => _roomId;
  bool get speakerOn => _speakerOn;
  bool get isPublishing => _publishing && !_localMuted;

  String get diagnostic {
    final seat = _localSeated ? 'seat yes' : 'listener';
    final mic = _localMuted ? 'mic muted' : 'mic open';
    final join = _joined
        ? 'channel joined'
        : _joining
        ? 'channel joining'
        : 'channel not joined';
    final role = _localSeated ? 'broadcaster' : 'audience';
    final publish = _publishing ? 'publishing' : 'not publishing';
    final permission = _permissionGranted
        ? 'mic permission granted'
        : 'mic permission NOT granted';
    return '${AgoraConfig.buildDiagnostic}, $join, $role, $seat, $mic, '
        '$publish, $permission, ${_remoteAgoraUids.length} remote '
        'broadcasters${_lastError == null ? '' : ', last error $_lastError'}';
  }

  /// Seated users who may publish. Agora handles all 20 mic seats;
  /// muted seated users are broadcasters with publishing off, so
  /// unmute is a media-option flip, not a role change.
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

  /// Returns false when Agora cannot be used (not configured, token
  /// fetch failed, join rejected/timed out, SDK error) so the caller
  /// can fall back to WebRTC instead of leaving the room silent.
  Future<bool> start(String roomId, String myUid) async {
    if (!AgoraConfig.isConfigured || roomId.isEmpty || myUid.isEmpty) {
      return false;
    }
    if (_roomId == roomId && _myUid == myUid && _joined) return true;
    await stop();
    final generation = ++_generation;
    _roomId = roomId;
    _myUid = myUid;
    _channel = AgoraConfig.channelFor(roomId);
    _agoraUid = AgoraConfig.agoraUidFor(myUid);
    _joining = true;
    _setStatus(VoiceStatus.connecting);
    try {
      final engine = await _ensureEngine();
      if (generation != _generation) return false;
      final token = await _fetchToken();
      if (generation != _generation) return false;
      final completer = Completer<bool>();
      _joinCompleter = completer;
      await engine.joinChannel(
        token: token,
        channelId: _channel!,
        uid: _agoraUid!,
        options: _mediaOptions(),
      );
      final joined = await completer.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => false,
      );
      if (generation != _generation) {
        // Join may have completed natively after stop() raced us;
        // leaving that session alive leaks audio into the old room
        // and blocks the next join as "already in channel".
        try {
          await engine.leaveChannel();
        } catch (_) {}
        return false;
      }
      if (!joined) {
        _lastError ??= 'Agora join timed out';
        await stop();
        _setStatus(VoiceStatus.error, _lastError);
        return false;
      }
      _joined = true;
      _joining = false;
      _lastError = null;
      await _applySpeakerRoute();
      await _syncPublish();
      _refreshStatus();
      return true;
    } catch (error) {
      final detail = '$error';
      _lastError =
          'Agora unavailable: '
          '${detail.length > 140 ? detail.substring(0, 140) : detail}';
      final stillCurrent = generation == _generation;
      await stop();
      if (stillCurrent) _setStatus(VoiceStatus.error, _lastError);
      return false;
    }
  }

  ChannelMediaOptions _mediaOptions() {
    final seated = _localSeated;
    final publish = seated && !_localMuted && _permissionGranted;
    return ChannelMediaOptions(
      channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      clientRoleType: seated
          ? ClientRoleType.clientRoleBroadcaster
          : ClientRoleType.clientRoleAudience,
      audienceLatencyLevel:
          AudienceLatencyLevelType.audienceLatencyLevelUltraLowLatency,
      publishMicrophoneTrack: publish,
      publishCameraTrack: false,
      publishScreenCaptureAudio: false,
      publishScreenCaptureVideo: false,
      autoSubscribeAudio: true,
      autoSubscribeVideo: false,
      enableAudioRecordingOrPlayout: true,
    );
  }

  Future<RtcEngine> _ensureEngine() async {
    final existing = _engine;
    if (existing != null && _engineReady) return existing;
    final engine = existing ?? createAgoraRtcEngine();
    _engine = engine;
    await engine.initialize(
      RtcEngineContext(
        appId: AgoraConfig.appIdValue,
        channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
        audioScenario: AudioScenarioType.audioScenarioChatroom,
      ),
    );
    _handler ??= _buildHandler();
    engine.registerEventHandler(_handler!);
    // Voice only: no camera module, no video subscription.
    await engine.disableVideo();
    await engine.enableAudio();
    // Clear social voice: 48 kHz mono music-standard encoding with
    // the chatroom scenario (Agora 3A echo cancellation / noise
    // suppression / gain control stay on by default in this setup).
    await engine.setAudioProfile(
      profile: AudioProfileType.audioProfileMusicStandard,
      scenario: AudioScenarioType.audioScenarioChatroom,
    );
    await engine.enableAudioVolumeIndication(
      interval: 250,
      smooth: 3,
      reportVad: true,
    );
    await engine.setDefaultAudioRouteToSpeakerphone(_speakerOn);
    _engineReady = true;
    return engine;
  }

  RtcEngineEventHandler _buildHandler() {
    return RtcEngineEventHandler(
      onJoinChannelSuccess: (connection, elapsed) {
        if (connection.channelId != _channel) return;
        _joined = true;
        _joining = false;
        final completer = _joinCompleter;
        if (completer != null && !completer.isCompleted) {
          completer.complete(true);
        }
      },
      onRejoinChannelSuccess: (connection, elapsed) {
        if (connection.channelId != _channel) return;
        _joined = true;
        _lastError = null;
        unawaited(_syncPublish());
        _refreshStatus();
      },
      onLeaveChannel: (connection, stats) {
        if (connection.channelId != _channel) return;
        _joined = false;
        _publishing = false;
        _remoteAgoraUids.clear();
        _levels.clear();
        _emitSpeaking();
      },
      onUserJoined: (connection, remoteUid, elapsed) {
        if (connection.channelId != _channel) return;
        _remoteAgoraUids.add(remoteUid);
      },
      onUserOffline: (connection, remoteUid, reason) {
        if (connection.channelId != _channel) return;
        _remoteAgoraUids.remove(remoteUid);
        final uid = _uidByAgoraUid[remoteUid];
        if (uid != null) _levels.remove(uid);
        _emitSpeaking();
      },
      onUserMuteAudio: (connection, remoteUid, muted) {
        if (!muted) return;
        final uid = _uidByAgoraUid[remoteUid];
        if (uid != null && _levels.remove(uid) != null) _emitSpeaking();
      },
      onAudioVolumeIndication: (connection, speakers, speakerNumber, total) {
        if (connection.channelId != _channel) return;
        var sawRemote = false;
        for (final speaker in speakers) {
          final agoraUid = speaker.uid ?? -1;
          final level = ((speaker.volume ?? 0) / 255).clamp(0.0, 1.0);
          if (agoraUid == 0) {
            final me = _myUid;
            if (me != null) _levels[me] = isPublishing ? level : 0;
          } else {
            sawRemote = true;
            final uid = _uidByAgoraUid[agoraUid];
            if (uid != null) _levels[uid] = level;
          }
        }
        if (sawRemote || speakers.isEmpty) {
          // Remote callback lists only the loudest speakers; anyone
          // not listed is silent now, so their glow must clear.
          final listed = speakers
              .map((speaker) => _uidByAgoraUid[speaker.uid])
              .whereType<String>()
              .toSet();
          for (final uid in _levels.keys.toList()) {
            if (uid != _myUid && !listed.contains(uid)) {
              _levels[uid] = 0;
            }
          }
        }
        _emitSpeaking();
      },
      onConnectionStateChanged: (connection, state, reason) {
        if (connection.channelId != _channel) return;
        switch (state) {
          case ConnectionStateType.connectionStateConnecting:
          case ConnectionStateType.connectionStateReconnecting:
            if (_joined) _setStatus(VoiceStatus.connecting);
          case ConnectionStateType.connectionStateConnected:
            _joined = true;
            _lastError = null;
            unawaited(_syncPublish());
            _refreshStatus();
          case ConnectionStateType.connectionStateFailed:
            _joined = false;
            _publishing = false;
            _setStatus(
              VoiceStatus.error,
              reason == ConnectionChangedReasonType.connectionChangedInvalidToken &&
                      AgoraConfig.allowNoTokenTesting &&
                      !AgoraConfig.hasSecureTokenEndpoint
                  ? describeError(
                      ErrorCodeType.errInvalidToken,
                      noToken: true,
                    )
                  : 'Agora connection failed (${reason.name})',
            );
            final completer = _joinCompleter;
            if (completer != null && !completer.isCompleted) {
              completer.complete(false);
            }
          case ConnectionStateType.connectionStateDisconnected:
            if (_joined) {
              _joined = false;
              _publishing = false;
              _setStatus(
                VoiceStatus.error,
                'Agora disconnected (${reason.name})',
              );
            }
        }
      },
      onError: (err, msg) {
        if (err == ErrorCodeType.errOk) return;
        final described = describeError(
          err,
          noToken: AgoraConfig.allowNoTokenTesting &&
              !AgoraConfig.hasSecureTokenEndpoint,
        );
        final detail = msg.trim().isEmpty ? err.name : '${err.name}: $msg';
        _lastError = described == 'Agora error ${err.name}'
            ? 'Agora error $detail'
            : described;
        final completer = _joinCompleter;
        if (!_joined && completer != null && !completer.isCompleted) {
          completer.complete(false);
        } else if (_joined && _isFatalError(err)) {
          // Recoverable SDK errors stay in the diagnostic only;
          // fatal ones surface so HybridVoiceService can fall back.
          _setStatus(VoiceStatus.error, _lastError);
        }
      },
      onPermissionError: (permissionType) {
        _permissionGranted = false;
        _setStatus(
          VoiceStatus.permissionDenied,
          'Microphone permission denied',
        );
      },
      onTokenPrivilegeWillExpire: (connection, token) {
        unawaited(_renewToken());
      },
      onRequestToken: (connection) {
        unawaited(_renewToken());
      },
    );
  }

  /// Plain reason for the sound log. The common trap: the Agora
  /// Default Project has the App Certificate enabled, so a
  /// no-token testing build can never join it (errInvalidToken)
  /// and voice silently falls back. Say exactly that instead of
  /// a bare error code.
  static String describeError(ErrorCodeType err, {required bool noToken}) {
    if (noToken &&
        (err == ErrorCodeType.errInvalidToken ||
            err == ErrorCodeType.errTokenExpired)) {
      return 'Agora join rejected: this Agora project has the App '
          'Certificate enabled (App ID + Token mode), so it needs a '
          'token. Deploy the free Render token server (token-server/ '
          'plus render.yaml), delete tools/agora.local.env, and '
          'release again with the Render /agoraToken endpoint';
    }
    return 'Agora error ${err.name}';
  }

  static bool _isFatalError(ErrorCodeType err) {
    return switch (err) {
      ErrorCodeType.errInvalidAppId ||
      ErrorCodeType.errInvalidChannelName ||
      ErrorCodeType.errInvalidToken ||
      ErrorCodeType.errTokenExpired ||
      ErrorCodeType.errJoinChannelRejected ||
      ErrorCodeType.errAlreadyInUse ||
      ErrorCodeType.errNotInitialized ||
      ErrorCodeType.errClientIsBannedByServer ||
      ErrorCodeType.errSetClientRoleNotAuthorized => true,
      _ => false,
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

  /// Token POST that survives a free-host cold start. The token
  /// server runs on Render's free plan, which spins down after
  /// ~15 idle minutes and can take about a minute to wake; a single
  /// 10-second timeout made the first join after idle fail and fall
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

  /// Short-lived token from the secure endpoint, or '' in explicit
  /// no-token testing mode. Throws with a readable message on any
  /// failure so start() can fall back instead of joining silently.
  Future<String> _fetchToken() async {
    final endpoint = AgoraConfig.tokenEndpointUri;
    if (endpoint == null) {
      if (AgoraConfig.allowNoTokenTesting) return '';
      throw StateError('Agora token endpoint is not configured');
    }
    final user = (_auth ?? FirebaseAuth.instance).currentUser;
    if (user == null) {
      throw StateError('Sign in again to join voice');
    }
    final idToken = await user.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Sign in again to join voice');
    }
    final response = await postTokenWithColdStartRetry(
      () => _http.post(
        endpoint,
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'roomId': _roomId,
          'channelName': _channel,
          'uid': _agoraUid,
          // Publisher privilege only while seated; the server
          // re-checks the Firestore seat before issuing it.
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
    final uid = (decoded['uid'] as num?)?.toInt();
    final channel = decoded['channelName']?.toString();
    if (token.isEmpty) {
      throw StateError('Voice token response was empty');
    }
    if (uid != null && uid != _agoraUid) {
      throw StateError('Voice token UID did not match this account');
    }
    if (channel != null && channel.isNotEmpty && channel != _channel) {
      throw StateError('Voice token channel did not match this room');
    }
    _tokenIsPublisher = _localSeated;
    return token;
  }

  Future<void> _renewToken() {
    final run = _tokenChain.then((_) async {
      final engine = _engine;
      if (engine == null || !_joined || _channel == null) return;
      try {
        final token = await _fetchToken();
        if (token.isEmpty) {
          _setStatus(
            VoiceStatus.error,
            'Agora token expired; secure token server required',
          );
          return;
        }
        await engine.renewToken(token);
        _lastError = null;
      } catch (error) {
        _setStatus(VoiceStatus.error, 'Agora token renewal failed');
      }
    });
    _tokenChain = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
  }) async {
    _localSeated = localSeated;
    _localMuted = localMuted;
    _uidByAgoraUid
      ..clear()
      ..addEntries(
        members.map(
          (member) => MapEntry(AgoraConfig.agoraUidFor(member.uid), member.uid),
        ),
      );
    if (_myUid != null) {
      _uidByAgoraUid[AgoraConfig.agoraUidFor(_myUid!)] = _myUid!;
    }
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
  /// toggles all call this; concurrent runs could race role/publish
  /// flips against each other and leave the mic in the wrong state.
  Future<void> _syncPublish() {
    final run = _syncChain.then((_) => _syncPublishNow());
    _syncChain = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<void> _syncPublishNow() async {
    final engine = _engine;
    if (engine == null || !_joined) return;
    if (_localSeated && !_localMuted && !_permissionGranted) {
      final permission = await Permission.microphone.status;
      _permissionGranted = permission.isGranted;
    }
    final shouldPublish = _localSeated && !_localMuted && _permissionGranted;
    try {
      if (AgoraConfig.hasSecureTokenEndpoint &&
          _tokenIsPublisher != null &&
          _tokenIsPublisher != _localSeated) {
        final token = await _fetchToken();
        await engine.renewToken(token);
      }
      // Role first (audience cannot publish), then media options,
      // then capture/mute. Leaving the seat demotes to audience and
      // stops capture, so no mic audio can leak from the audience.
      await engine.setClientRole(
        role: _localSeated
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
        options: const ClientRoleOptions(
          audienceLatencyLevel:
              AudienceLatencyLevelType.audienceLatencyLevelUltraLowLatency,
        ),
      );
      await engine.updateChannelMediaOptions(_mediaOptions());
      await engine.enableLocalAudio(shouldPublish);
      await engine.muteLocalAudioStream(!shouldPublish);
      _publishing = shouldPublish;
      if (!shouldPublish && _myUid != null) {
        _levels[_myUid!] = 0;
        _emitSpeaking();
      }
    } catch (error) {
      _publishing = false;
      _setStatus(VoiceStatus.error, 'Agora publish update failed');
    }
  }

  void setMuted(bool muted) {
    _localMuted = muted;
    if (_joined) {
      unawaited(_syncPublish());
      _refreshStatus();
    }
  }

  Future<void> _applySpeakerRoute() async {
    final engine = _engine;
    if (engine == null) return;
    try {
      await engine.setDefaultAudioRouteToSpeakerphone(_speakerOn);
      if (_joined) await engine.setEnableSpeakerphone(_speakerOn);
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
    final wasJoined = _joined || _joining;
    _joined = false;
    _joining = false;
    _publishing = false;
    _roomId = null;
    _myUid = null;
    _agoraUid = null;
    _channel = null;
    _localSeated = false;
    _localMuted = true;
    _tokenIsPublisher = null;
    _remoteAgoraUids.clear();
    _levels.clear();
    final completer = _joinCompleter;
    _joinCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(false);
    }
    final engine = _engine;
    if (engine != null && wasJoined) {
      try {
        await engine.muteLocalAudioStream(true);
        await engine.enableLocalAudio(false);
        await engine.leaveChannel();
      } catch (_) {}
    }
    _setStatus(VoiceStatus.idle);
  }

  void dispose() {
    unawaited(() async {
      await stop();
      final engine = _engine;
      final handler = _handler;
      _engine = null;
      _handler = null;
      _engineReady = false;
      if (engine != null) {
        if (handler != null) engine.unregisterEventHandler(handler);
        await engine.release();
      }
    }());
  }
}
