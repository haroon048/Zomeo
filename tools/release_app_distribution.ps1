# Mini Voice Party - one-command Firebase App Distribution release (Windows).
#
# First time only:
#   1. Firebase Console > App Distribution > Get started.
#   2. Tester group "Zomeo Testers" (alias: zomeo-testers) must exist with
#      the tester emails in it. The invite link alone does not put anyone
#      in the group; a tester only gets release emails after accepting the
#      invite AND being in the group the release is sent to.
#   3. Google Cloud Console > enable "Firebase App Testers API"
#      (needed for the in-app update alert).
#   4. Install Firebase CLI and log in:  npm install -g firebase-tools ; firebase login
#
# Every release after that (version auto-increases, notes are saved):
#   .\tools\release_app_distribution.ps1 -Notes "Fixed voice, new theme"
# First upload / re-upload of the current version WITHOUT bumping it again:
#   .\tools\release_app_distribution.ps1 -SkipBump -Notes "Mini Voice Party theme update"
#   (-NoBump is the same switch.)
param(
  [string]$Notes = "Bug fixes and improvements.",
  [string]$Groups = "zomeo-testers",
  [string]$Testers = "",
  [switch]$SkipBump,
  [switch]$NoBump
)
# Native commands (firebase/flutter/python) write progress/spinners to
# stderr. With "Stop", Windows PowerShell 5.1 turns that stderr into a
# terminating NativeCommandError even when the command succeeds, so keep
# "Continue" here and check $LASTEXITCODE after every native command via
# Assert-LastExit. Cmdlets below use -ErrorAction Stop explicitly.
$ErrorActionPreference = "Continue"
if (Get-Variable PSNativeCommandUseErrorActionPreference -ErrorAction SilentlyContinue) {
  $PSNativeCommandUseErrorActionPreference = $false
}
Set-Location (Split-Path $PSScriptRoot -Parent) -ErrorAction Stop
$projectId = "zomeo-523c2"
$appId = "1:320081231472:android:2fb394d81f535d68ba3eb5"

function Assert-LastExit([string]$Step) {
  if ($LASTEXITCODE -ne 0) {
    throw "$Step failed (exit code $LASTEXITCODE). Nothing was distributed."
  }
}

# Preflight: the group alias must really exist in the Firebase project.
# Sending to a wrong/empty alias uploads a build nobody is notified about,
# so stop BEFORE bumping the version or building the APK.
if (-not $Testers -and $Groups) {
  $groupList = firebase appdistribution:groups:list --project $projectId 2>&1 | Out-String
  $groupExit = $LASTEXITCODE
  # firebase-tools can print the full group table and "Groups listed
  # successfully" and THEN crash with "An unexpected error has occurred"
  # (exit code 2). The alias appearing in that table is the proof this
  # preflight needs, so a non-zero exit alone must not stop the release.
  # Only fail when an alias is missing from the output.
  foreach ($alias in ($Groups -split ",")) {
    $alias = $alias.Trim()
    if ($alias -and $groupList -notmatch "(?m)(^|[\s|])$([regex]::Escape($alias))([\s|]|$)") {
      Write-Host $groupList
      if ($groupExit -ne 0) {
        throw "firebase appdistribution:groups:list failed (exit code $groupExit) and group alias '$alias' was not in its output. Nothing was distributed. Version was NOT bumped."
      }
      throw "Tester group alias '$alias' not found in project $projectId. Create the 'Zomeo Testers' group (alias zomeo-testers) in Firebase Console > App Distribution > Testers and Groups, add the tester emails to it, then run again. Version was NOT bumped."
    }
  }
  if ($groupExit -ne 0) {
    Write-Host "Note: firebase groups:list exited with code $groupExit after listing the group; continuing because '$Groups' was in its output."
  }
  Write-Host "Tester group OK: $Groups"
}

if ($SkipBump -or $NoBump) {
  # Keep the current version (e.g. first upload of 1.0.1+2); only refresh
  # the release notes file that is sent with this upload.
  $pubspec = Get-Content "pubspec.yaml" -Raw -ErrorAction Stop
  if ($pubspec -match "(?m)^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$") {
    $current = "$($Matches[1]) ($($Matches[2]))"
  } else {
    throw "Could not read 'version: x.y.z+build' from pubspec.yaml."
  }
  New-Item -ItemType Directory -Force "distribution" -ErrorAction Stop | Out-Null
  Set-Content "distribution/release-notes.txt" "Mini Voice Party $current`n`n$Notes`n" -Encoding UTF8 -ErrorAction Stop
  Write-Host "Version kept at $current (no bump)."
} else {
  $version = python tools/bump_version.py --notes $Notes
  Assert-LastExit "python tools/bump_version.py"
  Write-Host "Version bumped to $version"
}

flutter pub get
Assert-LastExit "flutter pub get"
# Zego voice testing credentials come from the environment, never
# from the repo: set ZEGO_APP_ID and ZEGO_APP_SIGN before running.
$buildArgs = @("build", "apk", "--release")
if ($env:ZEGO_APP_ID -and $env:ZEGO_APP_SIGN) {
  $buildArgs += "--dart-define=ZEGO_APP_ID=$env:ZEGO_APP_ID"
  $buildArgs += "--dart-define=ZEGO_APP_SIGN=$env:ZEGO_APP_SIGN"
  Write-Host "Zego voice enabled in this build."
} else {
  Write-Host "Zego credentials not set; build will use WebRTC voice."
}
flutter @buildArgs
Assert-LastExit "flutter build apk --release"

$apk = "build/app/outputs/flutter-apk/app-release.apk"
$argsList = @("appdistribution:distribute", $apk, "--app", $appId,
              "--release-notes-file", "distribution/release-notes.txt")
if ($Testers) { $argsList += @("--testers", $Testers) }
elseif ($Groups) { $argsList += @("--groups", $Groups) }
# Same firebase-tools crash-after-success as groups:list above: if the
# output already says the release was distributed successfully, a
# non-zero exit code afterwards does not mean nothing was distributed.
$distLines = @()
firebase @argsList 2>&1 | Tee-Object -Variable distLines
$distExit = $LASTEXITCODE
if ($distExit -ne 0) {
  $distText = $distLines | Out-String
  if ($distText -match "distributed[^\r\n]*successfully") {
    Write-Host "Note: firebase distribute exited with code $distExit after reporting success; treating the release as distributed."
  } else {
    throw "firebase appdistribution:distribute failed (exit code $distExit). Nothing was distributed."
  }
}
Write-Host "Done. Release sent to group '$Groups'. Testers in that group get the email / in-app update."
