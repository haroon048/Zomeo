'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const {channelFor, agoraUidFor} = require('./agora_identity');

// Expected values are produced by lib/core/agora_config.dart; the
// two implementations must never drift or tokens/speaking glow
// will point at the wrong account.
test('matches Dart AgoraConfig identity values', () => {
  assert.equal(agoraUidFor('firebaseUidOne'), 203475370);
  assert.equal(agoraUidFor('BDn3EIybrXTOffKFqMrcBrz97Dp1'), 1362415754);
  assert.equal(channelFor('room/abc.123'), 'mvp_room_abc_123');
  assert.equal(
    channelFor('a'.repeat(84)),
    'mvp_' + 'a'.repeat(51) + '_2fd5f1d5',
  );
  assert.ok(channelFor('a'.repeat(84)).length <= 64);
});
