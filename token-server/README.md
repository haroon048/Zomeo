# Mini Voice Party - LiveKit token server (Render free)

LiveKit Cloud always requires a signed access token; there is no
no-token mode. This small Node service issues the short-lived
LiveKit tokens. It runs on Render's **free** web-service plan; no
Firebase Blaze plan and no Firebase service-account key are needed.

## How it stays secure

- The **LiveKit API secret lives only in Render's environment**
  (`LIVEKIT_API_SECRET`). It is never in Git, the Flutter app,
  Firestore, chat, or logs. Do not paste it anywhere else.
- The app sends its **Firebase ID token**. The server verifies the
  JWT signature/claims against Google's public securetoken JWKS,
  then reads `rooms/{roomId}`, `rooms/{roomId}/members/{uid}` and
  `moderation/{uid}` from Firestore REST **with that user token**,
  so Firestore security rules still apply. The latest
  `firestore.rules` must be published first (signed-in read for
  rooms/members, own-document read for moderation).
- A token is issued only to a live member of that exact room, for
  the server-derived LiveKit room name (`mvp_<roomId>`) and
  identity (the Firebase UID). The publish grant
  (`canPublish`, microphone source only) requires a mic seat
  (seatIndex 0-19); audience tokens are subscribe-only.
  Suspended accounts get no token. Tokens last one hour; taking
  or leaving a seat re-issues through this server.
- Fail closed: missing/invalid config, bad auth, Firestore errors
  (including unpublished rules denying the read) never produce a
  token. Rate limit: 60 requests/minute per IP and per account.

Known limit: Firebase ID-token **revocation** is not checked (that
needs a service account). ID tokens expire within an hour, and the
room/seat/suspension checks run on every request, so a banned user
stops receiving new tokens immediately.

## Deploy on Render (free)

1. Publish the latest `firestore.rules` in Firebase Console first.
2. In LiveKit Cloud, open the **Mini Voice Party Testing** project
   -> Settings -> Keys. Note the project URL
   (`wss://<your-project>.livekit.cloud`) and API key. Reveal/copy
   the **API secret** only into Render in step 4 - nowhere else.
3. Render Dashboard -> **New -> Blueprint** -> connect the
   `haroon048/Zomeo` GitHub repository. Render reads `render.yaml`
   at the repo root and proposes one free web service,
   `mini-voice-party-livekit-token` (Singapore, root
   `token-server`).
4. When Render prompts for the `sync: false` environment values,
   enter `LIVEKIT_URL`, `LIVEKIT_API_KEY` and
   `LIVEKIT_API_SECRET` there. Apply / create the Blueprint and
   wait for the deploy to go live.
5. Open `https://mini-voice-party-livekit-token.onrender.com/healthz`
   (use the exact URL Render shows if the name differs). It must
   return `{"ok":true,"configured":true,...}`. If it returns 503,
   an environment value is missing or malformed - fix it in
   Render -> service -> Environment, then redeploy.
6. The app endpoint is the same host plus `/livekitToken`, e.g.
   `https://mini-voice-party-livekit-token.onrender.com/livekitToken`.

## Connect the app

On Haroon's PC, release; the script asks once for the Render
endpoint and must print green `LIVEKIT VOICE: ON` before building:

```powershell
git pull
powershell -ExecutionPolicy Bypass -File tools\release_app_distribution.ps1 -Notes "LiveKit voice"
```

## Free-plan behaviour (read before testing)

- Render free web services **spin down after about 15 minutes**
  without traffic; the next request can take **up to about a
  minute** to wake the service. The app's token request waits and
  retries for that wake-up, so the first voice join after idle is
  slow (connecting state) instead of failing. Opening `/healthz`
  in a browser before a test wakes it immediately.
- 750 free instance hours per month are shared across the whole
  Render workspace. One token service used normally stays far
  below that; do not add keep-alive pingers without checking the
  workspace usage, and do not upgrade to a paid plan without
  Haroon's explicit approval.
- LiveKit Cloud free tier has its own monthly minute/bandwidth
  limits; watch the LiveKit console usage and do not enable a
  paid LiveKit plan without Haroon's approval.

## Local check

```bash
cd token-server
npm ci
npm test
LIVEKIT_URL=wss://<your-project>.livekit.cloud \
LIVEKIT_API_KEY=<key> LIVEKIT_API_SECRET=<secret> npm start
# GET http://localhost:10000/healthz
```

Never commit a real `.env`; `.env.example` lists names only.
