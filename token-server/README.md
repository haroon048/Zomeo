# Mini Voice Party - Agora token server (Render free)

Agora's current console creates projects in **App ID + Token** mode
(App Certificate enabled), so the app cannot join with an empty
token. This small Node service issues the short-lived Agora tokens
instead. It runs on Render's **free** web-service plan; no Firebase
Blaze plan and no Firebase service-account key are needed.

## How it stays secure

- The **App Certificate lives only in Render's environment**
  (`AGORA_APP_CERTIFICATE`). It is never in Git, the Flutter app,
  Firestore, chat, or logs. Do not paste it anywhere else.
- The app sends its **Firebase ID token**. The server verifies the
  JWT signature/claims against Google's public securetoken JWKS,
  then reads `rooms/{roomId}`, `rooms/{roomId}/members/{uid}` and
  `moderation/{uid}` from Firestore REST **with that user token**,
  so Firestore security rules still apply. The latest
  `firestore.rules` must be published first (signed-in read for
  rooms/members, own-document read for moderation).
- A token is issued only to a live member of that exact room, for
  the server-derived channel name and Agora UID. Publisher
  privilege requires a mic seat (seatIndex 0-19). Suspended
  accounts get no token. Tokens last one hour; the app renews on
  seat change and before expiry.
- Fail closed: missing/invalid config, bad auth, Firestore errors
  (including unpublished rules denying the read) never produce a
  token. Rate limit: 60 requests/minute per IP and per account.

Known limit: Firebase ID-token **revocation** is not checked (that
needs a service account). ID tokens expire within an hour, and the
room/seat/suspension checks run on every request, so a banned user
stops receiving new tokens immediately.

## Deploy on Render (free)

1. Publish the latest `firestore.rules` in Firebase Console first.
2. In Agora Console, open the project (the Default Project is fine
   now - token mode is exactly what this server is for) and note
   the **App ID**. Reveal/copy the **App Certificate** only into
   Render in step 4 - nowhere else.
3. Render Dashboard -> **New -> Blueprint** -> connect the
   `haroon048/Zomeo` GitHub repository. Render reads `render.yaml`
   at the repo root and proposes one free web service,
   `mini-voice-party-agora-token` (Singapore, root `token-server`).
4. When Render prompts for the `sync: false` environment values,
   enter `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` there. Apply /
   create the Blueprint and wait for the deploy to go live.
5. Open `https://mini-voice-party-agora-token.onrender.com/healthz`
   (use the exact URL Render shows if the name differs). It must
   return `{"ok":true,"configured":true,...}`. If it returns 503,
   an environment value is missing or not 32 hex characters - fix
   it in Render -> service -> Environment, then redeploy.
6. The app endpoint is the same host plus `/agoraToken`, e.g.
   `https://mini-voice-party-agora-token.onrender.com/agoraToken`.

## Connect the app

On Haroon's PC, delete the old no-token config and release; the
script asks again - paste the App ID, then the Render endpoint URL
(not Enter). It must print green
`AGORA VOICE: ON ... secure token server` before building:

```powershell
del tools\agora.local.env
git pull
powershell -ExecutionPolicy Bypass -File tools\release_app_distribution.ps1 -Notes "Agora secure token server"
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
- Agora itself: 10,000 free RTC minutes per calendar month per
  account (listeners count too). Watch the Agora console balance;
  do not enable a paid Agora plan without Haroon's approval.

## Local check

```bash
cd token-server
npm ci
npm test
AGORA_APP_ID=<32 hex> AGORA_APP_CERTIFICATE=<32 hex> npm start
# GET http://localhost:10000/healthz
```

Never commit a real `.env`; `.env.example` lists names only.
