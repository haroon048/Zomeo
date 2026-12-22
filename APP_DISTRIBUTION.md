# Firebase App Distribution - Mini Voice Party

Free tester updates: no APK sending by hand. Testers install once from
the invite link/email, then every new release shows as an in-app update
alert (and an email). The app version increases on every release.

## One-time setup (Firebase Console)

1. Firebase Console > project **Zomeo** > **App Distribution** > Get started.
2. Tester group **Zomeo Testers** (alias **`zomeo-testers`**) with the
   tester emails added to it. The invite link can also be shared (e.g. in
   a WhatsApp group), but accepting the link alone does not put a tester
   in the group - release emails only go to testers in the group the
   release is sent to. The release script checks the alias exists in the
   project before bumping/building and stops if it does not.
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
  **Zomeo Testers** group (alias `zomeo-testers`) with those release notes.
  Any failed step (group check, build, upload) stops the script with an
  error instead of printing a false "Done".

First upload of the current version (no second bump):

```powershell
.\tools\release_app_distribution.ps1 -SkipBump -Notes "Mini Voice Party theme update"
```

`-SkipBump` (same as `-NoBump`) keeps the version already in
`pubspec.yaml` (e.g. 1.0.1+2) and only refreshes the release notes sent
with the upload. Use `-Testers "a@example.com,b@example.com"` instead of
a group, or `-Groups "other-alias"` for a different group. For a bigger jump run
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
