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
  static const double audibleLevelThreshold = 0.02;

  static bool isAudibleLevel(double level) => level >= audibleLevelThreshold;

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
  bool _localAllowed = false;
  VoiceStatus _status = VoiceStatus.idle;
  MediaStream? _localStream;
  Timer? _statsTimer;
  final Map<String, RTCPeerConnection> _peers = {};
  final Map<String, MediaStream> _remoteStreams = {};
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
  final Map<String, int> _restartAttempts = {};
  final Map<String, Future<void>> _signalChains = {};
  bool _speakerOn = true;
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

  VoiceStatus get status => _status;
  String? get roomId => _roomId;
  bool get speakerOn => _speakerOn;
  bool get isPublishing =>
      _localSeated && _localAllowed && !_localMuted && _localStream != null;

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

  static String signatureFor({
    required bool localPublishing,
    required bool remotePublishing,
  }) => '${localPublishing}_$remotePublishing';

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

  Future<void> setSpeakerphone(bool on) async {
    _speakerOn = on;
    try {
      if (on) {
        await Helper.setSpeakerphoneOnButPreferBluetooth();
      } else {
        await Helper.setSpeakerphoneOn(false);
      }
    } catch (_) {}
  }

  Future<void> start(String roomId, String myUid) async {
    if (!isReady || roomId.isEmpty || myUid.isEmpty) return;
    if (_roomId == roomId && _myUid == myUid) return;
    await stop();
    _generation++;
    _roomId = roomId;
    _myUid = myUid;
    _permissionDenied = false;
    _limitReached = false;
    _setStatus(VoiceStatus.idle);
    _statsTimer = Timer.periodic(
      const Duration(milliseconds: 400),
      (_) => _pollSpeaking(),
    );
    await setSpeakerphone(_speakerOn);
    // Prewarm: if mic permission is already granted, open the mic now
    // (track disabled) so taking a seat does not wait for audio init.
    unawaited(_prewarmLocalStream());
  }

  Future<void> _prewarmLocalStream() async {
    if (_localStream != null) return;
    try {
      final permission = await Permission.microphone.status;
      if (!permission.isGranted) return;
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });
      _setLocalTrackEnabled(_localSeated && !_localMuted);
    } catch (_) {}
  }

  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
    bool requestPermission = false,
  }) async {
    _lastMembers = members;
    _localSeated = localSeated;
    _localMuted = localMuted;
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
    _localAllowed = allowed.contains(myUid);
    final wantsPublish = localSeated && !localMuted;
    _limitReached = wantsPublish && !_localAllowed;
    var streamOk = true;
    if (wantsPublish && !_limitReached) {
      streamOk = await _ensureLocalStream(requestPermission: requestPermission);
      if (streamOk) _setLocalTrackEnabled(true);
    } else if (!localSeated) {
      // Keep the prewarmed stream (disabled) for instant seat-taking;
      // it is disposed on room leave/stop.
      _setLocalTrackEnabled(false);
    } else {
      _setLocalTrackEnabled(false);
    }
    if (!wantsPublish || streamOk) _permissionDenied = false;
    final localPublishing = wantsPublish && _localAllowed && streamOk;
    final desired = <String, RoomMember>{};
    for (final member in members) {
      if (!member.online || member.uid == myUid) continue;
      final remotePublishing = isPublishingMember(member, allowed);
      if (wantsPeer(
        localPublishing: localPublishing,
        remotePublishing: remotePublishing,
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
      for (final uid in stale) _closePeer(uid, deleteSignal: true),
    ]);
    final toCreate = <MapEntry<String, RoomMember>>[];
    for (final entry in desired.entries) {
      final remotePublishing = isPublishingMember(entry.value, allowed);
      final signature = signatureFor(
        localPublishing: localPublishing,
        remotePublishing: remotePublishing,
      );
      if (_peers.containsKey(entry.key) &&
          _peerSignatures[entry.key] == signature) {
        continue;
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
              localPublishing: localPublishing,
              remotePublishing: isPublishingMember(entry.value, allowed),
            ),
            localPublishing: localPublishing,
          );
        }(),
    ]);
    _refreshStatus();
    return !wantsPublish || (_localAllowed && streamOk);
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
          'Microphone permission denied. Allow microphone access to speak.',
        );
        return false;
      }
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': {
          'echoCancellation': true,
          'noiseSuppression': true,
          'autoGainControl': true,
        },
        'video': false,
      });
      await setSpeakerphone(_speakerOn);
      _setLocalTrackEnabled(!_localMuted);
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
    _localMuted = muted;
    _setLocalTrackEnabled(!muted);
    _refreshStatus();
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
      _pendingCandidates[otherUid] = [];
      pc.onTrack = (event) {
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
      _signalSubs[otherUid] = _signalRef(otherUid).snapshots().listen(
        (snapshot) => _queueSignal(otherUid, snapshot.data()),
        onError: (Object error) {
          _setStatus(VoiceStatus.error, 'Voice signaling could not load.');
        },
      );
      if (offerer) {
        final sessionId = '${DateTime.now().millisecondsSinceEpoch}_$myUid';
        _peerSessions[otherUid] = sessionId;
        _listenCandidates(otherUid, sessionId);
        final offer = await pc.createOffer({
          'offerToReceiveAudio': true,
          'offerToReceiveVideo': false,
        });
        await pc.setLocalDescription(offer);
        if (_peers[otherUid] != pc || generation != _generation) return;
        final ids = [myUid, otherUid]..sort();
        final signalWrite = _signalRef(otherUid).set({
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
        });
        // Candidates trickle in parallel with the offer write instead of
        // waiting for it, so the other side can start ICE checks sooner.
        await Future.wait([signalWrite, _flushPendingCandidates(otherUid)]);
      }
    } catch (_) {
      await _closePeer(otherUid, deleteSignal: false);
      _setStatus(VoiceStatus.error, 'Voice connection could not start.');
    }
  }

  void _queueSignal(String otherUid, Map<String, dynamic>? data) {
    final previous = _signalChains[otherUid] ?? Future.value();
    final next = previous.then((_) => _handleSignalNow(otherUid, data));
    _signalChains[otherUid] = next.then((_) {}, onError: (Object _) {});
  }

  bool _peerStillDesired(String otherUid) {
    final myUid = _myUid;
    if (myUid == null) return false;
    final allowed = allowedPublishers(_lastMembers);
    final localPublishing =
        _localSeated && !_localMuted && allowed.contains(myUid);
    for (final member in _lastMembers) {
      if (member.uid != otherUid) continue;
      return member.online &&
          wantsPeer(
            localPublishing: localPublishing,
            remotePublishing: isPublishingMember(member, allowed),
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
          localPublishing: signature.startsWith('true'),
        );
        await _handleSignalNow(otherUid, data);
        return;
      }
      _peerSessions[otherUid] = sessionId;
      _appliedOffers.add(sessionId);
      _listenCandidates(otherUid, sessionId);
      await pc.setRemoteDescription(RTCSessionDescription(offerSdp, 'offer'));
      await _flushQueuedRemoteCandidates(otherUid);
      final answer = await pc.createAnswer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': false,
      });
      await pc.setLocalDescription(answer);
      await Future.wait([
        _signalRef(otherUid).update({
          'answerSdp': answer.sdp ?? '',
          'answerFrom': _myUid,
          'updatedAt': FieldValue.serverTimestamp(),
        }),
        _flushPendingCandidates(otherUid),
      ]);
    } catch (_) {
      _setStatus(VoiceStatus.error, 'Voice signaling failed.');
    }
  }

  void _listenCandidates(String otherUid, String sessionId) {
    _candidateSubs[otherUid]?.cancel();
    _candidateSubs[otherUid] = _signalRef(otherUid)
        .collection('candidates')
        .where('sessionId', isEqualTo: sessionId)
        .snapshots()
        .listen((snapshot) async {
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
        }, onError: (Object error) {});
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
    try {
      await _signalRef(otherUid).collection('candidates').add({
        'senderUid': _myUid,
        'sessionId': sessionId,
        'candidate': candidate.candidate ?? '',
        'sdpMid': candidate.sdpMid ?? '',
        'sdpMLineIndex': candidate.sdpMLineIndex ?? -1,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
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

  void _scheduleRestart(String otherUid, Duration delay) {
    if (_restartTimers.containsKey(otherUid)) return;
    final attempts = (_restartAttempts[otherUid] ?? 0) + 1;
    if (attempts > 6) {
      _setStatus(
        VoiceStatus.error,
        'Voice reconnect failed. Check internet, then leave and rejoin.',
      );
      return;
    }
    _restartAttempts[otherUid] = attempts;
    final generation = _generation;
    _restartTimers[otherUid] = Timer(delay * attempts, () {
      _restartTimers.remove(otherUid);
      if (generation != _generation) return;
      final run = _updateChain.then((_) async {
        if (generation != _generation) return;
        final signature = _peerSignatures[otherUid];
        if (signature == null ||
            !_peers.containsKey(otherUid) ||
            !_peerStillDesired(otherUid)) {
          return;
        }
        final offerer = _myUid != null && isOfferer(_myUid!, otherUid);
        await _closePeer(otherUid, deleteSignal: !offerer);
        if (generation != _generation || !_peerStillDesired(otherUid)) return;
        await _createPeer(
          otherUid,
          signature,
          localPublishing: signature.startsWith('true'),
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
        'Only $maxPublishers speakers can publish voice at once. You can still listen.',
      );
      return;
    }
    if (_peers.isEmpty) {
      _setStatus(
        _localSeated
            ? (_localMuted ? VoiceStatus.muted : VoiceStatus.connected)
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

  Future<void> _pollSpeaking() async {
    final speaking = <String>{};
    final levels = <String, double>{};
    // Glow is voice-reactive only: seated/unmuted alone is not speaking.
    // A uid is added below only when WebRTC stats report an actual
    // audible audioLevel, so silence and mute stay still.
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
    // Brief 300ms hold bridges gaps between stats polls during speech;
    // after that silence removes the glow completely.
    _lastAudibleAt.removeWhere((uid, at) {
      final stale = now.difference(at) > const Duration(milliseconds: 300);
      final selfSilent = uid == _myUid && (!_localSeated || _localMuted);
      if (stale || selfSilent) _lastAudibleLevels.remove(uid);
      return stale || selfSilent;
    });
    speaking.addAll(_lastAudibleAt.keys);
    levels.addAll(_lastAudibleLevels);
    onSpeaking?.call(speaking);
    onSpeakingLevels?.call(levels);
  }

  Future<void> _closePeer(String otherUid, {required bool deleteSignal}) async {
    _restartTimers.remove(otherUid)?.cancel();
    await _signalSubs.remove(otherUid)?.cancel();
    await _candidateSubs.remove(otherUid)?.cancel();
    _remoteStreams.remove(otherUid);
    final pc = _peers.remove(otherUid);
    _peerSignatures.remove(otherUid);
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
    await _closeAllPeers(deleteSignals: true);
    await _disposeLocalStream();
    _roomId = null;
    _myUid = null;
    _localSeated = false;
    _localMuted = true;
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
