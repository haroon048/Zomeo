'use strict';

const {onRequest} = require('firebase-functions/v2/https');
const {defineSecret, defineString} = require('firebase-functions/params');
const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore, Timestamp} = require('firebase-admin/firestore');
const {RtcTokenBuilder, RtcRole} = require('agora-token');
const {channelFor, agoraUidFor} = require('./agora_identity');

initializeApp();

// App ID is an identifier (functions/.env or deploy parameter).
// App Certificate is the secret: Secret Manager only, bound to this
// one function, never in the Flutter app or Firestore.
const agoraAppId = defineString('AGORA_APP_ID');
const agoraAppCertificate = defineSecret('AGORA_APP_CERTIFICATE');

const TOKEN_TTL_SECONDS = 3600;
const MEMBER_STALE_MS = 120000;

function sendError(res, status, message) {
  res.status(status).json({error: message});
}

function isSuspended(data, nowMs) {
  if (!data || data.status !== 'suspended') return false;
  const until = data.suspendedUntil;
  if (!until) return true;
  const untilMs = until instanceof Timestamp ? until.toMillis() : Date.parse(until);
  return Number.isNaN(untilMs) || untilMs > nowMs;
}

function memberIsLive(data, nowMs) {
  if (!data || data.online !== true) return false;
  const seen = data.lastSeenAt || data.updatedAt;
  const seenMs = seen instanceof Timestamp ? seen.toMillis() : Date.parse(seen);
  // A just-joined member may not have a heartbeat timestamp yet;
  // online=true from joinRoom is enough in that first moment.
  return Number.isNaN(seenMs) || nowMs - seenMs <= MEMBER_STALE_MS;
}

/**
 * POST /agoraToken
 * Authorization: Bearer <Firebase ID token>
 * Body: {roomId, channelName, uid, role: "publisher"|"subscriber"}
 *
 * Issues a one-hour Agora token only when:
 * - the Firebase ID token is valid,
 * - the account is not suspended,
 * - the user is a live member of that exact Firestore room,
 * - channelName/uid match the server-derived values, and
 * - publisher privilege is requested only from a mic seat.
 */
exports.agoraToken = onRequest(
  {
    region: 'asia-south1',
    secrets: [agoraAppCertificate],
    cors: false,
    maxInstances: 10,
  },
  async (req, res) => {
    res.set('Cache-Control', 'no-store');
    if (req.method !== 'POST') {
      return sendError(res, 405, 'Method not allowed');
    }
    const appId = (agoraAppId.value() || '').trim();
    const appCertificate = (agoraAppCertificate.value() || '').trim();
    if (!/^[0-9a-fA-F]{32}$/.test(appId) ||
        !/^[0-9a-fA-F]{32}$/.test(appCertificate)) {
      return sendError(res, 500, 'Voice token server is not configured');
    }

    const authHeader = req.get('Authorization') || '';
    const idToken = authHeader.startsWith('Bearer ')
      ? authHeader.substring('Bearer '.length).trim()
      : '';
    if (!idToken) return sendError(res, 401, 'Sign in again to join voice');

    let decoded;
    try {
      decoded = await getAuth().verifyIdToken(idToken, true);
    } catch (_) {
      return sendError(res, 401, 'Sign in again to join voice');
    }
    const firebaseUid = decoded.uid;

    const body = req.body && typeof req.body === 'object' ? req.body : {};
    const roomId = typeof body.roomId === 'string' ? body.roomId.trim() : '';
    const role = body.role === 'publisher' ? 'publisher' : 'subscriber';
    if (!roomId || roomId.length > 200 || roomId.includes('/')) {
      return sendError(res, 400, 'Invalid room');
    }
    const channelName = channelFor(roomId);
    const uid = agoraUidFor(firebaseUid);
    if (body.channelName !== channelName || body.uid !== uid) {
      return sendError(res, 403, 'Voice identity did not match this account');
    }

    const db = getFirestore();
    const [roomSnap, memberSnap, moderationSnap] = await Promise.all([
      db.collection('rooms').doc(roomId).get(),
      db.collection('rooms').doc(roomId).collection('members')
        .doc(firebaseUid).get(),
      db.collection('moderation').doc(firebaseUid).get(),
    ]);
    const nowMs = Date.now();
    if (!roomSnap.exists) return sendError(res, 404, 'Room not found');
    if (isSuspended(moderationSnap.data(), nowMs)) {
      return sendError(res, 403, 'This account cannot join voice');
    }
    const member = memberSnap.data();
    if (!memberSnap.exists || !memberIsLive(member, nowMs)) {
      return sendError(res, 403, 'Join the room before joining voice');
    }
    if (role === 'publisher') {
      const seatIndex = Number(member.seatIndex);
      if (!Number.isInteger(seatIndex) || seatIndex < 0 || seatIndex > 19) {
        return sendError(res, 403, 'Take a mic seat before publishing voice');
      }
    }

    const token = RtcTokenBuilder.buildTokenWithUid(
      appId,
      appCertificate,
      channelName,
      uid,
      role === 'publisher' ? RtcRole.PUBLISHER : RtcRole.SUBSCRIBER,
      TOKEN_TTL_SECONDS,
      TOKEN_TTL_SECONDS,
    );
    if (!token) return sendError(res, 500, 'Voice token could not be created');
    return res.status(200).json({
      token,
      uid,
      channelName,
      role,
      expiresAt: Math.floor(nowMs / 1000) + TOKEN_TTL_SECONDS,
    });
  },
);
