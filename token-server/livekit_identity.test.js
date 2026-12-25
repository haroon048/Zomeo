'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const {roomNameFor, identityFor} = require('./livekit_identity');

// Expected values are produced by lib/core/livekit_config.dart; the
// two implementations must never drift apart.
test('matches Dart LiveKitConfig identity values', () => {
  assert.equal(roomNameFor('room/abc.123'), 'mvp_room_abc_123');
  assert.equal(roomNameFor(''), 'mvp_room');
  assert.equal(identityFor('BDn3EIybrXTOffKFqMrcBrz97Dp1'),
    'BDn3EIybrXTOffKFqMrcBrz97Dp1');
  const long = roomNameFor('a'.repeat(200));
  assert.ok(long.length <= 64);
  assert.equal(long, roomNameFor('a'.repeat(200)));
  assert.notEqual(long, roomNameFor('b'.repeat(200)));
});
