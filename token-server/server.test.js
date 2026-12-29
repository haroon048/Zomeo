'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const {
  createTokenServer,
  verifyFirebaseIdToken,
  parseFirestoreFields,
} = require('./server');
const {roomNameFor, identityFor} = require('./livekit_identity');

const config = {
  livekitUrl: 'wss://mini-voice-party-testing.livekit.cloud',
  livekitApiKey: 'APItestkey123',
  livekitApiSecret: 'test-secret-that-is-long-enough',
  firebaseProjectId: 'zomeo-523c2',
  port: 0,
};

function base64url(value) {
  return Buffer.from(
    typeof value === 'string' ? value : JSON.stringify(value),
  ).toString('base64url');
}

test('verifyFirebaseIdToken accepts a real RS256 Firebase-shaped JWT', async () => {
  const {publicKey, privateKey} = crypto.generateKeyPairSync('rsa', {
    modulusLength: 2048,
  });
  const jwk = publicKey.export({format: 'jwk'});
  jwk.kid = 'test-key';
  const nowSeconds = Math.floor(Date.now() / 1000);
  const header = base64url({alg: 'RS256', kid: 'test-key', typ: 'JWT'});
  const claims = {
    iss: 'https://securetoken.google.com/zomeo-523c2',
    aud: 'zomeo-523c2',
    sub: 'user-123',
    iat: nowSeconds - 10,
    auth_time: nowSeconds - 10,
    exp: nowSeconds + 3600,
  };
  const payload = base64url(claims);
  const signature = crypto
    .sign('RSA-SHA256', Buffer.from(`${header}.${payload}`), privateKey)
    .toString('base64url');
  const token = `${header}.${payload}.${signature}`;
  const fetchJwks = async () => [jwk];

  const verified = await verifyFirebaseIdToken(token, {
    projectId: 'zomeo-523c2',
    fetchJwks,
  });
  assert.equal(verified.uid, 'user-123');

  await assert.rejects(
    verifyFirebaseIdToken(token, {projectId: 'other-project', fetchJwks}),
  );
  await assert.rejects(
    verifyFirebaseIdToken(`${header}.${payload}.invalid`, {
      projectId: 'zomeo-523c2',
      fetchJwks,
    }),
  );
  const expiredPayload = base64url({...claims, exp: nowSeconds - 10});
  const expiredSignature = crypto
    .sign(
      'RSA-SHA256',
      Buffer.from(`${header}.${expiredPayload}`),
      privateKey,
    )
    .toString('base64url');
  await assert.rejects(
    verifyFirebaseIdToken(`${header}.${expiredPayload}.${expiredSignature}`, {
      projectId: 'zomeo-523c2',
      fetchJwks,
    }),
  );
});

test('parseFirestoreFields unwraps REST value types', () => {
  const fields = parseFirestoreFields({
    fields: {
      online: {booleanValue: true},
      seatIndex: {integerValue: '3'},
      status: {stringValue: 'suspended'},
      lastSeenAt: {timestampValue: '2026-12-25T00:00:00Z'},
    },
  });
  assert.deepEqual(fields, {
    online: true,
    seatIndex: 3,
    status: 'suspended',
    lastSeenAt: '2026-12-25T00:00:00Z',
  });
});

async function withServer(options, run) {
  const server = createTokenServer({config, ...options});
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;
  try {
    await run(base);
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
}

function docs({seatIndex = -1, memberStatus = 200, suspended = false} = {}) {
  return async ({path}) => {
    if (path === 'rooms/room1') return {status: 200, fields: {}};
    if (path === 'rooms/room1/members/user-123') {
      return {
        status: memberStatus,
        fields:
          memberStatus === 200 ? {online: true, seatIndex} : {},
      };
    }
    if (path === 'moderation/user-123') {
      return suspended
        ? {status: 200, fields: {status: 'suspended'}}
        : {status: 404, fields: {}};
    }
    return {status: 404, fields: {}};
  };
}

async function postToken(base, {role = 'subscriber', identity, roomName} = {}) {
  return fetch(`${base}/livekitToken`, {
    method: 'POST',
    headers: {
      Authorization: 'Bearer test-id-token',
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      roomId: 'room1',
      roomName: roomName ?? roomNameFor('room1'),
      identity: identity ?? identityFor('user-123'),
      role,
    }),
  });
}

const verifyOk = async () => ({uid: 'user-123'});

test('healthz reports configured without leaking values', async () => {
  await withServer({verifyIdToken: verifyOk}, async (base) => {
    const response = await fetch(`${base}/healthz`);
    assert.equal(response.status, 200);
    const body = await response.json();
    assert.equal(body.ok, true);
    assert.equal(JSON.stringify(body).includes(config.livekitApiSecret), false);
  });
});

test('issues a real LiveKit JWT to a live seated publisher', async () => {
  await withServer(
    {verifyIdToken: verifyOk, fetchFirestoreDoc: docs({seatIndex: 0})},
    async (base) => {
      const response = await postToken(base, {role: 'publisher'});
      assert.equal(response.status, 200);
      const body = await response.json();
      assert.equal(body.url, config.livekitUrl);
      assert.equal(body.identity, 'user-123');
      assert.equal(body.roomName, roomNameFor('room1'));
      assert.equal(body.role, 'publisher');
      const [header, payload, signature] = body.token.split('.');
      const claims = JSON.parse(
        Buffer.from(payload, 'base64url').toString('utf8'),
      );
      assert.equal(
        JSON.parse(Buffer.from(header, 'base64url').toString('utf8')).alg,
        'HS256',
      );
      assert.equal(claims.iss, config.livekitApiKey);
      assert.equal(claims.sub, 'user-123');
      assert.equal(claims.video.roomJoin, true);
      assert.equal(claims.video.room, roomNameFor('room1'));
      assert.equal(claims.video.canPublish, true);
      assert.deepEqual(claims.video.canPublishSources, ['microphone']);
      assert.equal(claims.video.canPublishData, false);
      assert.equal(claims.video.canSubscribe, true);
      assert.ok(claims.exp > claims.nbf);
      const expected = crypto
        .createHmac('sha256', config.livekitApiSecret)
        .update(`${header}.${payload}`)
        .digest('base64url');
      assert.equal(signature, expected);
    },
  );
});

test('subscriber token cannot publish', async () => {
  await withServer(
    {verifyIdToken: verifyOk, fetchFirestoreDoc: docs({seatIndex: -1})},
    async (base) => {
      const response = await postToken(base);
      assert.equal(response.status, 200);
      const body = await response.json();
      const claims = JSON.parse(
        Buffer.from(body.token.split('.')[1], 'base64url').toString('utf8'),
      );
      assert.equal(claims.video.canPublish, false);
      assert.equal(claims.video.canPublishData, false);
      assert.equal(claims.video.canPublishSources, undefined);
    },
  );
});

test('live member gets mic grant without a seat; rejects non-member, suspended, bad identity', async () => {
  await withServer(
    {verifyIdToken: verifyOk, fetchFirestoreDoc: docs({seatIndex: -1})},
    async (base) => {
      assert.equal((await postToken(base, {role: 'publisher'})).status, 200);
      assert.equal((await postToken(base)).status, 200);
      assert.equal((await postToken(base, {identity: 'someone-else'})).status, 403);
      assert.equal(
        (await postToken(base, {roomName: 'mvp_other'})).status,
        403,
      );
    },
  );
  await withServer(
    {verifyIdToken: verifyOk, fetchFirestoreDoc: docs({memberStatus: 404})},
    async (base) => {
      assert.equal((await postToken(base)).status, 403);
    },
  );
  await withServer(
    {
      verifyIdToken: verifyOk,
      fetchFirestoreDoc: docs({seatIndex: 0, suspended: true}),
    },
    async (base) => {
      assert.equal((await postToken(base, {role: 'publisher'})).status, 403);
    },
  );
});

test('rejects missing/invalid auth and fails closed on Firestore errors', async () => {
  await withServer(
    {
      verifyIdToken: async () => {
        throw new Error('bad');
      },
      fetchFirestoreDoc: docs(),
    },
    async (base) => {
      assert.equal((await postToken(base)).status, 401);
      const noAuth = await fetch(`${base}/livekitToken`, {method: 'POST'});
      assert.equal(noAuth.status, 401);
    },
  );
  await withServer(
    {
      verifyIdToken: verifyOk,
      fetchFirestoreDoc: async () => ({status: 403, fields: {}}),
    },
    async (base) => {
      assert.equal((await postToken(base)).status, 502);
    },
  );
});

test('unconfigured server fails closed', async () => {
  const server = createTokenServer({
    config: {...config, livekitApiSecret: ''},
    verifyIdToken: verifyOk,
    fetchFirestoreDoc: docs({seatIndex: 0}),
  });
  await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;
  try {
    assert.equal((await fetch(`${base}/healthz`)).status, 503);
    assert.equal((await postToken(base, {role: 'publisher'})).status, 500);
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
});
