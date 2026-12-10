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

  final FirebaseFirestore? _firestore;
  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  void Function(VoiceStatus status, String? error)? onStatus;
  void Function(Set<String> speakingUids)? onSpeaking;

  String? _roomId;
  String? _myUid;
  bool _localSeated = false;
  bool _localMuted = true;
  bool _localAllowed = false;
  VoiceStatus _status = VoiceStatus.idle;
  MediaStream? _localStream;
  Timer? _statsTimer;
  final Map<String, RTCPeerConnection> _peers = {};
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
  final Set<String> _remoteDescriptionReady = {};
  final Map<String, List<RTCIceCandidate>> _queuedRemoteCandidates = {};
  Future<void> _updateChain = Future.value();
  int _generation = 0;
  List<RoomMember> _lastMembers = [];

  VoiceStatus get status => _status;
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
            .where((member) => member.online && member.seatIndex >= 0)
            .map((member) => member.uid)
            .toList()
          ..sort();
    return seated.take(maxPublishers).toSet();
  }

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
    onStatus?.call(status, error);
  }

  Future<void> start(String roomId, String myUid) async {
    if (!isReady || roomId.isEmpty || myUid.isEmpty) return;
    if (_roomId == roomId && _myUid == myUid) return;
    await stop();
    _generation++;
    _roomId = roomId;
    _myUid = myUid;
    _setStatus(VoiceStatus.idle);
    _statsTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _pollSpeaking(),
    );
    try {
      await Helper.setSpeakerphoneOn(true);
    } catch (_) {}
  }

  Future<bool> updateMembers(
    List<RoomMember> members, {
    required bool localSeated,
    required bool localMuted,
  }) async {
    _lastMembers = members;
    _localSeated = localSeated;
    _localMuted = localMuted;
    final generation = _generation;
    final run = _updateChain.then(
      (_) => generation == _generation
          ? _updateMembersNow(_lastMembers)
          : Future.value(false),
    );
    _updateChain = run.then((_) {}, onError: (Object _) {});
    return run;
  }

  Future<bool> _updateMembersNow(List<RoomMember> members) async {
    final roomId = _roomId;
    final myUid = _myUid;
    if (!isReady || roomId == null || myUid == null) return false;
    final allowed = allowedPublishers(members);
    _localAllowed = allowed.contains(myUid);
    if (_localSeated && !_localAllowed) {
      await _disposeLocalStream();
      await _closeAllPeers(deleteSignals: false);
      _setStatus(
        VoiceStatus.limit,
        'Only $maxPublishers seated speakers can publish voice in this mesh room.',
      );
      return false;
    }
    if (_localSeated) {
      final ok = await _ensureLocalStream();
      if (!ok) return false;
      _setLocalTrackEnabled(!_localMuted);
    } else {
      await _disposeLocalStream();
    }
    final desired = <String, RoomMember>{};
    for (final member in members) {
      if (!member.online || member.uid == myUid) continue;
      final remotePublishing =
          member.seatIndex >= 0 && allowed.contains(member.uid);
      if (_localSeated || remotePublishing) {
        desired[member.uid] = member;
      }
    }
    final stale = _peers.keys
        .where((uid) => !desired.containsKey(uid))
        .toList();
    for (final uid in stale) {
      await _closePeer(uid, deleteSignal: false);
    }
    for (final entry in desired.entries) {
      final remotePublishing =
          entry.value.seatIndex >= 0 && allowed.contains(entry.key);
      final signature = '${_localSeated}_$remotePublishing';
      if (_peers.containsKey(entry.key) &&
          _peerSignatures[entry.key] == signature) {
        continue;
      }
      if (_peers.containsKey(entry.key)) {
        await _closePeer(entry.key, deleteSignal: false);
      }
      await _createPeer(entry.key, signature);
    }
    _refreshStatus();
    return true;
  }

  Future<bool> _ensureLocalStream() async {
    if (_localStream != null) return true;
    try {
      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        _setStatus(
          VoiceStatus.permissionDenied,
          'Microphone permission denied. Allow microphone access to speak.',
        );
        return false;
      }
      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': false,
      });
      try {
        await Helper.setSpeakerphoneOnButPreferBluetooth();
      } catch (_) {}
      _setLocalTrackEnabled(!_localMuted);
      return true;
    } catch (_) {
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

  Future<void> _createPeer(String otherUid, String signature) async {
    final myUid = _myUid!;
    final offerer = isOfferer(myUid, otherUid);
    _setStatus(VoiceStatus.connecting);
    try {
      final pc = await createPeerConnection({
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
          {'urls': 'stun:stun1.l.google.com:19302'},
        ],
        'sdpSemantics': 'unified-plan',
      });
      _peers[otherUid] = pc;
      _peerSignatures[otherUid] = signature;
      _pendingCandidates[otherUid] = [];
      pc.onTrack = (event) {
        event.track.enabled = true;
        Helper.setSpeakerphoneOnButPreferBluetooth().catchError((Object _) {});
        Helper.setVolume(1.0, event.track).catchError((Object _) {});
      };
      pc.onIceCandidate = (candidate) {
        _sendCandidate(otherUid, candidate);
      };
      pc.onConnectionState = (state) {
        if (state == RTCPeerConnectionState.RTCPeerConnectionStateConnected) {
          _connectedPeers.add(otherUid);
        } else if (state ==
                RTCPeerConnectionState.RTCPeerConnectionStateDisconnected ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateFailed ||
            state == RTCPeerConnectionState.RTCPeerConnectionStateClosed) {
          _connectedPeers.remove(otherUid);
          if (state == RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
            _restartPeer(otherUid);
          }
        }
        _refreshStatus();
      };
      pc.onIceConnectionState = (state) {
        if (state == RTCIceConnectionState.RTCIceConnectionStateConnected ||
            state == RTCIceConnectionState.RTCIceConnectionStateCompleted) {
          _connectedPeers.add(otherUid);
        } else if (state ==
                RTCIceConnectionState.RTCIceConnectionStateDisconnected ||
            state == RTCIceConnectionState.RTCIceConnectionStateFailed ||
            state == RTCIceConnectionState.RTCIceConnectionStateClosed) {
          _connectedPeers.remove(otherUid);
        }
        _refreshStatus();
      };
      final localStream = _localStream;
      if (_localSeated && localStream != null) {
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
        (snapshot) => _handleSignal(otherUid, snapshot.data()),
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
        final ids = [myUid, otherUid]..sort();
        await _signalRef(otherUid).set({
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
        await _flushPendingCandidates(otherUid);
      }
    } catch (_) {
      await _closePeer(otherUid, deleteSignal: false);
      _setStatus(VoiceStatus.error, 'Voice connection could not start.');
    }
  }

  Future<void> _handleSignal(
    String otherUid,
    Map<String, dynamic>? data,
  ) async {
    if (data == null || _myUid == null) return;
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
      if (_appliedOffers.contains(sessionId)) return;
      if (_peerSessions[otherUid] != null &&
          _peerSessions[otherUid] != sessionId) {
        final signature = _peerSignatures[otherUid] ?? 'false_true';
        await _closePeer(otherUid, deleteSignal: false);
        await _createPeer(otherUid, signature);
        await _handleSignal(otherUid, data);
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
      await _signalRef(otherUid).update({
        'answerSdp': answer.sdp ?? '',
        'answerFrom': _myUid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _flushPendingCandidates(otherUid);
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
            final candidate = RTCIceCandidate(
              data['candidate'] as String? ?? '',
              data['sdpMid'] as String?,
              (data['sdpMLineIndex'] as num?)?.toInt(),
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
    for (final candidate in queued) {
      try {
        await pc.addCandidate(candidate);
      } catch (_) {}
    }
  }

  Future<void> _sendCandidate(
    String otherUid,
    RTCIceCandidate candidate,
  ) async {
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
    for (final candidate in pending) {
      await _sendCandidate(otherUid, candidate);
    }
  }

  Future<void> _restartPeer(String otherUid) async {
    final signature = _peerSignatures[otherUid];
    if (signature == null || !_peers.containsKey(otherUid)) return;
    await _closePeer(otherUid, deleteSignal: false);
    await _createPeer(otherUid, signature);
  }

  void _refreshStatus() {
    if (_status == VoiceStatus.permissionDenied ||
        _status == VoiceStatus.limit) {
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
    if (_peers.isEmpty) {
      onSpeaking?.call({});
      return;
    }
    final speaking = <String>{};
    for (final entry in _peers.entries) {
      try {
        final reports = await entry.value.getStats();
        for (final report in reports) {
          final level = report.values['audioLevel'];
          final numeric = level is num
              ? level.toDouble()
              : double.tryParse('$level') ?? 0;
          if (numeric <= 0.05) continue;
          if (report.type == 'inbound-rtp') {
            speaking.add(entry.key);
          } else if (report.type == 'outbound-rtp' && _myUid != null) {
            speaking.add(_myUid!);
          }
        }
      } catch (_) {}
    }
    onSpeaking?.call(speaking);
  }

  Future<void> _closePeer(String otherUid, {required bool deleteSignal}) async {
    await _signalSubs.remove(otherUid)?.cancel();
    await _candidateSubs.remove(otherUid)?.cancel();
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
    onSpeaking?.call({});
    _setStatus(VoiceStatus.idle);
  }

  Future<void> dispose() => stop();
}
