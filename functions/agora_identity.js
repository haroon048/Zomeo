'use strict';

// Must stay byte-for-byte compatible with lib/core/agora_config.dart:
// every phone maps a speaking Agora UID back to the Firebase UID and
// derives the same channel name for a Firestore room id.

function hash32(value) {
  let hash = 0x811c9dc5;
  for (let i = 0; i < value.length; i++) {
    const unit = value.charCodeAt(i);
    hash ^= unit & 0xff;
    hash = Math.imul(hash, 0x01000193) >>> 0;
    hash ^= (unit >> 8) & 0xff;
    hash = Math.imul(hash, 0x01000193) >>> 0;
  }
  return hash >>> 0;
}

function channelFor(roomId) {
  const cleaned = String(roomId).replace(/[^A-Za-z0-9_-]/g, '_');
  const base = cleaned.length === 0 ? 'room' : cleaned;
  const channel = `mvp_${base}`;
  if (channel.length <= 64) return channel;
  const suffix = hash32(String(roomId)).toString(16).padStart(8, '0');
  return `${channel.substring(0, 55)}_${suffix}`;
}

function agoraUidFor(firebaseUid) {
  let hash = hash32(String(firebaseUid));
  hash = (hash ^ (hash >>> 16)) >>> 0;
  hash = Math.imul(hash, 0x7feb352d) >>> 0;
  hash = (hash ^ (hash >>> 15)) >>> 0;
  const uid = (hash >>> 0) & 0x7fffffff;
  return uid === 0 ? 1 : uid;
}

module.exports = {channelFor, agoraUidFor};
