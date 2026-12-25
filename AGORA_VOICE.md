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

## Free secure setup: Render token server (current route)

Agora's console now creates projects in **App ID + Token** mode
(App Certificate enabled, auto-created Default Project included),
and such projects reject empty-token joins with `errInvalidToken`.
That was the Dec 25 failure: the guidance to use the Default
Project with no token was wrong because the project mode had not
been verified. There is no App ID-only choice to switch to, so
voice needs a token server. The free route is the Render service
in `token-server/` + `render.yaml` - no Firebase Blaze plan, no
service-account key, no paid plan.

How it works: the app sends its Firebase ID token; the server
verifies it against Google's public JWKS and checks the room,
live membership, suspension and mic seat in Firestore REST with
that user token (latest `firestore.rules` must be published).
The App Certificate exists only in Render's environment.

1. Publish the latest `firestore.rules` manually in Firebase
   Console first.
2. Agora Console: note the project **App ID**. The Default
   Project is fine now. Reveal the **App Certificate** only to
   paste it into Render in step 3 - never into chat, the app,
   Firestore, Git or screenshots.
3. Render Dashboard -> **New -> Blueprint** -> connect
   `haroon048/Zomeo`. Render reads `render.yaml` and prompts for
   `AGORA_APP_ID` and `AGORA_APP_CERTIFICATE` (`sync: false`
   secrets, stored only in Render). Create it and wait for the
   free web service `mini-voice-party-agora-token` to go live.
4. Open `https://mini-voice-party-agora-token.onrender.com/healthz`
   (exact host as Render shows it). It must return
   `{"ok":true,"configured":true,...}`; 503 means an env value is
   missing/not 32 hex - fix in Render -> Environment, redeploy.
5. On Haroon's PC, forget the old no-token config and release.
   The script asks for the App ID, then the token endpoint -
   paste `https://mini-voice-party-agora-token.onrender.com/agoraToken`
   (not Enter). It must print green
   `AGORA VOICE: ON ... secure token server` before building;
   red/OFF or NO-TOKEN TESTING means stop and screenshot.

   ```powershell
   git pull
   powershell -ExecutionPolicy Bypass -File tools\release_app_distribution.ps1 -ResetAgora -Notes "Agora secure token server"
   ```

Free-plan behaviour: Render spins the service down after about
15 idle minutes and waking can take about a minute. The app's
token request waits/retries through that cold start, so the first
voice join after idle is slow instead of failing; opening
`/healthz` before a test wakes it at once. 750 free instance
hours/month are shared across the Render workspace. Agora gives
10,000 free RTC minutes per calendar month per account
(listeners count too) - watch the console balance and do not
enable any paid plan without Haroon's explicit approval.

Legacy note: empty-token testing
(`AGORA_ALLOW_NO_TOKEN_TESTING=true`) still exists in code but
only works for an old App ID-only project. Do not use it with a
token-mode project.

## Alternative: Firebase Cloud Functions token server

`functions/` implements the same contract with Firebase Admin
(revocation checking included), but deploying it needs the Blaze
plan - a billing decision for Haroon, not enabled. If approved
later, the app only needs the endpoint URL swapped in
`tools/agora.local.env`; see `functions/.env.example` and the
deploy commands in git history of this file. The Render service
is the free route until then.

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
