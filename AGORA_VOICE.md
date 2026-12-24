# Agora RTC Voice

Room voice has two engines behind `HybridVoiceService`:

- **Agora RTC** (`agora_rtc_engine` 6.6.4, live-broadcasting profile,
  chatroom audio scenario, audio only) when configured at build time.
- **WebRTC mesh** (existing free engine) otherwise, and as an
  automatic fallback if Agora join/connection fails in a room.

Zego code, dependency, config, release prompts and docs are removed.

Firebase still owns rooms, seats, host/co-host permissions, mute
state and presence. Agora only carries audio:

- Everyone joins the room channel and subscribes to remote audio.
- Seated = broadcaster. Audience cannot publish at the SDK level.
- Publishing happens only while seated, unmuted, and after mic
  permission. Muted/audience disables local capture.
- All 20 mic seats can publish. Speaking glow uses Agora volume
  indication mapped back to Firebase UIDs.
- No Firestore rules change is needed for Agora itself.

## Free testing setup (no payment, no App Certificate in app)

Agora currently gives each account 10,000 free RTC minutes per
calendar month across voice/video/live streaming; participant
minutes count for listeners too, so watch the console balance.
After the free minutes, voice is billed per participant-minute, so
do not enable a paid plan without Haroon's explicit approval.

1. Sign in at https://console.agora.io. **Do not use the
   auto-created Default Project**: Agora creates it with App ID +
   Token authentication (App Certificate enabled), so it rejects
   the app's empty-token testing join with `errInvalidToken` and
   voice falls back silently. That was the Dec 25 failure.
2. Open **Projects -> Create New**, name it e.g.
   `Mini Voice Party Test`, and choose authentication
   **App ID only** — do **not** tick
   **Secured mode: APP ID + Token**. Submit.
3. Copy only the new project's **App ID** (32 hex characters).
   If the project page shows a Certificate value, it is the wrong
   mode; create another App ID-only project. The app joins with
   an empty token in explicit no-token testing mode.
4. Never paste the App Certificate into chat, the app, Firestore,
   or the release script.
5. If an old App ID was already saved, delete
   `tools/agora.local.env` first so the script asks again, then
   release as usual:

   ```powershell
   git pull
   powershell -ExecutionPolicy Bypass -File tools\release_app_distribution.ps1 -Notes "Agora voice test"
   ```

   First run asks for the Agora App ID, then the token server URL.
   Press Enter at the token URL for free no-token testing. The
   script saves only App ID + mode to gitignored
   `tools/agora.local.env` and must print green
   `AGORA VOICE: ON ... NO-TOKEN TESTING` before building. If it
   prints red/OFF, stop and screenshot; do not send that APK.

Local debug run:

```powershell
flutter run --dart-define=AGORA_APP_ID=<appid> --dart-define=AGORA_ALLOW_NO_TOKEN_TESTING=true
```

## Secure production setup (token server)

Before public launch, enable the App Certificate in Agora Console
and deploy the token server in `functions/`. It verifies the
Firebase ID token, suspension status, live room membership, exact
channel/UID, and mic seat for publisher privilege, then returns a
one-hour token. Seat changes renew the token with the right role;
expiry callbacks fetch a fresh token.

Cloud Functions deployment requires the Firebase Blaze plan, which
is a billing decision for Haroon; it is not enabled by this change.
When approved:

```powershell
cd functions
npm ci
# Put AGORA_APP_ID=<appid> in functions/.env (identifier, not secret)
firebase functions:secrets:set AGORA_APP_CERTIFICATE
firebase deploy --only functions:agoraToken
```

Then put the deployed HTTPS function URL in
`tools/agora.local.env` as `AGORA_TOKEN_ENDPOINT`, set
`AGORA_ALLOW_NO_TOKEN_TESTING=false`, and release again. The script
must print `AGORA VOICE: ON ... secure token server`.

## Two-phone test checklist (same build, different accounts)

1. Both phones install the same Agora build and join the same room.
2. Both sit and unmute: voice both ways, clear, no doubling/echo.
3. Mute/unmute: other side stops/starts hearing immediately.
4. Leave seat: voice stops. Re-sit + unmute: voice returns.
5. Listener hears seated speakers and cannot publish.
6. Speaking glow follows the talker on both phones.
7. Speaker toggle switches loudspeaker/earpiece; headset route works.
8. Leave and rejoin the room: voice returns without app restart.
9. Switch rooms: no audio leaks from the previous room.
10. Weak Wi-Fi/mobile data and background/foreground transitions.
11. Five seated users hear each other; test seats up to the room's
    configured count (5/9/15/20 and Birthday modes).

If voice fails, screenshot Settings sound log. It shows Agora
configured/token mode, joined, role, seat, mic, publishing,
permission, remote broadcaster count and the last Agora error,
without printing secrets or tokens.

## Platform notes

- Android declares internet, record audio, modify audio settings,
  network state and Bluetooth connect. The Agora SDK's camera
  permission is removed in the app manifest because this app is
  voice-only.
- This repository currently has no `ios/` scaffold. When iOS is
  added, set `NSMicrophoneUsageDescription` in Info.plist and enable
  the Audio background mode before testing iOS voice.
- Force WebRTC for one build with
  `--dart-define=AGORA_VOICE_ENABLED=false`, or release with
  `-AllowWebRtc`.
