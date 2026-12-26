'use strict';

/**
 * Mini Voice Party - LiveKit Cloud token server (Render free web service).
 *
 * Security model
 * --------------
 * - The LiveKit API secret exists ONLY in this service's
 *   environment (Render dashboard secret). It is never in the app,
 *   Firestore, Git, or logs.
 * - No Firebase service-account key is needed. The app sends its
 *   Firebase ID token; this server verifies the JWT signature and
 *   claims against Google's public securetoken JWKS, then reads the
 *   room / member / moderation documents from Firestore REST using
 *   that same user token, so Firestore security rules still decide
 *   what may be read. The latest firestore.rules must be published:
 *   signed-in users can read rooms and room members, and a user can
 *   read their own moderation document.
 * - A token is issued only for the server-derived LiveKit room +
 *   identity (the Firebase UID), only to a live member of that
 *   exact room, and the canPublish grant (microphone source only)
 *   only while that member holds a mic seat. Audience tokens are
 *   subscribe-only.
 *
 * Contract (same as functions/index.js, so the app does not care
 * which backend serves it):
 *   POST /livekitToken
 *   Authorization: Bearer <Firebase ID token>
 *   Body: {roomId, roomName, identity, role: "publisher"|"subscriber"}
 *   200:  {token, url, identity, roomName, role, expiresAt}
 *   GET  /healthz -> {ok, configured} (Render health check / wake-up)
 */

const http = require('node:http');
const crypto = require('node:crypto');
const {roomNameFor, identityFor} = require('./livekit_identity');

const TOKEN_TTL_SECONDS = 3600;
const MEMBER_STALE_MS = 240000; // matches app heartbeat 90s / staleAfter 240s
const MAX_BODY_BYTES = 16 * 1024;
const JWKS_URL =
  'https://www.googleapis.com/service_accounts/v1/jwk/' +
  'securetoken@system.gserviceaccount.com';

function configFromEnv(env = process.env) {
  return {
    livekitUrl: (env.LIVEKIT_URL || '').trim().replace(/\/$/, ''),
    livekitApiKey: (env.LIVEKIT_API_KEY || '').trim(),
    livekitApiSecret: (env.LIVEKIT_API_SECRET || '').trim(),
    firebaseProjectId: (env.FIREBASE_PROJECT_ID || 'zomeo-523c2').trim(),
    port: Number(env.PORT) || 10000,
  };
}

function isConfigured(config) {
  return (
    /^wss:\/\/[A-Za-z0-9.-]+(?::\d+)?$/.test(config.livekitUrl) &&
    config.livekitApiKey.length >= 8 &&
    config.livekitApiSecret.length >= 16 &&
    /^[a-z0-9-]+$/.test(config.firebaseProjectId)
  );
}

// ------------------------------------------------------------------
// Firebase ID token verification (public JWKS, no service account)
// ------------------------------------------------------------------

let jwksCache = {keys: null, fetchedAt: 0};

async function fetchJwksDefault() {
  const response = await fetch(JWKS_URL, {
    signal: AbortSignal.timeout(10000),
  });
  if (!response.ok) throw new Error('JWKS fetch failed');
  const body = await response.json();
  return Array.isArray(body.keys) ? body.keys : [];
}

async function signingKeyFor(kid, fetchJwks) {
  const now = Date.now();
  const fresh = jwksCache.keys && now - jwksCache.fetchedAt < 3600000;
  if (!fresh || !jwksCache.keys.some((key) => key.kid === kid)) {
    jwksCache = {keys: await fetchJwks(), fetchedAt: now};
  }
  return jwksCache.keys.find((key) => key.kid === kid) || null;
}

function decodeJsonSegment(segment) {
  return JSON.parse(Buffer.from(segment, 'base64url').toString('utf8'));
}

/**
 * Verifies a Firebase ID token the way Firebase Admin does, minus
 * revocation checking (that needs a service account; ID tokens live
 * at most one hour and the room/seat/suspension checks below run on
 * every token request, so a banned user stops getting new tokens
 * immediately even though an already-issued LiveKit token can live
 * out its hour).
 */
async function verifyFirebaseIdToken(
  idToken,
  {projectId, fetchJwks = fetchJwksDefault, nowMs = Date.now()} = {},
) {
  if (typeof idToken !== 'string' || idToken.length > 8192) {
    throw new Error('invalid token');
  }
  const parts = idToken.split('.');
  if (parts.length !== 3) throw new Error('invalid token');
  const header = decodeJsonSegment(parts[0]);
  const claims = decodeJsonSegment(parts[1]);
  if (header.alg !== 'RS256' || typeof header.kid !== 'string') {
    throw new Error('invalid token');
  }
  const jwk = await signingKeyFor(header.kid, fetchJwks);
  if (!jwk) throw new Error('invalid token');
  const publicKey = crypto.createPublicKey({key: jwk, format: 'jwk'});
  const signatureOk = crypto.verify(
    'RSA-SHA256',
    Buffer.from(`${parts[0]}.${parts[1]}`),
    publicKey,
    Buffer.from(parts[2], 'base64url'),
  );
  if (!signatureOk) throw new Error('invalid token');

  const nowSeconds = Math.floor(nowMs / 1000);
  const clockSkewSeconds = 300;
  if (
    claims.iss !== `https://securetoken.google.com/${projectId}` ||
    claims.aud !== projectId ||
    typeof claims.sub !== 'string' ||
    claims.sub.length === 0 ||
    claims.sub.length > 128 ||
    typeof claims.exp !== 'number' ||
    claims.exp <= nowSeconds ||
    typeof claims.iat !== 'number' ||
    claims.iat > nowSeconds + clockSkewSeconds ||
    typeof claims.auth_time !== 'number' ||
    claims.auth_time > nowSeconds + clockSkewSeconds
  ) {
    throw new Error('invalid token');
  }
  return {uid: claims.sub, claims};
}

// ------------------------------------------------------------------
// Firestore REST reads with the caller's own ID token
// ------------------------------------------------------------------

function firestoreValue(value) {
  if (!value || typeof value !== 'object') return undefined;
  if ('booleanValue' in value) return value.booleanValue;
  if ('integerValue' in value) return Number(value.integerValue);
  if ('doubleValue' in value) return Number(value.doubleValue);
  if ('stringValue' in value) return value.stringValue;
  if ('timestampValue' in value) return value.timestampValue;
  if ('nullValue' in value) return null;
  return undefined;
}

function parseFirestoreFields(document) {
  const fields = {};
  const raw = (document && document.fields) || {};
  for (const [name, value] of Object.entries(raw)) {
    fields[name] = firestoreValue(value);
  }
  return fields;
}

/**
 * Returns {status, fields}. 404 means the document does not exist;
 * fields is {} then. Any other non-200 is surfaced by status so the
 * caller can fail closed.
 */
async function fetchFirestoreDocDefault(
  {projectId, path, idToken},
) {
  const encodedPath = path
    .split('/')
    .map((segment) => encodeURIComponent(segment))
    .join('/');
  const url =
    `https://firestore.googleapis.com/v1/projects/${projectId}` +
    `/databases/(default)/documents/${encodedPath}`;
  const response = await fetch(url, {
    headers: {Authorization: `Bearer ${idToken}`},
    signal: AbortSignal.timeout(10000),
  });
  if (response.status === 404) return {status: 404, fields: {}};
  if (!response.ok) return {status: response.status, fields: {}};
  return {status: 200, fields: parseFirestoreFields(await response.json())};
}

function isSuspended(fields, nowMs) {
  if (!fields || fields.status !== 'suspended') return false;
  if (!fields.suspendedUntil) return true;
  const untilMs = Date.parse(fields.suspendedUntil);
  return Number.isNaN(untilMs) || untilMs > nowMs;
}

function memberIsLive(fields, nowMs) {
  if (!fields || fields.online !== true) return false;
  const seenMs = Date.parse(fields.lastSeenAt || fields.updatedAt || '');
  // A just-joined member may not have a heartbeat timestamp yet;
  // online=true from joinRoom is enough in that first moment.
  return Number.isNaN(seenMs) || nowMs - seenMs <= MEMBER_STALE_MS;
}

// ------------------------------------------------------------------
// HTTP service
// ------------------------------------------------------------------

function sendJson(res, status, body) {
  const payload = JSON.stringify(body);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(payload),
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff',
    'Referrer-Policy': 'no-referrer',
  });
  res.end(payload);
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on('data', (chunk) => {
      size += chunk.length;
      if (size > MAX_BODY_BYTES) {
        reject(Object.assign(new Error('body too large'), {status: 413}));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on('end', () => {
      try {
        resolve(JSON.parse(Buffer.concat(chunks).toString('utf8') || '{}'));
      } catch (_) {
        reject(Object.assign(new Error('invalid json'), {status: 400}));
      }
    });
    req.on('error', reject);
  });
}


/**
 * LiveKit access token: HS256 JWT signed with the API secret.
 * iss = API key, sub = participant identity, video grant carries
 * the room and permissions. Publisher tokens may publish the
 * microphone source only (voice-only app: no camera/screen);
 * subscriber tokens cannot publish anything, including data.
 */
function buildLiveKitToken(config, roomName, identity, role, nowMs = Date.now()) {
  const nowSeconds = Math.floor(nowMs / 1000);
  const header = {alg: 'HS256', typ: 'JWT'};
  const publisher = role === 'publisher';
  const claims = {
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
  };
  const encode = (value) =>
    Buffer.from(JSON.stringify(value)).toString('base64url');
  const unsigned = `${encode(header)}.${encode(claims)}`;
  const signature = crypto
    .createHmac('sha256', config.livekitApiSecret)
    .update(unsigned)
    .digest('base64url');
  return `${unsigned}.${signature}`;
}

function createTokenServer(options = {}) {
  const config = options.config || configFromEnv();
  const verifyIdToken =
    options.verifyIdToken ||
    ((idToken) =>
      verifyFirebaseIdToken(idToken, {projectId: config.firebaseProjectId}));
  const fetchFirestoreDoc =
    options.fetchFirestoreDoc || fetchFirestoreDocDefault;
  const buildToken =
    options.buildToken ||
    ((roomName, identity, role) =>
      buildLiveKitToken(config, roomName, identity, role));
  const rateLimitPerMinute = options.rateLimitPerMinute || 60;
  const hits = new Map();

  function rateLimited(key, nowMs) {
    const windowStart = nowMs - 60000;
    const recent = (hits.get(key) || []).filter((at) => at > windowStart);
    recent.push(nowMs);
    hits.set(key, recent);
    if (hits.size > 10000) hits.clear();
    return recent.length > rateLimitPerMinute;
  }

  async function handleToken(req, res) {
    if (!isConfigured(config)) {
      return sendJson(res, 500, {
        error: 'Voice token server is not configured',
      });
    }
    const authHeader = req.headers.authorization || '';
    const idToken = authHeader.startsWith('Bearer ')
      ? authHeader.substring('Bearer '.length).trim()
      : '';
    if (!idToken) {
      return sendJson(res, 401, {error: 'Sign in again to join voice'});
    }

    let firebaseUid;
    try {
      ({uid: firebaseUid} = await verifyIdToken(idToken));
    } catch (_) {
      return sendJson(res, 401, {error: 'Sign in again to join voice'});
    }

    const nowMs = Date.now();
    const forwarded = String(req.headers['x-forwarded-for'] || '')
      .split(',')[0]
      .trim();
    const clientIp = forwarded || req.socket.remoteAddress || 'unknown';
    if (
      rateLimited(`ip:${clientIp}`, nowMs) ||
      rateLimited(`uid:${firebaseUid}`, nowMs)
    ) {
      return sendJson(res, 429, {error: 'Too many voice requests'});
    }

    let body;
    try {
      body = await readJsonBody(req);
    } catch (error) {
      return sendJson(res, error.status || 400, {error: 'Invalid request'});
    }
    if (!body || typeof body !== 'object' || Array.isArray(body)) {
      return sendJson(res, 400, {error: 'Invalid request'});
    }
    const roomId = typeof body.roomId === 'string' ? body.roomId.trim() : '';
    const role = body.role === 'publisher' ? 'publisher' : 'subscriber';
    if (!roomId || roomId.length > 200 || roomId.includes('/')) {
      return sendJson(res, 400, {error: 'Invalid room'});
    }
    const roomName = roomNameFor(roomId);
    const identity = identityFor(firebaseUid);
    if (body.roomName !== roomName || body.identity !== identity) {
      return sendJson(res, 403, {
        error: 'Voice identity did not match this account',
      });
    }

    const docArgs = {projectId: config.firebaseProjectId, idToken};
    let room;
    let member;
    let moderation;
    try {
      [room, member, moderation] = await Promise.all([
        fetchFirestoreDoc({...docArgs, path: `rooms/${roomId}`}),
        fetchFirestoreDoc({
          ...docArgs,
          path: `rooms/${roomId}/members/${firebaseUid}`,
        }),
        fetchFirestoreDoc({...docArgs, path: `moderation/${firebaseUid}`}),
      ]);
    } catch (_) {
      return sendJson(res, 502, {error: 'Voice check failed, try again'});
    }
    // Fail closed: a Firestore error (including unpublished rules
    // denying the read) must never become a token.
    if (room.status !== 200 && room.status !== 404) {
      return sendJson(res, 502, {error: 'Voice check failed, try again'});
    }
    if (member.status !== 200 && member.status !== 404) {
      return sendJson(res, 502, {error: 'Voice check failed, try again'});
    }
    if (moderation.status !== 200 && moderation.status !== 404) {
      return sendJson(res, 502, {error: 'Voice check failed, try again'});
    }
    if (room.status === 404) {
      return sendJson(res, 404, {error: 'Room not found'});
    }
    if (isSuspended(moderation.fields, nowMs)) {
      return sendJson(res, 403, {error: 'This account cannot join voice'});
    }
    if (member.status === 404 || !memberIsLive(member.fields, nowMs)) {
      return sendJson(res, 403, {
        error: 'Join the room before joining voice',
      });
    }
    if (role === 'publisher') {
      const seatIndex = Number(member.fields.seatIndex);
      const roomFields = room.fields || {};
      const seatCount =
        roomFields.roomMode === 'birthday'
          ? roomFields.bossSeat === true
            ? 16
            : 15
          : [5, 9, 15, 20].includes(Number(roomFields.micSeatCount))
            ? Number(roomFields.micSeatCount)
            : 15;
      if (
        !Number.isInteger(seatIndex) ||
        seatIndex < 0 ||
        seatIndex >= seatCount
      ) {
        return sendJson(res, 403, {
          error: 'Take a mic seat before publishing voice',
        });
      }
      if (member.fields.mutedByHost === true) {
        return sendJson(res, 403, {
          error: 'The host muted your mic',
        });
      }
    }

    const token = buildToken(roomName, identity, role);
    if (!token) {
      return sendJson(res, 500, {error: 'Voice token could not be created'});
    }
    return sendJson(res, 200, {
      token,
      url: config.livekitUrl,
      identity,
      roomName,
      role,
      expiresAt: Math.floor(nowMs / 1000) + TOKEN_TTL_SECONDS,
    });
  }

  const server = http.createServer((req, res) => {
    const url = new URL(req.url || '/', 'http://localhost');
    if (url.pathname === '/healthz') {
      if (req.method !== 'GET') {
        return sendJson(res, 405, {error: 'Method not allowed'});
      }
      const configured = isConfigured(config);
      return sendJson(res, configured ? 200 : 503, {
        ok: configured,
        configured,
        service: 'mini-voice-party-livekit-token',
        livekitConfigured: Boolean(config.livekitUrl),
        firebaseProjectConfigured: Boolean(config.firebaseProjectId),
      });
    }
    if (url.pathname === '/livekitToken') {
      if (req.method !== 'POST') {
        return sendJson(res, 405, {error: 'Method not allowed'});
      }
      handleToken(req, res).catch(() => {
        if (!res.headersSent) {
          sendJson(res, 500, {error: 'Voice token request failed'});
        }
      });
      return undefined;
    }
    return sendJson(res, 404, {error: 'Not found'});
  });

  server.headersTimeout = 15000;
  server.requestTimeout = 30000;
  return server;
}

if (require.main === module) {
  const config = configFromEnv();
  const server = createTokenServer({config});
  server.listen(config.port, '0.0.0.0', () => {
    // Never log the API key in full, and never the API secret.
    console.log(
      `livekit token server listening on ${config.port} ` +
        `(configured: ${isConfigured(config)})`,
    );
  });
  for (const signal of ['SIGTERM', 'SIGINT']) {
    process.on(signal, () => server.close(() => process.exit(0)));
  }
}

module.exports = {
  createTokenServer,
  buildLiveKitToken,
  verifyFirebaseIdToken,
  parseFirestoreFields,
  configFromEnv,
  isConfigured,
  TOKEN_TTL_SECONDS,
};
