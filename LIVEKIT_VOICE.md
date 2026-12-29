# Mini Voice Party - LiveKit voice

Voice engine: **LiveKit Cloud only**, official
`livekit/client-sdk-flutter` SDK 2.16 (Apache-2.0) and its example
flow. Checked 29 Dec 2026 against the official docs/pub.dev
README and YouTube LiveKit Flutter tutorials (mostly AI voice
agents, same connect + setMicrophoneEnabled flow; no paid or
seat-room tutorial method was taken from them). The old hybrid router, WebRTC mesh fallback, seat-change
reconnect, and manual audio-session switching were removed on
29 Dec 2026; there is one engine and one flow.

## How it works

- `LiveKitClient.initialize()` once at app start (`lib/main.dart`).
- Firebase owns rooms, mic seats, roles and mute state. LiveKit
  owns audio only.
- Everyone in a room joins the LiveKit room `mvp_<roomId>` with
  `prepareConnection(url, token)` first (DNS/TLS/edge pre-warm),
  then `connect(..., autoSubscribe: true)`; remote microphone
  tracks play automatically when subscribed.
- Participant identity = Firebase UID.
- The token server grants `canPublish` (microphone source only)
  to every live room member, so taking or leaving a seat never
  reconnects. The app opens the mic with
  `setMicrophoneEnabled(true)` only while seated, unmuted, not
  host-muted, and microphone permission is granted; seat leave,
  mute, and host mute close it on the same connection.
- Speaker routing goes through `AudioManager` speaker preference;
  LiveKit owns the audio session.
- Speaking glow: LiveKit active-speaker audio levels.
- Internet drop: the SDK reconnects itself; a final disconnect
  shows Voice error with Retry voice. No silent fallback engine.

## Token server (secure)

- `token-server/` on Render free, or `functions/` on Firebase
  with the same contract: `POST /livekitToken`, Firebase ID token
  in, short-lived (1h) LiveKit JWT + `wss://` URL out. The server
  checks the account is a live, non-suspended member of the exact
  room before issuing.
- LiveKit API secret lives only in the server environment.
  Never in the app, Git, Firestore or chat.
- The app build needs only the endpoint:
  `--dart-define=LIVEKIT_TOKEN_ENDPOINT=https://<host>/livekitToken`
  (green `LIVEKIT VOICE: ON` required in the release terminal).
- After changing `token-server/`, Render must redeploy before the
  new grant behaviour is live.

## Two-phone test (mandatory before calling voice fixed)

Same latest build both phones, different accounts, same room,
both take a mic seat and unmute, speak both ways. Then
mute/unmute, host mute, leave seat (voice stops, still hears),
re-sit, leave/rejoin. Settings > Voice test shows the stage on
each phone; seated + unmuted on both it should read
`voice path ready` (not seated / mic muted / waiting for other
mic are earlier stages, not ready). First join after
idle can take about a minute while Render wakes.
