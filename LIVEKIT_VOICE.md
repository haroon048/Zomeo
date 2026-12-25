# Mini Voice Party - LiveKit voice

Voice engine: **LiveKit Cloud** (`livekit_client` Flutter SDK),
replacing Agora (whose token-mode project was never wired to a
deployed token server, so joins were rejected and voice fell back
to the WebRTC mesh). The WebRTC mesh remains only as an automatic
fallback when LiveKit is unconfigured or a join fails.

## How it works

- Firebase owns rooms, mic seats, roles and mute state. LiveKit
  owns audio only. No schema change.
- Everyone in a room joins the LiveKit room `mvp_<roomId>` and
  auto-subscribes to remote microphone tracks.
- Participant identity = Firebase UID (unique per account;
  speaking levels map straight back to room members).
- Publishing is a **token grant**: the token server issues
  `canPublish` (microphone source only - no camera/screen) only
  while the Firestore member doc holds a mic seat (0-19).
  Audience tokens are subscribe-only. Taking/leaving a seat
  re-issues the token through the server and reconnects.
- Mic track is enabled only while seated + unmuted + microphone
  permission granted. Host mute / seat removal flows through the
  existing Firestore member state into the same sync path.
- Speaking glow: LiveKit active-speaker audio levels.
- Internet drop: the SDK reconnects itself
  (RoomReconnecting/RoomReconnected); only a final disconnect
  surfaces an error and falls back to WebRTC for that room.

## Token server (secure)

- `token-server/` on Render free (see its README + `render.yaml`),
  or `functions/` on Firebase (Blaze) with the same contract:
  `POST /livekitToken`, Firebase ID token in, short-lived (1h)
  LiveKit JWT + `wss://` URL out.
- LiveKit API secret lives only in the server environment
  (Render env / Secret Manager). Never in the app, Git, Firestore
  or chat.
- The app build needs only the endpoint:
  `--dart-define=LIVEKIT_TOKEN_ENDPOINT=https://<host>/livekitToken`
  (the release script prompts once and saves it to gitignored
  `tools/livekit.local.env`; green `LIVEKIT VOICE: ON` required).

## Setup checklist

1. LiveKit Cloud project **Mini Voice Party Testing** -> Settings
   -> Keys: project URL, API key, API secret.
2. Publish latest `firestore.rules`.
3. Render Blueprint deploy with `LIVEKIT_URL`, `LIVEKIT_API_KEY`,
   `LIVEKIT_API_SECRET`; `/healthz` must return configured true.
4. `git pull`, release command, paste the `/livekitToken`
   endpoint, green LIVEKIT VOICE: ON, install same build on both
   phones.

## Two-phone test (mandatory before calling voice fixed)

Phone A host creates/joins room, sits, unmutes, speaks. Phone B
different account joins same room, takes a seat, unmutes, speaks.
Pass = A hears B and B hears A, speaking glow both ways, then:
mute/unmute, host mute, leave seat (voice stops, still hears),
re-sit, leave room/rejoin, airplane-mode reconnect. First join
after ~15 idle minutes can take ~1 minute (Render free wake-up);
open `/healthz` before the test to wake it. If voice fails,
screenshot Settings sound log (diagnostic line) - it names the
exact stage that failed.
