import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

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

class VoiceService {
  VoiceService({FirebaseFirestore? firestore}) : _firestore = firestore;

  static const int maxPublishers = 8;
  static const double audibleLevelThreshold = 0.01;

  static bool isAudibleLevel(double level) => level >= audibleLevelThreshold;

  /// Clear-voice Opus tuning: 64 kbps mono speech (default WebRTC
  /// often starts far lower and sounds muffled), in-band FEC so
  /// packet loss does not chop words, DTX off so quiet speech is
  /// not cut. Applied to every offer/answer SDP.
  static String enhanceOpusSdp(String sdp) {
    final opus = RegExp(r'a=rtpmap:(\d+) opus/48000').firstMatch(sdp);
    if (opus == null) return sdp;
    final pt = opus.group(1);
    const params = 'maxaveragebitrate=64000;useinbandfec=1;usedtx=0;stereo=0';
    final fmtp = RegExp('a=fmtp:$pt ([^\\r\\n]*)');
    if (fmtp.hasMatch(sdp)) {
      return sdp.replaceFirstMapped(fmtp, (m) {
        var existing = m.group(1)!;
        for (final key in [
          'maxaveragebitrate',
          'useinbandfec',
          'usedtx',
          'stereo',
        ]) {
          existing = existing.replaceAll(RegExp('$key=[^;]*;?'), '');
        }
        existing = existing.replaceAll(RegExp(r';+$'), '');
        return 'a=fmtp:$pt ${existing.isEmpty ? params : '$existing;$params'}';
      });
    }
    return sdp.replaceFirst(
      opus.group(0)!,
      '${opus.group(0)}\r\na=fmtp:$pt $params',
    );
  }

  final FirebaseFirestore? _firestore;
  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  void Function(VoiceStatus status, String? error)? onStatus;
  void Function(Set<String> speakingUids)? onSpeaking;
  void Function(Map<String, double> speakingLevels)? onSpeakingLevels;

  String? _roomId;
  String? _myUid;
  bool _localSeated = false;
  bool _localMuted = true;
  bool _hostMuted = false;
  bool _localAllowed = false;
  VoiceStatus _status = VoiceStatus.idle;
  MediaStream? _localStream;
  Timer? _statsTimer;
  final Map<String, RTCPeerConnection> _peers = {};
  final Map<String, MediaStream> _remoteStreams = {};
  final Map<String, Set<String>> _remoteTrackIds = {};
  final Map<String, String> _peerSignatures = {};
  final Map<String, String> _peerSessions = {};
  final Map<String, StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>>
  _signalSubs = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _candidateSubs = {};
  final Map<String, List<RTCIceCandidate>> _pendingCandidates = {};
  final Set<String> _appliedAnswers = {};
  final Set<String> _appliedOffers = {};
  final Set<String> _connectedPeers = {};
  final Map<String, Timer> _restartTimers = {};
  final Map<String, DateTime> _peerCreatedAt = {};
  final Map<String, String> _pendingRestartSignatures = {};
  final Map<String, int> _restartAttempts = {};
  final Map<String, Future<void>> _signalChains = {};
  bool _speakerOn = true;
  Future<MediaStream?>? _localStreamFuture;
  bool _pendingRequestPermission = false;
  bool _permissionDenied = false;
  bool _limitReached = false;
  String? _statusError;
  final Set<String> _remoteDescriptionReady = {};
  final Map<String, List<RTCIceCandidate>> _queuedRemoteCandidates = {};
  Future<void> _updateChain = Future.value();
  int _generation = 0;
  List<RoomMember> _lastMembers = [];
  final Map<String, DateTime> _lastAudibleAt = {};
  final Map<String, double> _lastAudibleLevels = {};
  // Local loopback meter: a private peer pair on this device that
  // carries the mic track to itself so stats report the real local
  // audioLevel even when alone in the room (no remote peer exists in
  // a personal room, so peer stats alone never showed self speaking).
  RTCPeerConnection? _meterSender;
  bool _meterStarting = false;
  bool _pollingSpeaking = false;
  DateTime? _lastSpeakingBroadcastAt;
  double _lastSpeakingBroadcastLevel = 0;
  int _meterGeneration = 0;

  VoiceStatus get status => _status;
  String? get roomId => _roomId;
  bool get speakerOn => _speakerOn;
  bool get isPublishing =>
      _localSeated && _localAllowed && !_localMuted && _localStream != null;

  String get diagnostic {
    final seat = _localSeated ? 'seat yes' : 'listener';
    final mic = _localMuted ? 'mic muted' : 'mic open';
    final track = _localStream == null ? 'no mic track' : 'mic track ready';
    return '$seat, $mic, $track, peers ${_connectedPeers.length}/${_peers.length} connected';
  }

  static String pairIdFor(String a, String b) {
    final ids = [a, b]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  static bool isOfferer(String myUid, String otherUid) =>
      myUid.compareTo(otherUid) < 0;

  static Set<String> allowedPublishers(List<RoomMember> members) {
    final seated =
        members
            .where(
              (member) =>
                  member.online && member.seatIndex >= 0 && !member.muted,
            )
            .map((member) => member.uid)
            .toList()
          ..sort();
    return seated.take(maxPublishers).toSet();
  }

  static bool isPublishingMember(RoomMember member, Set<String> allowed) =>
      member.online &&
      member.seatIndex >= 0 &&
      !member.muted &&
      allowed.contains(member.uid);

  static bool wantsPeer({
    required bool localPublishing,
    required bool remotePublishing,
  }) => localPublishing || remotePublishing;

  // Peer identity depends only on whether we hold a mic track to
  // send. Remote seat/mute changes and our own seat/mute changes
  // only toggle track.enabled; recreating peers for them raced
  // offer/answer sessions on both phones and voice never connected.
  static String signatureFor({
    required bool localPublishing,
    required bool remotePublishing,
  }) => localPublishing ? 'track' : 'recv';

  static String statusLabel(VoiceStatus status) {
    switch (status) {
      case VoiceStatus.idle:
        return 'Voice idle';
      case VoiceStatus.connecting:
        return 'Voice connecting';
      case VoiceStatus.connected:
        return 'Voice connected';
      case VoiceStatus.muted:
        return 'Voice connected, muted';
      case VoiceStatus.permissionDenied:
        return 'Microphone permission denied';
      case VoiceStatus.limit:
        return 'Voice limit reached';
      case VoiceStatus.error:
        return 'Voice error';
    }
  }

  void _setStatus(VoiceStatus status, [String? error]) {
    _status = status;
    _statusError = error;
    onStatus?.call(status, error);
  }

  bool _audioConfigured = false;

  /// Voice-communication audio mode (inCommunication + voiceCall
  /// stream + speech usage) so Android's hardware echo canceller
  /// actually engages. The default media mode left the loudspeaker
  /// feeding the mic, which sounded like a doubled/echo voice.
  Future<void> _configureAudio() async {
    if (_audioConfigured) return;
    _audioConfigured = true;
    try {
      await Helper.setAndroidAudioConfiguration(
        AndroidAudioConfiguration.communication,
      );
    } catch (_) {}
  }

  Future<void> setSpeakerphone(bool on) async {
    _speakerOn = on;
    try {
      await _configureAudio();
      await Helper.ensureAudioSession();
      if (on) {
        await Helper.setSpeakerphoneOn(true);
      } else {
        await Helper.setSpeakerphoneOn(false);
      }
    } catch (_) {}
  }

  Future<void> start(String roomId, String myUid) async {
    if (!isReady || roomId.isEmpty || myUid.isEmpty) return;
    if (_roomId == roomId && _myUid == myUid) return;
    final pendingMembers = List<RoomMember>.from(_lastMembers);
    final pendingSeated = _localSeated;
    final pendingMuted = _localMuted;
    final pendingPermission = _pendingRequestPermission;
    await stop();
    _generation++;
    _roomId = roomId;
    _myUid = myUid;
    _permissionDenied = false;
    _limitReached = false;
    _setStatus(VoiceStatus.idle);
    _statsTimer = Timer.periodic(
      const Duration(milliseconds: 150),
      (_) => _pollSpeaking(),
    );
    await setSpeakerphone(_speakerOn);
    // Prewarm: if mic permission is already granted, open the mic now
    // (track disabled) so taking a seat does not wait for audio init.
    unawaited(_prewarmLocalStream());
    // Members/seat updates can arrive before voice start (member stream
    // and personal-room auto-seat run first). Replay them now, otherwise
    // no peer is created until the next member change minutes later.
    if (pendingMembers.isNotEmpty) {
      await updateMembers(
        pendingMembers,
        localSeated: pendingSeated,
        localMuted: pendingMuted,
        requestPermission: pendingPermission,
      );
    }
  }

  Future<void> _prewarmLocalStream() async {
    if (_localStream != null) return;
    try {
      final permission = await Permission.microphone.status;
      if (!permission.isGranted) return;
      await _openLocalStream();
      _setLocalTrackEnabled(_localSeated && !_localMuted && _localAllowed);
    } catch (_) {}
  }

  // Single-flight mic open: prewarm and seat-taking racing two
  // getUserMedia calls left peers holding a track from the stream that
  // mute/unmute no longer controlled, so voice silently never went out.
  Future<MediaStream?> _openLocalStream() {
    if (_localStream != null) return Future.value(_localStream);
    return _localStreamFuture ??= () async {
      try {
        await _configureAudio();
        final stream = await navigator.mediaDevices.getUserMedia({
          'audio': {
            'mandatory': {
              'echoCancellation': 'true',
              'noiseSuppression': 'true',
              'autoGainControl': 'true',
            },
            'optional': [
              {'googEchoCancellation': 'true'},
              {'googEchoCancellation2': 'true'},
              {'googDAEchoCancellation': 'true'},
              {'googNoiseSuppression': 'true'},
              {'googAutoGainControl': 'true'},
              {'googHighpassFilter': 'true'},
            ],
          },
          'video': false,
        });
        _localStream = stream;
        return stream;
      } finally {
        _localStreamFuture = null;
      }
    }();
  }

  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
    bool hostMuted = false,
  }) async {
    _lastMembers = members;
    _localSeated = localSeated;
    // Host mute wins on the WebRTC engine too.
    _hostMuted = hostMuted;
    _localMuted = localMuted || hostMuted;
    localMuted = _localMuted;
    if (_roomId == null || _myUid == null) {
      _pendingRequestPermission = requestPermission;
      return Future.value(true);
    }
    if (requestPermission && localSeated && !localMuted) {
      _restartAttempts.clear();
    }
    final generation = _generation;
    final snapshot = List<RoomMember>.from(members);
    final run = _updateChain.then(
      (_) => generation == _generation
          ? _updateMembersNow(
              snapshot,
              localSeated: localSeated,
              localMuted: localMuted,
              requestPermission: requestPermission,
            )
          : Future.value(false),
    );
    _updateChain = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<bool> _updateMembersNow(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    required bool requestPermission,
  }) async {
    final roomId = _roomId;
    final myUid = _myUid;
    if (!isReady || roomId == null || myUid == null) return false;
    _localSeated = localSeated;
    _localMuted = localMuted;
    final allowed = allowedPublishers(members);
    _localAllowed =
        allowed.contains(myUid) ||
        (localSeated && localMuted) ||
        allowed.length < maxPublishers;
    final wantsPublish = localSeated && !localMuted;
    _limitReached = wantsPublish && !allowed.contains(myUid);
    var streamOk = true;
    if (localSeated) {
      // Open the mic while seated even when muted (track disabled), so
      // peers are built once and unmute is just track.enabled. Building
      // peers only for unmuted users meant every mute/unmute tore down
      // and renegotiated every peer, which raced and killed voice.
      streamOk = await _ensureLocalStream(requestPermission: requestPermission);
      _setLocalTrackEnabled(streamOk && !localMuted && !_limitReached);
    } else {
      _setLocalTrackEnabled(false);
    }
    if (!localSeated || streamOk) _permissionDenied = false;
    final localSeatedWithTrack = streamOk && _localStream != null;
    final desired = <String, RoomMember>{};
    for (final member in members) {
      if (!member.online || member.uid == myUid) continue;
      final remoteSeated = member.seatIndex >= 0;
      if (wantsPeer(
        localPublishing: localSeated,
        remotePublishing: remoteSeated,
      )) {
        desired[member.uid] = member;
      }
    }
    final stale = _peers.keys
        .where((uid) => !desired.containsKey(uid))
        .toList();
    // Parallel: sequential peer setup added seconds per seated user
    // (each create awaits Firestore signaling), so voice took very long
    // to start in a room with several speakers.
    await Future.wait([
      for (final uid in stale) _closePeer(uid, deleteSignal: false),
    ]);
    final toCreate = <MapEntry<String, RoomMember>>[];
    for (final entry in desired.entries) {
      final signature = signatureFor(
        localPublishing: localSeatedWithTrack,
        remotePublishing: entry.value.seatIndex >= 0,
      );
      if (_peers.containsKey(entry.key) &&
          _peerSignatures[entry.key] == signature) {
        // Watchdog: a peer that never connected (signal write denied
        // while presence flipped, answer lost, ICE dead) used to sit
        // silent forever because nothing recreated it. Member updates
        // arrive with every heartbeat, so use them as the retry tick.
        final created = _peerCreatedAt[entry.key];
        final stalePeer =
            !_connectedPeers.contains(entry.key) &&
            created != null &&
            DateTime.now().difference(created) > const Duration(seconds: 25);
        if (!stalePeer) continue;
      }
      toCreate.add(entry);
    }
    await Future.wait([
      for (final entry in toCreate)
        () async {
          if (_peers.containsKey(entry.key)) {
            await _closePeer(entry.key, deleteSignal: false);
          }
          _restartAttempts.remove(entry.key);
          await _createPeer(
            entry.key,
            signatureFor(
              localPublishing: localSeatedWithTrack,
              remotePublishing: entry.value.seatIndex >= 0,
            ),
            localPublishing: localSeatedWithTrack,
          );
        }(),
    ]);
    _refreshStatus();
    _setLocalTrackEnabled(
      localSeated && streamOk && !localMuted && !_limitReached,
    );
    _syncMeter();
    return !localSeated || streamOk;
  }

  Future<bool> _ensureLocalStream({required bool requestPermission}) async {
    if (_localStream != null) return true;
    try {
      var permission = await Permission.microphone.status;
      if (!permission.isGranted && requestPermission) {
        permission = await Permission.microphone.request();
      }
      if (!permission.isGranted) {
        _permissionDenied = true;
        _setStatus(
          VoiceStatus.permissionDenied,
          permission.isPermanentlyDenied || permission.isRestricted
              ? 'Microphone permission is turned off. Allow Microphone in Phone Settings > Apps > Mini Voice Party > Permissions.'
              : 'Microphone permission denied. Allow microphone access to speak.',
        );
        return false;
      }
      await _openLocalStream();
      await setSpeakerphone(_speakerOn);
      _setLocalTrackEnabled(_localSeated && !_localMuted && !_limitReached);
      return true;
    } catch (_) {
      _permissionDenied = true;
      _setStatus(
        VoiceStatus.error,
        'Microphone could not start. Check permission and try again.',
      );
      return false;
    }
  }

  void _setLocalTrackEnabled(bool enabled) {
    final stream = _localStream;
    if (stream == null) return;
    for (final track in stream.getAudioTracks()) {
      track.enabled = enabled;
    }
  }

  void setMuted(bool muted) {
    // Host mute always wins over a local unmute tap.
    _localMuted = muted || _hostMuted;
    _setLocalTrackEnabled(_localSeated && !_localMuted && !_limitReached);
    _refreshStatus();
    _syncMeter();
    if (muted) unawaited(_pollSpeaking());
  }

  DocumentReference<Map<String, dynamic>> _signalRef(String otherUid) {
    return firestore
        .collection('rooms')
        .doc(_roomId)
        .collection('signals')
        .doc(pairIdFor(_myUid!, otherUid));
  }

  Future<void> _createPeer(
    String otherUid,
    String signature, {
    required bool localPublishing,
  }) async {
    final myUid = _myUid!;
    final generation = _generation;
    final offerer = isOfferer(myUid, otherUid);
    _setStatus(VoiceStatus.connecting);
    try {
      final pc = await createPeerConnection({
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
          {'urls': 'stun:stun1.l.google.com:19302'},
          // Free public TURN relay: STUN alone fails on many mobile-data /
          // symmetric-NAT combinations, which made APK voice tests silent
          // across different networks. Replace with own TURN at scale.
          {
            'urls': 'turn:openrelay.metered.ca:80',
            'username': 'openrelayproject',
            'credential': 'openrelayproject',
          },
          {
            'urls': 'turn:openrelay.metered.ca:443',
            'username': 'openrelayproject',
            'credential': 'openrelayproject',
          },
          {
            'urls': 'turn:openrelay.metered.ca:443?transport=tcp',
            'username': 'openrelayproject',
            'credential': 'openrelayproject',
          },
        ],
        'sdpSemantics': 'unified-plan',
        // Fast connect: pre-gather candidates, single bundled transport.
        // Trickle ICE is already used (candidates sent as they arrive,
        // host/srflx first by ICE priority, TURN relay only as fallback).
        'iceCandidatePoolSize': 4,
        'bundlePolicy': 'max-bundle',
        'rtcpMuxPolicy': 'require',
      });
      if (generation != _generation || _myUid != myUid) {
        try {
          await pc.close();
        } catch (_) {}
        try {
          await pc.dispose();
        } catch (_) {}
        return;
      }
      _peers[otherUid] = pc;
      _peerSignatures[otherUid] = signature;
      _peerCreatedAt[otherUid] = DateTime.now();
      _pendingCandidates[otherUid] = [];
      pc.onTrack = (event) {
        // Never play our own mic track back, whatever path it took.
        final localIds =
            _localStream?.getAudioTracks().map((t) => t.id).toSet() ?? {};
        if (localIds.contains(event.track.id)) {
          event.track.enabled = false;
          Helper.setVolume(0, event.track).catchError((Object _) {});
          return;
        }
        if (_peers[otherUid] != pc) {
          // Stale peer from an earlier negotiation: never play it,
          // or the same voice arrives twice with a delay.
          event.track.enabled = false;
          Helper.setVolume(0, event.track).catchError((Object _) {});
          return;
        }
        final seen = _remoteTrackIds.putIfAbsent(otherUid, () => {});
        if (!seen.add(event.track.id ?? '')) {
          event.track.enabled = false;
          Helper.setVolume(0, event.track).catchError((Object _) {});
          return;
        }
        event.track.enabled = true;
        if (event.streams.isNotEmpty) {
          _remoteStreams[otherUid] = event.streams.first;
        }
        setSpeakerphone(_speakerOn);
        Helper.setVolume(1.0, event.track).catchError((Object _) {});
      };
      pc.onIceCandidate = (candidate) {
        _sendCandidate(otherUid, candidate);
      };
      pc.onConnectionState = (state) {
        if (_peers[otherUid] != pc) return;
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          _connectedPeers.add(otherUid);
          _restartTimers.remove(otherUid)?.cancel();
          _restartAttempts.remove(otherUid);
        } else if (state ==
                RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
          _connectedPeers.remove(otherUid);
          if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
            _scheduleRestart(otherUid, const Duration(milliseconds: 300));
          } else if (state ==
              RTCPeerConnectionState.RTCPeerConnectionStateDisconnected) {
            _scheduleRestart(otherUid, const Duration(seconds: 3));
          }
        }
        _refreshStatus();
      };
      pc.onIceConnectionState = (state) {
        if (_peers[otherUid] != pc) return;
        if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
            state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
          _connectedPeers.add(otherUid);
          _restartTimers.remove(otherUid)?.cancel();
          _restartAttempts.remove(otherUid);
        } else if (state ==
                RTCIceConnectionState.RTCIceConnectionStateDisconnected ||
            state == RTCIceConnectionState.RTCIceConnectionStateFailed ||
            state == RTCIceConnectionState.RTCIceConnectionStateClosed) {
          _connectedPeers.remove(otherUid);
          if (state == RTCIceConnectionState.RTCIceConnectionStateFailed) {
            _scheduleRestart(otherUid, const Duration(milliseconds: 300));
          } else if (state ==
              RTCIceConnectionState.RTCIceConnectionStateDisconnected) {
            _scheduleRestart(otherUid, const Duration(seconds: 3));
          }
        }
        _refreshStatus();
      };
      final localStream = _localStream;
      if (localPublishing && localStream != null) {
        for (final track in localStream.getAudioTracks()) {
          await pc.addTrack(track, localStream);
        }
      } else {
        await pc.addTransceiver(
          kind: RTCRtpMediaType.RTCRtpMediaTypeAudio,
          init: RTCRtpTransceiverInit(direction: TransceiverDirection.RecvOnly),
        );
      }
      _listenSignal(otherUid, 0);
      if (offerer) {
        final sessionId = '${DateTime.now().millisecondsSinceEpoch}_$myUid';
        _peerSessions[otherUid] = sessionId;
        _listenCandidates(otherUid, sessionId);
        final rawOffer = await pc.createOffer({
          'offerToReceiveAudio': true,
          'offerToReceiveVideo': false,
        });
        final offer = RTCSessionDescription(
          enhanceOpusSdp(rawOffer.sdp ?? ''),
          rawOffer.type,
        );
        await pc.setLocalDescription(offer);
        if (_peers[otherUid] != pc || generation != _generation) return;
        final ids = [myUid, otherUid]..sort();
        final signalWrite = _writeSignalWithRetry(
          () => _signalRef(otherUid).set({
            'participants': ids,
            'participantA': ids[0],
            'participantB': ids[1],
            'sessionId': sessionId,
            'offerSdp': offer.sdp ?? '',
            'offerFrom': myUid,
            'answerSdp': '',
            'answerFrom': '',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          }),
        );
        // Candidates trickle in parallel with the offer write instead of
        // waiting for it, so the other side can start ICE checks sooner.
        await Future.wait([signalWrite, _flushPendingCandidates(otherUid)]);
      }
    } catch (_) {
      await _closePeer(otherUid, deleteSignal: false);
      _setStatus(VoiceStatus.connecting);
      if (_peerStillDesired(otherUid)) {
        _scheduleRestart(
          otherUid,
          const Duration(seconds: 1),
          signature: signature,
        );
      }
    }
  }

  /// Signaling listener with silent retry. Right after joining,
  /// the member doc can still be flipping online, so the first
  /// listen may be denied for a moment; the old code surfaced a
  /// permanent red "Voice signaling could not load" and never
  /// retried, so voice stayed dead. Retry quietly with backoff
  /// and only report an error if it never recovers.
  /// Signal writes retry with backoff: right after join the member
  /// doc can still be flipping online, so the first offer/answer
  /// write may be permission-denied for a moment. Swallowing that
  /// (old behaviour) left both phones silent with no retry.
  Future<void> _writeSignalWithRetry(Future<void> Function() write) async {
    for (var attempt = 0; ; attempt++) {
      try {
        await write();
        return;
      } catch (_) {
        if (attempt >= 4) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 500 * (attempt + 1)));
      }
    }
  }

  void _listenSignal(String otherUid, int attempt) {
    _signalSubs[otherUid]?.cancel();
    _signalSubs[otherUid] = _signalRef(otherUid).snapshots().listen(
      (snapshot) {
        if (_status == VoiceStatus.error) _refreshStatus();
        _queueSignal(otherUid, snapshot.data());
      },
      onError: (Object error) {
        if (!_peers.containsKey(otherUid) || !_peerStillDesired(otherUid)) {
          return;
        }
        if (attempt >= 8) {
          _setStatus(
            VoiceStatus.error,
            'Voice could not connect. Leave and rejoin the room.',
          );
          return;
        }
        _setStatus(VoiceStatus.connecting);
        Timer(Duration(milliseconds: 700 + attempt * 500), () {
          if (_peers.containsKey(otherUid) && _peerStillDesired(otherUid)) {
            _listenSignal(otherUid, attempt + 1);
          }
        });
      },
    );
  }

  void _queueSignal(String otherUid, Map<String, dynamic>? data) {
    final previous = _signalChains[otherUid] ?? Future.value();
    final next = previous.then((_) => _handleSignalNow(otherUid, data));
    _signalChains[otherUid] = next.then((_) {}, onError: (Object _) {});
  }

  bool _peerStillDesired(String otherUid) {
    final myUid = _myUid;
    if (myUid == null) return false;
    for (final member in _lastMembers) {
      if (member.uid != otherUid) continue;
      return member.online &&
          wantsPeer(
            localPublishing: _localSeated,
            remotePublishing: member.seatIndex >= 0,
          );
    }
    return false;
  }

  Future<void> _handleSignalNow(
    String otherUid,
    Map<String, dynamic>? data,
  ) async {
    if (_myUid == null) return;
    if (data == null) {
      if (isOfferer(_myUid!, otherUid) &&
          _peers.containsKey(otherUid) &&
          _peerStillDesired(otherUid)) {
        _scheduleRestart(otherUid, const Duration(milliseconds: 300));
      }
      return;
    }
    final pc = _peers[otherUid];
    if (pc == null) return;
    final sessionId = data['sessionId'] as String? ?? '';
    if (sessionId.isEmpty) return;
    final offerer = isOfferer(_myUid!, otherUid);
    try {
      if (offerer) {
        if (_peerSessions[otherUid] != sessionId) return;
        final answerSdp = data['answerSdp'] as String? ?? '';
        final answerFrom = data['answerFrom'] as String? ?? '';
        if (answerSdp.isNotEmpty &&
            answerFrom == otherUid &&
            pc.signalingState ==
                RTCSignalingState.RTCSignalingStateHaveLocalOffer &&
            !_appliedAnswers.contains(sessionId)) {
          _appliedAnswers.add(sessionId);
          await pc.setRemoteDescription(
            RTCSessionDescription(answerSdp, 'answer'),
          );
          await _flushQueuedRemoteCandidates(otherUid);
        }
        return;
      }
      final offerSdp = data['offerSdp'] as String? ?? '';
      final offerFrom = data['offerFrom'] as String? ?? '';
      if (offerSdp.isEmpty || offerFrom != otherUid) return;
      final updatedAt = data['updatedAt'];
      if (updatedAt is Timestamp &&
          DateTime.now().difference(updatedAt.toDate()) >
              const Duration(minutes: 10)) {
        return;
      }
      if (_appliedOffers.contains(sessionId)) return;
      if (_peerSessions[otherUid] != null &&
          _peerSessions[otherUid] != sessionId) {
        final signature = _peerSignatures[otherUid] ?? 'false_true';
        await _closePeer(otherUid, deleteSignal: false);
        await _createPeer(
          otherUid,
          signature,
          localPublishing: signature == 'track',
        );
        // Re-read through the queue: handling the same offer directly
        // here raced the new subscription's snapshot and applied the
        // offer twice, breaking the peer.
        try {
          final fresh = await _signalRef(otherUid).get();
          _queueSignal(otherUid, fresh.data());
        } catch (_) {}
        return;
      }
      if (pc.signalingState != RTCSignalingState.RTCSignalingStateStable) {
        return;
      }
      _peerSessions[otherUid] = sessionId;
      _appliedOffers.add(sessionId);
      _listenCandidates(otherUid, sessionId);
      await pc.setRemoteDescription(RTCSessionDescription(offerSdp, 'offer'));
      await _flushQueuedRemoteCandidates(otherUid);
      final rawAnswer = await pc.createAnswer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': false,
      });
      final answer = RTCSessionDescription(
        enhanceOpusSdp(rawAnswer.sdp ?? ''),
        rawAnswer.type,
      );
      await pc.setLocalDescription(answer);
      await Future.wait([
        _writeSignalWithRetry(
          () => _signalRef(otherUid).update({
            'answerSdp': answer.sdp ?? '',
            'answerFrom': _myUid,
            'updatedAt': FieldValue.serverTimestamp(),
          }),
        ),
        _flushPendingCandidates(otherUid),
      ]);
    } catch (_) {
      // Un-mark so a retry can apply this session again; leaving it
      // marked applied made one denied answer write kill voice for
      // the whole room session.
      _appliedOffers.remove(sessionId);
      _appliedAnswers.remove(sessionId);
      _setStatus(VoiceStatus.connecting);
      if (_peerStillDesired(otherUid)) {
        _scheduleRestart(otherUid, const Duration(seconds: 1));
      }
    }
  }

  void _listenCandidates(String otherUid, String sessionId, [int attempt = 0]) {
    _candidateSubs[otherUid]?.cancel();
    _candidateSubs[otherUid] = _signalRef(otherUid)
        .collection('candidates')
        .where('sessionId', isEqualTo: sessionId)
        .snapshots()
        .listen(
          (snapshot) async {
            final pc = _peers[otherUid];
            if (pc == null) return;
            for (final change in snapshot.docChanges) {
              if (change.type != DocumentChangeType.added) continue;
              final data = change.doc.data();
              if (data == null || data['senderUid'] == _myUid) continue;
              final candidateText = data['candidate'] as String? ?? '';
              if (candidateText.isEmpty) continue;
              final mid = data['sdpMid'] as String?;
              final lineIndex = (data['sdpMLineIndex'] as num?)?.toInt();
              final candidate = RTCIceCandidate(
                candidateText,
                mid == null || mid.isEmpty ? null : mid,
                lineIndex == null || lineIndex < 0 ? null : lineIndex,
              );
              if (!_remoteDescriptionReady.contains(otherUid)) {
                _queuedRemoteCandidates
                    .putIfAbsent(otherUid, () => [])
                    .add(candidate);
                continue;
              }
              try {
                await pc.addCandidate(candidate);
              } catch (_) {}
            }
          },
          onError: (Object error) {
            if (attempt >= 8 ||
                !_peers.containsKey(otherUid) ||
                _peerSessions[otherUid] != sessionId) {
              return;
            }
            Timer(Duration(milliseconds: 700 + attempt * 500), () {
              if (_peers.containsKey(otherUid) &&
                  _peerSessions[otherUid] == sessionId) {
                _listenCandidates(otherUid, sessionId, attempt + 1);
              }
            });
          },
        );
  }

  Future<void> _flushQueuedRemoteCandidates(String otherUid) async {
    _remoteDescriptionReady.add(otherUid);
    final queued = List<RTCIceCandidate>.from(
      _queuedRemoteCandidates[otherUid] ?? [],
    );
    _queuedRemoteCandidates[otherUid] = [];
    final pc = _peers[otherUid];
    if (pc == null) return;
    await Future.wait([
      for (final candidate in queued)
        pc.addCandidate(candidate).catchError((Object _) {}),
    ]);
  }

  Future<void> _sendCandidate(
    String otherUid,
    RTCIceCandidate candidate,
  ) async {
    if ((candidate.candidate ?? '').isEmpty) return;
    final sessionId = _peerSessions[otherUid];
    if (sessionId == null) {
      _pendingCandidates.putIfAbsent(otherUid, () => []).add(candidate);
      return;
    }
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await _signalRef(otherUid).collection('candidates').add({
          'senderUid': _myUid,
          'sessionId': sessionId,
          'candidate': candidate.candidate ?? '',
          'sdpMid': candidate.sdpMid ?? '',
          'sdpMLineIndex': candidate.sdpMLineIndex ?? -1,
          'createdAt': FieldValue.serverTimestamp(),
        });
        return;
      } catch (_) {
        if (attempt == 2) return;
        await Future<void>.delayed(Duration(milliseconds: 500 * (attempt + 1)));
        if (_peerSessions[otherUid] != sessionId) return;
      }
    }
  }

  Future<void> _flushPendingCandidates(String otherUid) async {
    final pending = List<RTCIceCandidate>.from(
      _pendingCandidates[otherUid] ?? [],
    );
    _pendingCandidates[otherUid] = [];
    await Future.wait([
      for (final candidate in pending) _sendCandidate(otherUid, candidate),
    ]);
  }

  void _scheduleRestart(String otherUid, Duration delay, {String? signature}) {
    if (signature != null) _pendingRestartSignatures[otherUid] = signature;
    if (_restartTimers.containsKey(otherUid)) return;
    var attempts = (_restartAttempts[otherUid] ?? 0) + 1;
    if (attempts > 12) {
      // Never give up permanently while both users stay seated:
      // reset the counter and keep retrying at a slow pace. A dead
      // cap meant voice stayed silent until someone rejoined.
      attempts = 1;
      delay = const Duration(seconds: 15);
    }
    _restartAttempts[otherUid] = attempts;
    final generation = _generation;
    _restartTimers[otherUid] = Timer(delay * attempts, () {
      _restartTimers.remove(otherUid);
      if (generation != _generation) return;
      final run = _updateChain.then((_) async {
        if (generation != _generation) return;
        final signature =
            _peerSignatures[otherUid] ?? _pendingRestartSignatures[otherUid];
        if (signature == null || !_peerStillDesired(otherUid)) {
          return;
        }
        await _closePeer(otherUid, deleteSignal: false);
        if (generation != _generation || !_peerStillDesired(otherUid)) return;
        await _createPeer(
          otherUid,
          signature,
          localPublishing: signature == 'track',
        );
        _refreshStatus();
      });
      _updateChain = run.then((_) {}, onError: (Object _) {});
    });
  }

  void _refreshStatus() {
    if (_permissionDenied && _localSeated && !_localMuted) {
      _setStatus(
        VoiceStatus.permissionDenied,
        _statusError ??
            'Microphone permission denied. Allow microphone access to speak.',
      );
      return;
    }
    if (_limitReached && _localSeated && !_localMuted) {
      _setStatus(
        VoiceStatus.limit,
        'Only $maxPublishers speakers can speak at a time. You can still listen.',
      );
      return;
    }
    if (_peers.isEmpty) {
      _setStatus(
        _localSeated
            ? (_localMuted ? VoiceStatus.muted : VoiceStatus.idle)
            : VoiceStatus.idle,
      );
    } else if (_connectedPeers.isNotEmpty) {
      _setStatus(
        _localSeated && _localMuted ? VoiceStatus.muted : VoiceStatus.connected,
      );
    } else {
      _setStatus(VoiceStatus.connecting);
    }
  }

  bool get _wantsMeter =>
      _localSeated && !_localMuted && !_limitReached && _localStream != null;

  void _syncMeter() {
    if (_wantsMeter) {
      unawaited(_startMeter());
    } else {
      unawaited(_stopMeter());
    }
  }

  Future<void> _startMeter() async {
    if (_meterSender != null || _meterStarting) return;
    final stream = _localStream;
    if (stream == null) return;
    _meterStarting = true;
    final generation = ++_meterGeneration;
    RTCPeerConnection? sender;
    try {
      const config = {
        'iceServers': <dynamic>[],
        'sdpSemantics': 'unified-plan',
        'bundlePolicy': 'max-bundle',
        'rtcpMuxPolicy': 'require',
      };
      // Sender-only meter: NO receiver peer at all. The old
      // loopback receiver played our own mic back through the
      // speaker (track.enabled/volume did not silence it on
      // Android), so we heard ourselves doubled and delayed.
      // With no receiving peer there is no playback path for our
      // own voice; self level comes from sender stats only.
      sender = await createPeerConnection(config);
      sender.onIceCandidate = (_) {};
      for (final track in stream.getAudioTracks()) {
        await sender.addTrack(track, stream);
      }
      final offer = await sender.createOffer({
        'offerToReceiveAudio': false,
        'offerToReceiveVideo': false,
      });
      await sender.setLocalDescription(offer);
      if (generation != _meterGeneration || !_wantsMeter) {
        await sender.close().catchError((Object _) {});
        await sender.dispose().catchError((Object _) {});
        return;
      }
      _meterSender = sender;
    } catch (_) {
      try {
        await sender?.close();
      } catch (_) {}
      try {
        await sender?.dispose();
      } catch (_) {}
    } finally {
      _meterStarting = false;
      // Seat/mute may have changed while starting; settle to match.
      if (_wantsMeter && _meterSender == null) {
        unawaited(_startMeter());
      } else if (!_wantsMeter && _meterSender != null) {
        unawaited(_stopMeter());
      }
    }
  }

  Future<void> _stopMeter() async {
    _meterGeneration++;
    final sender = _meterSender;
    _meterSender = null;
    try {
      await sender?.close();
    } catch (_) {}
    try {
      await sender?.dispose();
    } catch (_) {}
  }

  static double audioLevelFromReports(
    List<StatsReport> reports,
    Set<String> types,
  ) {
    var best = 0.0;
    for (final report in reports) {
      if (!types.contains(report.type)) continue;
      final kind = report.values['kind'] ?? report.values['mediaType'];
      if (kind != null && kind != 'audio') continue;
      final level = report.values['audioLevel'];
      final numeric = level is num
          ? level.toDouble()
          : double.tryParse('$level') ?? 0;
      if (numeric > best) best = numeric;
    }
    return best.clamp(0.0, 1.0);
  }

  Future<void> _pollSpeaking() async {
    if (_pollingSpeaking) return;
    _pollingSpeaking = true;
    try {
      final speaking = <String>{};
      final levels = <String, double>{};
      // Glow is voice-reactive only: seated/unmuted alone is not speaking.
      // A uid is added below only when WebRTC stats report an actual
      // audible audioLevel, so silence and mute stay still.
      // Self level comes from the local loopback meter first, so it
      // works alone in a personal room with no remote peer at all.
      if (_myUid != null && _localSeated && !_localMuted) {
        _syncMeter();
        var selfLevel = 0.0;
        try {
          final sender = _meterSender;
          if (sender != null) {
            selfLevel = audioLevelFromReports(await sender.getStats(), {
              'media-source',
              'outbound-rtp',
            });
          }
        } catch (_) {}
        if (isAudibleLevel(selfLevel)) {
          speaking.add(_myUid!);
          levels[_myUid!] = selfLevel;
        }
      }
      for (final entry in _peers.entries) {
        try {
          final reports = await entry.value.getStats();
          for (final report in reports) {
            final level = report.values['audioLevel'];
            final numeric = level is num
                ? level.toDouble()
                : double.tryParse('$level') ?? 0;
            if (!isAudibleLevel(numeric)) continue;
            final kind = report.values['kind'] ?? report.values['mediaType'];
            if (kind != null && kind != 'audio') continue;
            if (report.type == 'inbound-rtp') {
              speaking.add(entry.key);
              levels[entry.key] = numeric.clamp(0.0, 1.0);
            } else if ((report.type == 'outbound-rtp' ||
                    report.type == 'media-source') &&
                _myUid != null &&
                _localSeated &&
                !_localMuted) {
              speaking.add(_myUid!);
              levels[_myUid!] = numeric.clamp(0.0, 1.0);
            }
          }
        } catch (_) {}
      }
      final now = DateTime.now();
      for (final entry in levels.entries) {
        _lastAudibleAt[entry.key] = now;
        _lastAudibleLevels[entry.key] = entry.value;
      }
      // Brief hold bridges gaps between stats polls during speech;
      // after that silence removes the glow completely.
      _lastAudibleAt.removeWhere((uid, at) {
        final stale = now.difference(at) > const Duration(milliseconds: 600);
        final member = _lastMembers.where((m) => m.uid == uid).firstOrNull;
        final selfSilent = uid == _myUid && (!_localSeated || _localMuted);
        final remoteSilent =
            uid != _myUid &&
            (member == null ||
                !member.online ||
                member.seatIndex < 0 ||
                member.muted);
        if (stale || selfSilent || remoteSilent) _lastAudibleLevels.remove(uid);
        return stale || selfSilent || remoteSilent;
      });
      speaking.addAll(_lastAudibleAt.keys);
      levels.addAll(_lastAudibleLevels);
      _broadcastSpeaking(_myUid == null ? 0 : (levels[_myUid!] ?? 0));
      onSpeaking?.call(speaking);
      onSpeakingLevels?.call(levels);
    } finally {
      _pollingSpeaking = false;
    }
  }

  /// Broadcast my speaking level on my member doc (throttled to
  /// about once per 1500ms while speaking, one clear write when I
  /// stop) so the mic glow shows on every phone in the room, not
  /// only on phones whose WebRTC stats already report my level.
  void _broadcastSpeaking(double level) {
    final roomId = _roomId;
    final uid = _myUid;
    if (roomId == null || uid == null || !isReady) return;
    final quantized = (level.clamp(0.0, 1.0) * 10).round() / 10;
    final now = DateTime.now();
    if (quantized <= 0 && _lastSpeakingBroadcastLevel <= 0) return;
    if (quantized > 0 &&
        _lastSpeakingBroadcastAt != null &&
        now.difference(_lastSpeakingBroadcastAt!) <
            // 1500ms stays inside the 2s glow hold on other
            // phones and nearly halves these writes (each one is
            // a read for every room listener; Spark quota).
            const Duration(milliseconds: 1500)) {
      return;
    }
    _lastSpeakingBroadcastAt = now;
    _lastSpeakingBroadcastLevel = quantized;
    firestore
        .collection('rooms')
        .doc(roomId)
        .collection('members')
        .doc(uid)
        .update({
          'speakingLevel': quantized,
          'speakingAt': FieldValue.serverTimestamp(),
        })
        .catchError((Object _) {});
  }

  Future<void> _closePeer(String otherUid, {required bool deleteSignal}) async {
    _restartTimers.remove(otherUid)?.cancel();
    await _signalSubs.remove(otherUid)?.cancel();
    await _candidateSubs.remove(otherUid)?.cancel();
    _remoteStreams.remove(otherUid);
    _remoteTrackIds.remove(otherUid);
    final pc = _peers.remove(otherUid);
    _peerSignatures.remove(otherUid);
    _peerCreatedAt.remove(otherUid);
    _peerSessions.remove(otherUid);
    _pendingCandidates.remove(otherUid);
    _queuedRemoteCandidates.remove(otherUid);
    _remoteDescriptionReady.remove(otherUid);
    _connectedPeers.remove(otherUid);
    try {
      await pc?.close();
    } catch (_) {}
    try {
      await pc?.dispose();
    } catch (_) {}
    if (deleteSignal && _roomId != null && _myUid != null && isReady) {
      try {
        final ref = _signalRef(otherUid);
        final candidates = await ref.collection('candidates').get();
        final batch = firestore.batch();
        for (final doc in candidates.docs) {
          batch.delete(doc.reference);
        }
        batch.delete(ref);
        await batch.commit();
      } catch (_) {}
    }
  }

  Future<void> _closeAllPeers({required bool deleteSignals}) async {
    final peers = _peers.keys.toList();
    for (final uid in peers) {
      await _closePeer(uid, deleteSignal: deleteSignals);
    }
  }

  Future<void> _disposeLocalStream() async {
    await _stopMeter();
    _localStreamFuture = null;
    final stream = _localStream;
    _localStream = null;
    if (stream == null) return;
    for (final track in stream.getAudioTracks()) {
      track.enabled = false;
      try {
        await track.stop();
      } catch (_) {}
    }
    try {
      await stream.dispose();
    } catch (_) {}
  }

  Future<void> stop() async {
    _generation++;
    _statsTimer?.cancel();
    _statsTimer = null;
    await _closeAllPeers(deleteSignals: false);
    await _disposeLocalStream();
    _roomId = null;
    _myUid = null;
    _localSeated = false;
    _localMuted = true;
    _hostMuted = false;
    _localAllowed = false;
    _appliedAnswers.clear();
    _appliedOffers.clear();
    for (final timer in _restartTimers.values) {
      timer.cancel();
    }
    _restartTimers.clear();
    _restartAttempts.clear();
    _signalChains.clear();
    _permissionDenied = false;
    _limitReached = false;
    _lastMembers = [];
    _lastAudibleAt.clear();
    _lastAudibleLevels.clear();
    onSpeaking?.call({});
    onSpeakingLevels?.call({});
    _setStatus(VoiceStatus.idle);
  }

  Future<void> dispose() => stop();
}
