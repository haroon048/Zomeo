'use strict';

// Must stay byte-for-byte compatible with lib/core/livekit_config.dart:
// every phone derives the same LiveKit room name for a Firestore
// room id, and participant identity is the Firebase UID itself.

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

function roomNameFor(roomId) {
  const cleaned = String(roomId).replace(/[^A-Za-z0-9_-]/g, '_');
  const base = cleaned.length === 0 ? 'room' : cleaned;
  const name = `mvp_${base}`;
  if (name.length <= 64) return name;
  const suffix = hash32(String(roomId)).toString(16).padStart(8, '0');
  return `${name.substring(0, 55)}_${suffix}`;
}

function identityFor(firebaseUid) {
  return String(firebaseUid);
}

module.exports = {roomNameFor, identityFor};
