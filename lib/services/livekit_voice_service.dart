// AudioManager session APIs are experimental in livekit_client 2.15
// (pinned in pubspec.lock); the communication-session re-apply in
// _applySpeakerRoute is the only use.
// ignore_for_file: experimental_member_use
import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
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
  void Function(String diagnostic)? onDiagnostic;

  lk.Room? _room;
  lk.EventsListener<lk.RoomEvent>? _listener;
  bool _joined = false;
  bool _joining = false;
  bool _intentionalDisconnect = false;
  String? _roomId;
  String? _myUid;
  bool _localSeated = false;
  bool _localMuted = true;
  bool _hostMuted = false;
  int _autoRejoinAttempts = 0;
  Timer? _autoRejoinTimer;
  String? _lastDisconnectReason;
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
  Timer? _tokenRefreshTimer;
  int _publishRetryCount = 0;
  DateTime? _lastGrantAttemptAt;
  bool? _lastGrantAttemptSeated;
  DateTime? _tokenExpiresAt;
  String? _localMicPublicationSid;
  bool _audioPlaybackPlaying = false;
  String _audioRouteState = 'route not applied';
  final List<String> _eventLog = [];
  final Map<String, double> _levels = {};
  int _levelPollCount = 0;

  VoiceStatus get status => _status;
  String? get roomId => _roomId;
  bool get speakerOn => _speakerOn;
  bool get isPublishing => _publishing && !_localMuted;

  /// The publish grant this phone should hold right now. A
  /// host-muted seated user must hold a subscribe-only token: the
  /// token server (correctly) refuses a publisher token while
  /// mutedByHost is set, and asking for one anyway looped through
  /// 403 retries into a false "Voice could not connect" error even
  /// though hearing worked and the mute was intentional.
  bool get _desiredCanPublish => _localSeated && !_hostMuted;

  static bool desiredCanPublish({
    required bool seated,
    required bool hostMuted,
  }) => seated && !hostMuted;

  /// Full disconnects that may auto-rejoin. Duplicate identity
  /// means the same account joined elsewhere: rejoining would kick
  /// that session and ping-pong forever, so it stays a manual
  /// Retry. Participant removed is a moderation action, never
  /// auto-rejoined.
  static bool shouldAutoRejoin(String? reason, int attempts) =>
      attempts < 2 &&
      reason != 'duplicateIdentity' &&
      reason != 'participantRemoved' &&
      reason != 'clientInitiated';

  String get diagnostic {
    final seat = _localSeated
        ? (_hostMuted ? 'seat yes, host muted' : 'seat yes')
        : 'listener';
    final mic = _localMuted ? 'mic muted' : 'mic open';
    final join = _joined
        ? 'room joined'
        : _joining
        ? 'room joining'
        : 'room not joined';
    final grant = _tokenCanPublish == true
        ? 'publish grant yes'
        : 'publish grant no';
    final localPublication = _localMicPublication();
    final publish = _publishing && localPublication != null
        ? 'mic publication verified ${_shortId(localPublication.sid)}'
        : 'mic publication NOT verified';
    final permission = _permissionGranted
        ? 'mic permission granted'
        : 'mic permission NOT granted';
    final remote = _room?.remoteParticipants.length ?? 0;
    var remoteMicPublished = 0;
    var remoteMicSubscribed = 0;
    var remoteMicUnmuted = 0;
    for (final participant
        in _room?.remoteParticipants.values ?? const <lk.RemoteParticipant>[]) {
      for (final publication in participant.audioTrackPublications) {
        if (publication.source != lk.TrackSource.microphone) continue;
        remoteMicPublished++;
        if (publication.subscribed && publication.track != null) {
          remoteMicSubscribed++;
          if (!publication.muted && !publication.track!.muted) {
            remoteMicUnmuted++;
          }
        }
      }
    }
    final playback = _audioPlaybackPlaying
        ? 'audio playback playing'
        : 'audio playback not confirmed';
    final localLevel = _room?.localParticipant?.audioLevel ?? 0;
    var remoteLevel = 0.0;
    for (final participant
        in _room?.remoteParticipants.values ?? const <lk.RemoteParticipant>[]) {
      if (participant.audioLevel > remoteLevel) {
        remoteLevel = participant.audioLevel;
      }
    }
    final stage = voiceStage(
      joined: _joined,
      seated: _localSeated,
      muted: _localMuted,
      canPublish: _tokenCanPublish == true,
      permissionGranted: _permissionGranted,
      micPublishing: localPublication != null,
      remotePublished: remoteMicPublished,
      remoteSubscribed: remoteMicSubscribed,
      playbackPlaying: _audioPlaybackPlaying,
      hostMuted: _hostMuted,
    );
    final expiry = _tokenExpiresAt == null
        ? 'token expiry unknown'
        : 'token expires in '
              '${_tokenExpiresAt!.difference(DateTime.now()).inMinutes} min';
    final events = _eventLog.isEmpty
        ? 'no voice events yet'
        : 'events: ${_eventLog.join(' > ')}';
    return 'stage=$stage, ${LiveKitConfig.buildDiagnostic}, $join, $seat, $mic, '
        '$grant, $publish, $permission, $remote remote participants, '
        'remote mic published $remoteMicPublished, '
        'subscribed $remoteMicSubscribed, unmuted $remoteMicUnmuted, '
        '$playback, local level ${localLevel.toStringAsFixed(3)}, '
        'remote level ${remoteLevel.toStringAsFixed(3)}, '
        '$_audioRouteState, $expiry, '
        'auto-rejoin attempts $_autoRejoinAttempts'
        '${_lastDisconnectReason == null ? '' : ', last disconnect $_lastDisconnectReason'}, $events'
        '${_lastError == null ? '' : ', last error $_lastError'}';
  }

  static bool isVerifiedMicPublication({
    required bool hasPublication,
    required bool hasTrack,
    required bool publicationMuted,
    required bool trackMuted,
    required bool microphoneEnabled,
  }) =>
      hasPublication &&
      hasTrack &&
      !publicationMuted &&
      !trackMuted &&
      microphoneEnabled;

  /// One-line stage for the Settings diagnostic screenshot: the
  /// first voice step that has not completed yet.
  static String voiceStage({
    required bool joined,
    required bool seated,
    required bool muted,
    required bool canPublish,
    required bool permissionGranted,
    required bool micPublishing,
    required int remotePublished,
    required int remoteSubscribed,
    required bool playbackPlaying,
    bool hostMuted = false,
  }) {
    if (!joined) return 'not joined';
    // Host mute is a correct, enforced state, not a voice failure:
    // the token is subscribe-only until the host removes the mute.
    if (seated && hostMuted) return 'host muted (subscribe only)';
    if (seated && !canPublish) return 'waiting publish grant';
    if (seated && !muted && !permissionGranted) {
      return 'mic permission missing';
    }
    if (seated && !muted && !micPublishing) return 'mic not publishing';
    if (remotePublished > 0 && remoteSubscribed == 0) {
      return 'remote mic not subscribed';
    }
    if (remoteSubscribed > 0 && !playbackPlaying) {
      return 'remote playback not confirmed';
    }
    return 'voice path ready';
  }

  static Duration tokenRefreshDelay(DateTime expiresAt, DateTime now) {
    final refreshAt = expiresAt.subtract(const Duration(minutes: 5));
    final delay = refreshAt.difference(now);
    return delay.isNegative ? const Duration(seconds: 5) : delay;
  }

  static String _shortId(String value) =>
      value.length <= 6 ? value : '...${value.substring(value.length - 6)}';

  void _logEvent(String event) {
    final stamp = DateTime.now().toIso8601String().substring(11, 19);
    final entry = '$stamp $event';
    _eventLog.add(entry);
    if (_eventLog.length > 14) {
      _eventLog.removeRange(0, _eventLog.length - 14);
    }
    developer.log(entry, name: 'MiniVoicePartyVoice');
    onDiagnostic?.call(diagnostic);
  }

  lk.LocalTrackPublication? _localMicPublication() {
    final local = _room?.localParticipant;
    if (local == null) return null;
    final publication = local.getTrackPublicationBySource(
      lk.TrackSource.microphone,
    );
    if (publication == null) return null;
    final verified = isVerifiedMicPublication(
      hasPublication: true,
      hasTrack: publication.track != null,
      publicationMuted: publication.muted,
      trackMuted: publication.track?.muted ?? true,
      microphoneEnabled: local.isMicrophoneEnabled(),
    );
    return verified ? publication : null;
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
    if (_localSeated && _hostMuted) {
      _setStatus(VoiceStatus.muted);
    } else if (_localSeated && !_localMuted && !_permissionGranted) {
      _setStatus(
        VoiceStatus.permissionDenied,
        'Microphone access is turned off. Please allow microphone access in your phone settings to speak.',
      );
    } else if (_localMuted || !_localSeated) {
      _setStatus(VoiceStatus.muted);
    } else if (_tokenCanPublish == true &&
        _publishing &&
        _localMicPublication() != null) {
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
  Future<bool> start(
    String roomId,
    String myUid, {
    bool initialSeated = false,
    bool initialMuted = true,
    bool initialHostMuted = false,
    bool autoRejoin = false,
  }) async {
    if (!LiveKitConfig.isConfigured || roomId.isEmpty || myUid.isEmpty) {
      return false;
    }
    if (_roomId == roomId && _myUid == myUid && _joined) return true;
    if (!autoRejoin) _autoRejoinAttempts = 0;
    await stop();
    final generation = ++_generation;
    _roomId = roomId;
    _myUid = myUid;
    _localSeated = initialSeated;
    _hostMuted = initialHostMuted;
    _localMuted = initialMuted || initialHostMuted;
    _joining = true;
    _logEvent(
      'join start seat=$initialSeated muted=$initialMuted '
      'room=${LiveKitConfig.roomNameFor(roomId)}',
    );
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
      if (stillCurrent &&
          autoRejoin &&
          shouldAutoRejoin(null, _autoRejoinAttempts)) {
        _autoRejoinAttempts++;
        _logEvent('auto-rejoin retry attempt $_autoRejoinAttempts');
        _setStatus(VoiceStatus.connecting);
        _autoRejoinTimer?.cancel();
        _autoRejoinTimer = Timer(const Duration(seconds: 3), () {
          unawaited(
            start(
              roomId,
              myUid,
              initialSeated: initialSeated,
              initialMuted: initialMuted,
              initialHostMuted: initialHostMuted,
              autoRejoin: true,
            ),
          );
        });
        return false;
      }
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
    final grant =
        prefetchedGrant ??
        await _fetchTokenWithSeatRetry(
          generation,
          publisher: _desiredCanPublish,
        );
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
          // Keep the published mic track attached while seated and
          // muted. Stopping capture on every mute made unmute depend
          // on a native capture restart; the muted publication still
          // sends no voice, and leaving the seat disconnects it.
          stopAudioCaptureOnMute: false,
        ),
      ),
    );
    _room = room;
    _listener = room.createListener()
      ..on<lk.RoomConnectedEvent>((event) {
        _logEvent(
          'room connected remote=${event.room.remoteParticipants.length}',
        );
      })
      ..on<lk.RoomReconnectingEvent>((_) {
        _logEvent('room reconnecting');
        if (_joined) _setStatus(VoiceStatus.connecting);
      })
      ..on<lk.RoomResumingEvent>((_) {
        _logEvent('room resuming');
        if (_joined) _setStatus(VoiceStatus.connecting);
      })
      ..on<lk.RoomAttemptReconnectEvent>((event) {
        _logEvent(
          'reconnect attempt ${event.attempt}/${event.maxAttemptsRetry}',
        );
      })
      ..on<lk.RoomReconnectedEvent>((_) {
        _logEvent('room reconnected');
        if (!_joined) return;
        _lastError = null;
        unawaited(_ensureRemoteMicSubscriptions());
        unawaited(_syncPublish());
        _refreshStatus();
      })
      ..on<lk.RoomDisconnectedEvent>((event) {
        _logEvent(
          'room disconnected reason=${event.reason} '
          'intentional=$_intentionalDisconnect',
        );
        if (_intentionalDisconnect || !_joined) return;
        _joined = false;
        _publishing = false;
        _audioPlaybackPlaying = false;
        _levels.clear();
        _emitSpeaking();
        _lastDisconnectReason = '${event.reason}';
        final reasonName = event.reason?.name;
        if (shouldAutoRejoin(reasonName, _autoRejoinAttempts) &&
            _roomId != null &&
            _myUid != null) {
          // SDK reconnect covers transient drops; a full disconnect
          // (server shutdown / network reset) used to leave the
          // room silent until a manual Retry. Rejoin the same
          // LiveKit room with the same seat/mute/host-mute state,
          // at most twice, then surface the error honestly.
          _autoRejoinAttempts++;
          final roomId = _roomId!;
          final myUid = _myUid!;
          final seated = _localSeated;
          final muted = _localMuted;
          final hostMuted = _hostMuted;
          _logEvent(
            'auto-rejoin scheduled attempt $_autoRejoinAttempts '
            'reason=$reasonName',
          );
          _setStatus(VoiceStatus.connecting);
          _autoRejoinTimer?.cancel();
          _autoRejoinTimer = Timer(const Duration(seconds: 2), () {
            unawaited(
              start(
                roomId,
                myUid,
                initialSeated: seated,
                initialMuted: muted,
                initialHostMuted: hostMuted,
                autoRejoin: true,
              ),
            );
          });
          return;
        }
        _setStatus(
          VoiceStatus.error,
          reasonName == 'duplicateIdentity'
              ? 'Voice is active on another device for this account. '
                    'Please tap Retry voice to use it here.'
              : 'Voice disconnected. Please tap Retry voice.',
        );
      })
      ..on<lk.ParticipantConnectedEvent>((event) {
        _logEvent(
          'remote participant joined ${_shortId(event.participant.identity)}',
        );
        unawaited(_ensureRemoteMicSubscriptions());
      })
      ..on<lk.ParticipantDisconnectedEvent>((event) {
        _logEvent(
          'remote participant left ${_shortId(event.participant.identity)}',
        );
        if (_levels.remove(event.participant.identity) != null) {
          _emitSpeaking();
        }
      })
      ..on<lk.TrackPublishedEvent>((event) {
        _logEvent(
          'remote track published ${_shortId(event.participant.identity)} '
          'source=${event.publication.source} '
          'sid=${_shortId(event.publication.sid)} '
          'muted=${event.publication.muted}',
        );
        unawaited(_ensureRemoteMicSubscriptions());
      })
      ..on<lk.TrackUnpublishedEvent>((event) {
        _logEvent(
          'remote track unpublished ${_shortId(event.participant.identity)} '
          'source=${event.publication.source} '
          'sid=${_shortId(event.publication.sid)}',
        );
      })
      ..on<lk.LocalTrackPublishedEvent>((event) {
        _localMicPublicationSid = event.publication.sid;
        _logEvent(
          'local track published source=${event.publication.source} '
          'sid=${_shortId(event.publication.sid)} '
          'muted=${event.publication.muted}',
        );
        _publishing = _localMicPublication() != null;
        _refreshStatus();
      })
      ..on<lk.LocalTrackUnpublishedEvent>((event) {
        _logEvent(
          'local track unpublished source=${event.publication.source} '
          'sid=${_shortId(event.publication.sid)}',
        );
        if (_localMicPublicationSid == event.publication.sid) {
          _localMicPublicationSid = null;
        }
        _publishing = false;
        _refreshStatus();
      })
      ..on<lk.TrackSubscribedEvent>((event) {
        _logEvent(
          'remote track subscribed ${_shortId(event.participant.identity)} '
          'source=${event.publication.source} '
          'sid=${_shortId(event.publication.sid)} '
          'muted=${event.publication.muted} '
          'stream=${event.publication.streamState}',
        );
        unawaited(_startRemoteMicPlayback(event.publication));
      })
      ..on<lk.TrackSubscriptionExceptionEvent>((event) {
        _logEvent(
          'remote subscription failed '
          'participant=${event.participant == null ? 'unknown' : _shortId(event.participant!.identity)} '
          'reason=${event.reason}',
        );
        _lastError = 'Remote voice subscription failed: ${event.reason}';
      })
      ..on<lk.TrackUnsubscribedEvent>((event) {
        _logEvent(
          'remote track unsubscribed ${_shortId(event.participant.identity)} '
          'source=${event.publication.source} '
          'sid=${_shortId(event.publication.sid)}',
        );
      })
      ..on<lk.TrackMutedEvent>((event) {
        _logEvent(
          'track muted ${_shortId(event.participant.identity)} '
          'source=${event.publication.source} '
          'sid=${_shortId(event.publication.sid)}',
        );
        if (event.participant.identity == _myUid) {
          _publishing = _localMicPublication() != null;
          _refreshStatus();
        }
      })
      ..on<lk.TrackUnmutedEvent>((event) {
        _logEvent(
          'track unmuted ${_shortId(event.participant.identity)} '
          'source=${event.publication.source} '
          'sid=${_shortId(event.publication.sid)}',
        );
        if (event.participant.identity == _myUid) {
          _publishing = _localMicPublication() != null;
          _refreshStatus();
        } else {
          unawaited(_ensureRemoteMicSubscriptions());
        }
      })
      ..on<lk.TrackStreamStateUpdatedEvent>((event) {
        _logEvent(
          'remote stream ${_shortId(event.participant.identity)} '
          'sid=${_shortId(event.publication.sid)} '
          'state=${event.streamState}',
        );
      })
      ..on<lk.AudioPlaybackStatusChanged>((event) {
        _audioPlaybackPlaying = event.isPlaying;
        _logEvent('audio playback playing=${event.isPlaying}');
      })
      ..on<lk.ParticipantPermissionsUpdatedEvent>((event) {
        _logEvent(
          'participant permissions updated '
          '${_shortId(event.participant.identity)} '
          'canPublish=${event.permissions.canPublish} '
          'canSubscribe=${event.permissions.canSubscribe}',
        );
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
    _tokenExpiresAt = grant.expiresAt;
    _scheduleTokenRefresh(generation);
    _logEvent(
      'token grant canPublish=${grant.canPublish} '
      'expiresAt=${grant.expiresAt?.toIso8601String() ?? 'unknown'}',
    );
    await _applySpeakerRoute();
    try {
      await room.startAudio();
      _audioPlaybackPlaying = room.canPlaybackAudio;
      _logEvent('audio playback start canPlayback=$_audioPlaybackPlaying');
    } catch (error) {
      _audioPlaybackPlaying = false;
      _logEvent('audio playback start failed type=${error.runtimeType}');
    }
    await _ensureRemoteMicSubscriptions();
  }

  Future<void> _ensureRemoteMicSubscriptions() async {
    final room = _room;
    if (room == null) return;
    for (final participant in room.remoteParticipants.values) {
      for (final publication in participant.audioTrackPublications) {
        if (publication.source != lk.TrackSource.microphone) continue;
        try {
          if (!publication.subscribed) {
            _logEvent(
              'remote mic subscribe requested '
              '${_shortId(participant.identity)} '
              'sid=${_shortId(publication.sid)}',
            );
            await publication.subscribe();
          }
          await publication.enable();
          if (publication.subscribed && publication.track != null) {
            await _startRemoteMicPlayback(publication);
          }
        } catch (error) {
          _logEvent(
            'remote mic subscribe failed ${_shortId(participant.identity)} '
            'sid=${_shortId(publication.sid)} type=${error.runtimeType}',
          );
          _lastError = 'Remote voice subscription failed: $error';
        }
      }
    }
    onDiagnostic?.call(diagnostic);
  }

  Future<void> _startRemoteMicPlayback(
    lk.RemoteTrackPublication publication,
  ) async {
    if (publication.source != lk.TrackSource.microphone) return;
    final track = publication.track;
    if (track == null) return;
    try {
      await publication.enable();
      final started = await track.start();
      await track.enable();
      try {
        await rtc.Helper.setVolume(1.0, track.mediaStreamTrack);
      } catch (_) {}
      await _applySpeakerRoute();
      _logEvent(
        'remote mic playback start sid=${_shortId(publication.sid)} '
        'started=$started active=${track.isActive} '
        'enabled=${track.mediaStreamTrack.enabled} muted=${publication.muted} '
        'trackMuted=${track.muted} stream=${publication.streamState}',
      );
    } catch (error) {
      _logEvent(
        'remote mic playback failed sid=${_shortId(publication.sid)} '
        'type=${error.runtimeType}',
      );
      _lastError = 'Remote voice playback failed: $error';
    }
  }

  void _scheduleTokenRefresh(int generation) {
    _tokenRefreshTimer?.cancel();
    final expiresAt = _tokenExpiresAt;
    if (expiresAt == null) return;
    final delay = tokenRefreshDelay(expiresAt, DateTime.now());
    _logEvent('token refresh scheduled in ${delay.inMinutes} min');
    _tokenRefreshTimer = Timer(delay, () {
      if (generation != _generation || !_joined) return;
      unawaited(_enqueueSync(() => _refreshTokenNow(generation)));
    });
  }

  Future<void> _refreshTokenNow(int generation) async {
    if (generation != _generation || !_joined || _room == null) return;
    try {
      _logEvent('token refresh start seat=$_localSeated hostMuted=$_hostMuted');
      final grant = await _fetchTokenWithSeatRetry(
        generation,
        publisher: _desiredCanPublish,
      );
      if (generation != _generation || !_joined) return;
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
      await _syncPublishNow(forceGrantAttempt: true);
      _logEvent('token refresh complete');
    } catch (error) {
      _logEvent('token refresh failed type=${error.runtimeType}');
      _lastError = 'Voice token refresh failed: $error';
      // A refresh that failed after disconnecting left _room null
      // with _joined still true and the old connected/muted status
      // showing for a full minute: voice was dead with no sign.
      // Surface reconnecting at once and retry in seconds.
      if (_room == null) {
        _publishing = false;
        _audioPlaybackPlaying = false;
        _setStatus(
          VoiceStatus.connecting,
          'Voice reconnecting: please wait...',
        );
      }
      _tokenRefreshTimer?.cancel();
      _tokenRefreshTimer = Timer(const Duration(seconds: 15), () {
        if (generation == _generation && _joined) {
          unawaited(_enqueueSync(() => _refreshTokenNow(generation)));
        }
      });
      _schedulePublishRetry(error);
    }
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
    // Self-heal every ~5 seconds: if a remote mic is published but
    // not subscribed, or playback is not confirmed (for example
    // after room music took the media audio focus), re-subscribe,
    // restart playback and re-apply the communication route.
    if (++_levelPollCount % 20 == 0) {
      var remotePublished = 0;
      var remoteSubscribed = 0;
      for (final participant in room.remoteParticipants.values) {
        for (final publication in participant.audioTrackPublications) {
          if (publication.source != lk.TrackSource.microphone) continue;
          remotePublished++;
          if (publication.subscribed && publication.track != null) {
            remoteSubscribed++;
          }
        }
      }
      if (remotePublished > remoteSubscribed ||
          (remoteSubscribed > 0 && !_audioPlaybackPlaying)) {
        _logEvent(
          'voice self-heal published=$remotePublished '
          'subscribed=$remoteSubscribed playback=$_audioPlaybackPlaying',
        );
        unawaited(refreshAudioRoute());
      }
    }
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

  Future<_LiveKitGrant> _fetchTokenWithSeatRetry(
    int generation, {
    required bool publisher,
  }) {
    // A seat change during the fetch must not kill the whole join.
    // The grant is for the seat state captured by the caller; after
    // connecting, _syncPublishNow reconciles it with the latest
    // seat state and reconnects only if the grant is stale.
    return retryOnSeatNotVisible(() async {
      if (generation != _generation) {
        throw StateError('Voice join superseded');
      }
      _logEvent('token fetch start publisher=$publisher');
      final grant = await _fetchToken(publisher: publisher);
      _logEvent('token fetch complete canPublish=${grant.canPublish}');
      return grant;
    });
  }

  /// Short-lived LiveKit token + server URL from the secure
  /// endpoint. Throws with a readable message on any failure so
  /// start() can fall back instead of joining silently.
  Future<_LiveKitGrant> _fetchToken({required bool publisher}) async {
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
          'role': publisher ? 'publisher' : 'subscriber',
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
    final expiresAtSeconds = (decoded['expiresAt'] as num?)?.toInt();
    return _LiveKitGrant(
      token: token,
      url: url,
      canPublish: decoded['role']?.toString() == 'publisher',
      expiresAt: expiresAtSeconds == null
          ? DateTime.now().add(const Duration(minutes: 55))
          : DateTime.fromMillisecondsSinceEpoch(expiresAtSeconds * 1000),
    );
  }

  Future<bool> _refreshMicPermission({bool request = false}) async {
    try {
      final permission = request
          ? await Permission.microphone.request()
          : await Permission.microphone.status;
      _logEvent('mic permission granted=${permission.isGranted}');
      return permission.isGranted;
    } catch (error) {
      _logEvent('mic permission check failed type=${error.runtimeType}');
      return false;
    }
  }

  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
    bool hostMuted = false,
  }) async {
    if (localSeated != _localSeated || hostMuted != _hostMuted) {
      // Fresh seat state gets a fresh publish-retry budget.
      _publishRetryCount = 0;
      _publishRetryTimer?.cancel();
    }
    if (localSeated != _localSeated ||
        localMuted != _localMuted ||
        hostMuted != _hostMuted) {
      _logEvent(
        'seat state seated=$localSeated muted=$localMuted '
        'hostMuted=$hostMuted joined=$_joined',
      );
    }
    _localSeated = localSeated;
    _hostMuted = hostMuted;
    // Host mute always wins over the local mic toggle.
    _localMuted = localMuted || hostMuted;
    if (requestPermission && localSeated && !localMuted && !hostMuted) {
      // Request even while the join is still in flight: returning
      // early here meant unmute during join never asked, the UI
      // showed mic open, and publish later ran without permission.
      _permissionGranted = await _refreshMicPermission(request: true);
      if (!_permissionGranted) {
        _setStatus(
          VoiceStatus.permissionDenied,
          'Microphone access is turned off. Please allow microphone access in your phone settings to speak.',
        );
        await _syncPublish();
        return false;
      }
    } else if (localSeated && !localMuted && !hostMuted) {
      _permissionGranted = await _refreshMicPermission();
    }
    if (!_joined) return true;
    await _syncPublish();
    _refreshStatus();
    return _permissionGranted || localMuted || hostMuted || !localSeated;
  }

  /// Serialized: heartbeat member updates, seat changes and mute
  /// toggles all call this; concurrent runs could race the
  /// seat-change reconnect against itself.
  Future<void> _enqueueSync(Future<void> Function() operation) {
    final run = _syncChain.then((_) => operation());
    _syncChain = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<void> _syncPublish({bool forceGrantAttempt = false}) {
    return _enqueueSync(
      () => _syncPublishNow(forceGrantAttempt: forceGrantAttempt),
    );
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
    if (!_joined) return;
    if (_room == null) {
      // Joined flag with no room = token-refresh reconnect failed.
      // Counting retries here surfaces the honest error (with Retry
      // voice) instead of a silent dead mic.
      _schedulePublishRetry(StateError('Voice room reconnect pending'));
      return;
    }
    if (_localSeated && !_localMuted && !_hostMuted && !_permissionGranted) {
      _permissionGranted = await _refreshMicPermission();
    }
    try {
      if (_tokenCanPublish != null && _tokenCanPublish != _desiredCanPublish) {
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
        if (!_desiredCanPublish) await _setMicEnabled(false);
        final lastAttempt = _lastGrantAttemptAt;
        final coolingDown =
            !forceGrantAttempt &&
            lastAttempt != null &&
            _lastGrantAttemptSeated == _desiredCanPublish &&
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
        _lastGrantAttemptSeated = _desiredCanPublish;
        final generation = _generation;
        final grant = await _fetchTokenWithSeatRetry(
          generation,
          publisher: _desiredCanPublish,
        );
        if (generation != _generation) return;
        if (_tokenCanPublish == _desiredCanPublish) {
          // Seat flipped back while fetching; current grant is
          // already right, keep the existing connection.
        } else if (grant.canPublish != _desiredCanPublish) {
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
          !_hostMuted &&
          _permissionGranted &&
          _tokenCanPublish == true;
      _publishing = await _setMicEnabled(shouldPublish);
      if (shouldPublish && !_publishing) {
        throw StateError('Microphone track was not published');
      }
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

  Future<bool> _setMicEnabled(bool enabled) async {
    final local = _room?.localParticipant;
    if (local == null) {
      _logEvent('mic enable skipped: no local participant');
      return false;
    }
    if (!enabled) {
      if (local.isMicrophoneEnabled()) {
        await local.setMicrophoneEnabled(false);
      }
      _publishing = false;
      _logEvent(
        'mic disabled publication='
        '${local.getTrackPublicationBySource(lk.TrackSource.microphone)?.sid == null ? 'none' : _shortId(local.getTrackPublicationBySource(lk.TrackSource.microphone)!.sid)}',
      );
      return false;
    }

    var publication = _localMicPublication();
    if (publication != null) {
      _localMicPublicationSid = publication.sid;
      _logEvent(
        'mic publication already verified sid=${_shortId(publication.sid)}',
      );
      return true;
    }

    // A stale enabled flag with a missing/muted publication is the
    // silent-voice shape: reset it, then create/publish afresh and
    // verify the returned publication instead of assuming success.
    if (local.isMicrophoneEnabled()) {
      _logEvent('mic enabled flag stale; resetting before publish');
      await local.setMicrophoneEnabled(false);
    }
    final returned = await local.setMicrophoneEnabled(true);
    publication =
        _localMicPublication() ??
        (returned != null &&
                returned.source == lk.TrackSource.microphone &&
                returned.track != null &&
                !returned.muted &&
                !returned.track!.muted &&
                local.isMicrophoneEnabled()
            ? returned
            : null);
    if (publication == null) {
      _logEvent(
        'mic publication NOT verified returned=${returned?.sid == null ? 'none' : _shortId(returned!.sid)} '
        'enabled=${local.isMicrophoneEnabled()}',
      );
      return false;
    }
    await publication.track!.enable();
    _localMicPublicationSid = publication.sid;
    _logEvent(
      'mic publication verified sid=${_shortId(publication.sid)} '
      'trackActive=${publication.track!.isActive} '
      'enabled=${publication.track!.mediaStreamTrack.enabled}',
    );
    return true;
  }

  void setMuted(bool muted) {
    // Host mute always wins: a local unmute tap must never clear
    // it in voice state (the grant is subscribe-only until the
    // host removes the mute, then updateMembers restores it).
    _localMuted = muted || _hostMuted;
    if (_joined) {
      unawaited(_syncPublish());
      _refreshStatus();
    }
  }

  /// Re-assert the LiveKit communication audio session and speaker
  /// route. Room music plays on Android's media stream through
  /// just_audio; starting a song can leave the platform audio mode /
  /// focus on media, so voice re-applies its route after music
  /// starts and whenever remote playback is not confirmed.
  Future<void> refreshAudioRoute() async {
    if (!_joined) return;
    await _applySpeakerRoute(reapplySession: true);
    await _ensureRemoteMicSubscriptions();
    final room = _room;
    if (room != null) {
      try {
        await room.startAudio();
        _audioPlaybackPlaying = room.canPlaybackAudio;
      } catch (_) {}
    }
    onDiagnostic?.call(diagnostic);
  }

  Future<void> _applySpeakerRoute({bool reapplySession = false}) async {
    try {
      // Re-apply the communication audio session itself, not only
      // the speaker preference: room music plays on the media
      // stream and can leave the platform session on media, after
      // which remote voice is silent even though tracks are
      // subscribed and playing. setAudioSessionOptions switches
      // the SDK to manual mode, so hand control straight back to
      // automatic (which re-applies the same policy and lets the
      // SDK release the session when the room disconnects).
      if (reapplySession) {
        await lk.AudioManager.instance.setAudioSessionOptions(
          const lk.AudioSessionOptions.communication(),
        );
        if (lk.AudioManager.instance.managementMode ==
            lk.AudioSessionManagementMode.manual) {
          await lk.AudioManager.instance.setAudioSessionManagementMode(
            lk.AudioSessionManagementMode.automatic,
          );
        }
      }
      await lk.AudioManager.instance.setSpeakerOutputPreferred(
        _speakerOn,
        force: _speakerOn,
      );
      final preferred = lk.AudioManager.instance.isSpeakerOutputPreferred;
      _audioRouteState = _speakerOn
          ? 'speaker route preferred=$preferred'
          : 'earpiece route preferred=$preferred';
      _logEvent(
        'audio route applied speaker=$_speakerOn preferred=$preferred '
        'forced=${lk.AudioManager.instance.isSpeakerOutputForced} '
        'session=${lk.AudioManager.instance.managementMode} '
        'mode=${lk.AudioManager.instance.options.android.audioMode} '
        'usage=${lk.AudioManager.instance.options.android.usageType}',
      );
    } catch (error) {
      _audioRouteState = 'audio route failed ${error.runtimeType}';
      _lastError = 'Audio route failed: $error';
      _logEvent('audio route failed type=${error.runtimeType}');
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
    _tokenRefreshTimer?.cancel();
    _tokenRefreshTimer = null;
    _autoRejoinTimer?.cancel();
    _autoRejoinTimer = null;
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
    _hostMuted = false;
    _tokenCanPublish = null;
    _tokenExpiresAt = null;
    _localMicPublicationSid = null;
    _audioPlaybackPlaying = false;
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
    required this.expiresAt,
  });

  final String token;
  final String url;
  final bool canPublish;
  final DateTime? expiresAt;
}
