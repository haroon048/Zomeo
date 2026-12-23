# Zego Voice (testing)

Room voice now has two engines behind `HybridVoiceService`:

- **ZEGOCLOUD** (`zego_express_engine`, HighQualityChatroom scenario,
  audio only) when credentials are configured at build time.
- **WebRTC mesh** (existing free engine) otherwise, and as an
  automatic fallback if Zego login/publish fails in a room.

No Firestore rules change. Seat/mute/limit rules are unchanged:
only seated, unmuted users inside the 8-publisher limit publish;
everyone in the room hears them. Speaking glow is driven by the
Zego sound-level monitor.

## What Haroon needs to provide

1. Create a project at https://console.zegocloud.com (free
   10,000 minutes on sign-up; after that voice is billed per
   participant-minute, so this is for testing until a paid plan
   is approved).
2. From the project page copy the **AppID** (number) and
   **AppSign** (64 characters). Do not commit them and do not
   paste the AppSign in chat.

## Build with Zego enabled

Local run:

```
flutter run --dart-define=ZEGO_APP_ID=<appid> --dart-define=ZEGO_APP_SIGN=<appsign>
```

Release APK through App Distribution (PowerShell, same window):

```
$env:ZEGO_APP_ID = "<appid>"
$env:ZEGO_APP_SIGN = "<appsign>"
powershell -ExecutionPolicy Bypass -File tools\release_app_distribution.ps1 -Notes "Zego voice test"
```

The script prints `Zego voice enabled in this build.` when the
variables are set. Without them the build silently keeps WebRTC.

To force WebRTC even with credentials present, add
`--dart-define=ZEGO_VOICE_ENABLED=false`.

## Test checklist (two phones, same build)

1. Both phones install the same Zego build, join the same room.
2. Both sit on mic seats and unmute: voice both ways, clear.
3. Mute/unmute: other side stops/starts hearing instantly.
4. Leave seat: voice stops; re-sit + unmute: voice returns.
5. Speaking glow follows whoever is talking, both phones.
6. Speaker toggle still switches loudspeaker/earpiece.
7. A third phone as listener hears seated speakers.

## Before public launch

- AppSign in the client is testing-only. Switch to token
  authentication: a small server generates room tokens, the app
  passes `token` in `ZegoRoomConfig`, and AppSign is removed.
- Watch the free-minutes balance in the Zego console; a room
  with many listeners consumes participant-minutes for everyone
  playing streams, not only speakers.
