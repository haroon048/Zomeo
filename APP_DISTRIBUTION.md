# Firebase App Distribution - Mini Voice Party

Free tester updates: no APK sending by hand. Testers install once from
the invite link/email, then every new release shows as an in-app update
alert (and an email). The app version increases on every release.

## One-time setup (Firebase Console)

1. Firebase Console > project **Zomeo** > **App Distribution** > Get started.
2. Create a tester group with alias **`testers`** and add tester emails
   (the invite link can also be shared, e.g. in a WhatsApp group).
3. Google Cloud Console (same project) > enable **Firebase App Testers API**
   - required for the in-app update alert inside the app.
4. On the release PC: `npm install -g firebase-tools`, then `firebase login`
   with the project owner account.

## Every release (one command, Windows PowerShell)

```powershell
.\tools\release_app_distribution.ps1 -Notes "What changed in this build"
```

This automatically:
- bumps the version in `pubspec.yaml` (patch + build number, e.g.
  1.0.1+2 -> 1.0.2+3) and `lib/core/app_version.dart`,
- prepends the notes to `RELEASE_NOTES.md` and writes
  `distribution/release-notes.txt`,
- builds the release APK and uploads it to App Distribution for the
  `testers` group with those release notes.

Use `-Testers "a@example.com,b@example.com"` instead of a group, or
`-SkipBump` to re-upload the current version. For a bigger jump run
`python tools/bump_version.py --minor --notes "..."` (or `--major`)
first, then the release command with `-SkipBump`.

## In-app update check

Release builds include the Firebase App Distribution Android SDK
(`firebase-appdistribution`, API library in all variants). On opening
the app, `AppUpdateService` asks the SDK to check; a signed-in tester
sees the prebuilt update dialog when a newer build exists. Debug
builds never prompt. The version shown in Settings > About us always
matches the distributed build.

Note: the first build testers install must be this 1.0.1 (2) build (or
newer) for in-app alerts to work on later updates.
