# Mini Voice Party - one-command Firebase App Distribution release (Windows).
#
# First time only:
#   1. Firebase Console > App Distribution > Get started.
#   2. Create a tester group with alias: testers  (add tester emails there,
#      or pass -Testers "a@example.com,b@example.com" instead).
#   3. Google Cloud Console > enable "Firebase App Testers API"
#      (needed for the in-app update alert).
#   4. Install Firebase CLI and log in:  npm install -g firebase-tools ; firebase login
#
# Every release after that (version auto-increases, notes are saved):
#   .\tools\release_app_distribution.ps1 -Notes "Fixed voice, new theme"
# Re-upload the current version without bumping:
#   .\tools\release_app_distribution.ps1 -SkipBump
param(
  [string]$Notes = "Bug fixes and improvements.",
  [string]$Groups = "testers",
  [string]$Testers = "",
  [switch]$SkipBump
)
$ErrorActionPreference = "Stop"
Set-Location (Split-Path $PSScriptRoot -Parent)

if (-not $SkipBump) {
  $version = python tools/bump_version.py --notes $Notes
  Write-Host "Version bumped to $version"
}

flutter pub get
flutter build apk --release

$apk = "build/app/outputs/flutter-apk/app-release.apk"
$appId = "1:320081231472:android:2fb394d81f535d68ba3eb5"
$argsList = @("appdistribution:distribute", $apk, "--app", $appId,
              "--release-notes-file", "distribution/release-notes.txt")
if ($Testers) { $argsList += @("--testers", $Testers) }
elseif ($Groups) { $argsList += @("--groups", $Groups) }
firebase @argsList
Write-Host "Done. Testers get the update in the app / by email."
