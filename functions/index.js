'use strict';

const {onRequest} = require('firebase-functions/v2/https');
const {defineSecret, defineString} = require('firebase-functions/params');
const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore, Timestamp} = require('firebase-admin/firestore');
const crypto = require('node:crypto');
const {roomNameFor, identityFor} = require('./livekit_identity');

initializeApp();

// LiveKit URL + API key are identifiers (functions/.env or deploy
// parameters). The API secret is Secret Manager only, bound to this
// one function, never in the Flutter app or Firestore.
const livekitUrl = defineString('LIVEKIT_URL');
const livekitApiKey = defineString('LIVEKIT_API_KEY');
const livekitApiSecret = defineSecret('LIVEKIT_API_SECRET');

const TOKEN_TTL_SECONDS = 3600;
const MEMBER_STALE_MS = 240000; // matches app heartbeat 90s / staleAfter 240s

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
 * POST /livekitToken
 * Authorization: Bearer <Firebase ID token>
 * Body: {roomId, roomName, identity, role: "publisher"|"subscriber"}
 *
 * Issues a one-hour LiveKit token only when:
 * - the Firebase ID token is valid,
 * - the account is not suspended,
 * - the user is a live member of that exact Firestore room,
 * - roomName/identity match the server-derived values, and
 * - publisher privilege is requested only from a mic seat.
 */
exports.livekitToken = onRequest(
  {
    region: 'asia-south1',
    secrets: [livekitApiSecret],
    cors: false,
    maxInstances: 10,
  },
  async (req, res) => {
    res.set('Cache-Control', 'no-store');
    if (req.method !== 'POST') {
      return sendError(res, 405, 'Method not allowed');
    }
    const url = (livekitUrl.value() || '').trim().replace(/\/$/, '');
    const apiKey = (livekitApiKey.value() || '').trim();
    const apiSecret = (livekitApiSecret.value() || '').trim();
    if (!/^wss:\/\/[A-Za-z0-9.-]+(?::\d+)?$/.test(url) ||
        apiKey.length < 8 || apiSecret.length < 16) {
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
    const roomName = roomNameFor(roomId);
    const identity = identityFor(firebaseUid);
    if (body.roomName !== roomName || body.identity !== identity) {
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
      const roomData = roomSnap.data() || {};
      const seatCount = roomData.roomMode === 'birthday'
        ? (roomData.bossSeat === true ? 16 : 15)
        : ([5, 9, 15, 20].includes(Number(roomData.micSeatCount))
          ? Number(roomData.micSeatCount) : 15);
      if (!Number.isInteger(seatIndex) || seatIndex < 0 ||
          seatIndex >= seatCount) {
        return sendError(res, 403, 'Take a mic seat before publishing voice');
      }
      if (member.mutedByHost === true) {
        return sendError(res, 403, 'The host muted your mic');
      }
    }

    const token = buildLiveKitToken(
      {livekitApiKey: apiKey, livekitApiSecret: apiSecret},
      roomName,
      identity,
      role,
      nowMs,
    );
    if (!token) return sendError(res, 500, 'Voice token could not be created');
    return res.status(200).json({
      token,
      url,
      identity,
      roomName,
      role,
      expiresAt: Math.floor(nowMs / 1000) + TOKEN_TTL_SECONDS,
    });
  },
);

/**
 * LiveKit access token: HS256 JWT signed with the API secret.
 * Publisher tokens may publish the microphone source only
 * (voice-only app); subscriber tokens cannot publish anything.
 * Keep in sync with token-server/server.js.
 */
function buildLiveKitToken(config, roomName, identity, role, nowMs) {
  const nowSeconds = Math.floor(nowMs / 1000);
  const publisher = role === 'publisher';
  const encode = (value) =>
    Buffer.from(JSON.stringify(value)).toString('base64url');
  const unsigned =
    `${encode({alg: 'HS256', typ: 'JWT'})}.` +
    encode({
      iss: config.livekitApiKey,
      sub: identity,
      nbf: nowSeconds - 10,
      exp: nowSeconds + TOKEN_TTL_SECONDS,
      jti: crypto.randomUUID(),
      video: {
        roomJoin: true,
        room: roomName,
        canPublish: publisher,
        canPublishData: false,
        canSubscribe: true,
        ...(publisher ? {canPublishSources: ['microphone']} : {}),
      },
    });
  const signature = crypto
    .createHmac('sha256', config.livekitApiSecret)
    .update(unsigned)
    .digest('base64url');
  return `${unsigned}.${signature}`;
}
