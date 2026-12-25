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
# The default build is a split arm64-only APK
# (--split-per-abi --target-platform=android-arm64): the universal APK
# carried the native libraries for every CPU type, which made the
# download much bigger than it needs to be. Almost every phone from
# the last several years is arm64. Only if a tester has a very old
# 32-bit phone that cannot install it, build the old universal APK
# with -Universal (note: split builds get a higher Android
# versionCode, so going back to universal afterwards can look like a
# downgrade to phones that already installed the split build).
# First upload / re-upload of the current version WITHOUT bumping it again:
#   .\tools\release_app_distribution.ps1 -SkipBump -Notes "Mini Voice Party theme update"
#   (-NoBump is the same switch.)
# The tester-group preflight (firebase appdistribution:groups:list) is
# SKIPPED by default: firebase-tools keeps failing that command on this
# PC (exit code 1/2, alias missing from captured output) even though the
# zomeo-testers group exists, which blocked every release before the
# build even started. The distribute step itself still fails loudly if
# the group alias is wrong, so nothing is silently sent nowhere.
# Pass -CheckGroup to run the old preflight check explicitly.
param(
  [string]$Notes = "Bug fixes and improvements.",
  [string]$Groups = "zomeo-testers",
  [string]$Testers = "",
  [switch]$SkipBump,
  [switch]$NoBump,
  [switch]$SkipPreflight,
  [switch]$CheckGroup,
  [switch]$AllowWebRtc,
  [switch]$Universal,
  [switch]$ResetAgora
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

# --- Agora voice check (runs BEFORE version bump/build) ---
# Agora App ID + token mode live in env or tools/agora.local.env
# (gitignored, never committed). The Agora App Certificate is NEVER
# asked for here and must never be put in the app. Agora projects
# are created in App ID + Token mode (certificate enabled, Default
# Project included) and REJECT empty-token joins with
# errInvalidToken - that is why voice kept failing. Secure mode
# uses the free Render token server (token-server/ + render.yaml;
# certificate only in Render's environment). Empty-token testing
# only works for a legacy App ID-only project. Pass -ResetAgora to
# forget a saved no-token setup and enter the Render endpoint.
# A build without a valid Agora setup stops here instead of silently
# shipping WebRTC. Pass -AllowWebRtc to intentionally build WebRTC.
$agoraLocalFile = Join-Path $PSScriptRoot "agora.local.env"
if ($ResetAgora -and (Test-Path $agoraLocalFile)) {
  Remove-Item $agoraLocalFile -Force
  Write-Host "Saved Agora config removed (-ResetAgora); setup will ask again."
}
function Clean-AgoraValue([string]$Value) {
  if (-not $Value) { return "" }
  return $Value.Trim().Trim('"').Trim("'").Trim()
}
$agoraAppId = Clean-AgoraValue $env:AGORA_APP_ID
$agoraTokenEndpoint = Clean-AgoraValue $env:AGORA_TOKEN_ENDPOINT
$agoraNoToken = Clean-AgoraValue $env:AGORA_ALLOW_NO_TOKEN_TESTING
$agoraSource = "environment variables"
if ((-not $agoraAppId) -and (Test-Path $agoraLocalFile)) {
  foreach ($line in (Get-Content $agoraLocalFile)) {
    if ($line -match "^\s*AGORA_APP_ID\s*=\s*(.+)$") { $agoraAppId = Clean-AgoraValue $Matches[1] }
    if ($line -match "^\s*AGORA_TOKEN_ENDPOINT\s*=\s*(.+)$") { $agoraTokenEndpoint = Clean-AgoraValue $Matches[1] }
    if ($line -match "^\s*AGORA_ALLOW_NO_TOKEN_TESTING\s*=\s*(.+)$") { $agoraNoToken = Clean-AgoraValue $Matches[1] }
  }
  $agoraSource = "tools/agora.local.env"
}
if (($agoraAppId -notmatch "^[0-9a-fA-F]{32}$") -and -not $AllowWebRtc) {
  Write-Host ""
  Write-Host "Agora voice setup missing - one-time setup:" -ForegroundColor Yellow
  Write-Host "1. Deploy the free Render token server first (token-server/README.md):"
  Write-Host "   Render -> New -> Blueprint -> haroon048/Zomeo, enter App ID + App Certificate in Render only."
  Write-Host "2. Copy the Agora project's App ID (32 characters) from https://console.agora.io"
  Write-Host "   The Default Project is fine now - token mode is what the Render server is for."
  Write-Host "3. Paste the Render endpoint, e.g. https://mini-voice-party-agora-token.onrender.com/agoraToken"
  for ($attempt = 1; $attempt -le 3 -and $agoraAppId -notmatch "^[0-9a-fA-F]{32}$"; $attempt++) {
    $enteredId = Read-Host "Agora App ID (right-click to paste, visible)"
    $enteredId = Clean-AgoraValue $enteredId
    if ($enteredId -match "[0-9a-fA-F]{32}") { $enteredId = $Matches[0] }
    $agoraAppId = $enteredId
    if ($agoraAppId -notmatch "^[0-9a-fA-F]{32}$") {
      Write-Host "App ID length is $($agoraAppId.Length), must be 32 hex characters. Copy it again from Agora Console." -ForegroundColor Yellow
    }
  }
  if ($agoraAppId -match "^[0-9a-fA-F]{32}$" -and -not $agoraTokenEndpoint) {
    $enteredEndpoint = Read-Host "Agora token server HTTPS URL (Render /agoraToken; Enter = legacy no-token TESTING only)"
    $agoraTokenEndpoint = Clean-AgoraValue $enteredEndpoint
    if ($agoraTokenEndpoint -and $agoraTokenEndpoint -notmatch "^https://") {
      Write-Host "Token endpoint must start with https:// - falling back to legacy no-token TESTING." -ForegroundColor Yellow
      $agoraTokenEndpoint = ""
    }
    if (-not $agoraTokenEndpoint) {
      $agoraNoToken = "true"
      Write-Host "WARNING: no-token testing only works for a legacy App ID-only project." -ForegroundColor Yellow
      Write-Host "Current Agora projects (Default Project included) are App ID + Token mode:" -ForegroundColor Yellow
      Write-Host "voice will NOT join without the Render token endpoint. Ctrl+C and deploy token-server first." -ForegroundColor Yellow
    }
  }
  if ($agoraAppId -match "^[0-9a-fA-F]{32}$") {
    Set-Content $agoraLocalFile "AGORA_APP_ID=$agoraAppId`nAGORA_TOKEN_ENDPOINT=$agoraTokenEndpoint`nAGORA_ALLOW_NO_TOKEN_TESTING=$agoraNoToken`n" -Encoding ASCII
    $agoraSource = "tools/agora.local.env (just saved)"
    Write-Host "Saved to tools/agora.local.env (gitignored, never committed). Next releases pick it up automatically."
  }
}
$agoraSecure = $agoraTokenEndpoint -match "^https://"
$agoraOk = ($agoraAppId -match "^[0-9a-fA-F]{32}$") -and ($agoraSecure -or $agoraNoToken -eq "true")
Write-Host ""
if ($agoraOk) {
  $agoraMode = if ($agoraSecure) { "secure token server" } else { "NO-TOKEN TESTING (legacy App ID-only project only; token-mode projects will reject join)" }
  Write-Host "==================================================" -ForegroundColor Green
  Write-Host " AGORA VOICE: ON  (App ID $($agoraAppId.Substring(0,4))...$($agoraAppId.Substring(28)), $agoraMode)" -ForegroundColor Green
  Write-Host " Config source: $agoraSource" -ForegroundColor Green
  Write-Host "==================================================" -ForegroundColor Green
} elseif ($AllowWebRtc) {
  Write-Host "==================================================" -ForegroundColor Yellow
  Write-Host " AGORA VOICE: OFF (-AllowWebRtc) - WebRTC build" -ForegroundColor Yellow
  Write-Host "==================================================" -ForegroundColor Yellow
} else {
  Write-Host "==================================================" -ForegroundColor Red
  Write-Host " AGORA VOICE: OFF - setup invalid" -ForegroundColor Red
  Write-Host " App ID length: $($agoraAppId.Length) (must be 32). Token endpoint: '$agoraTokenEndpoint'" -ForegroundColor Red
  Write-Host "==================================================" -ForegroundColor Red
  throw "Agora setup missing/invalid. Build stopped before version bump so a silent WebRTC build cannot ship. Delete tools/agora.local.env and run again to re-enter the Agora App ID."
}
Write-Host ""

# Run firebase with stdout/stderr redirected to files instead of through
# the PowerShell pipeline. The groups table is drawn with Unicode box
# characters; piping it through Windows PowerShell 5.1 mangles the
# encoding (the alias ends up interleaved with NUL/garbled bytes), so
# matching the group alias in the captured text failed even though the
# table on screen clearly showed it. Reading the raw bytes and decoding
# UTF-8/UTF-16 ourselves keeps the ASCII alias intact.
function Invoke-FirebaseCaptured([string[]]$FirebaseArgs) {
  $outFile = [System.IO.Path]::GetTempFileName()
  $errFile = [System.IO.Path]::GetTempFileName()
  $oldForceColor = $env:FORCE_COLOR
  $oldNoColor = $env:NO_COLOR
  try {
    $env:FORCE_COLOR = "0"
    $env:NO_COLOR = "1"
    # Run through cmd.exe directly, NOT Start-Process: on Windows the
    # npm-installed "firebase" resolves to a firebase.ps1 shim, which
    # Start-Process cannot launch (it fails with a StartProcessCommand
    # error and a null exit code, so distribute never even starts).
    # cmd.exe resolves the firebase.cmd shim correctly. Redirection is
    # done by cmd itself so output still lands in the temp files.
    $quotedArgs = ($FirebaseArgs | ForEach-Object {
      '"' + ($_ -replace '"', '\"') + '"'
    }) -join " "
    $cmdLine = "firebase $quotedArgs > `"$outFile`" 2> `"$errFile`""
    & cmd.exe /c $cmdLine
    $firebaseExitCode = $LASTEXITCODE
    $text = ""
    foreach ($file in @($outFile, $errFile)) {
      $bytes = [System.IO.File]::ReadAllBytes($file)
      if ($bytes.Length -eq 0) { continue }
      $nulCount = 0
      foreach ($b in $bytes) { if ($b -eq 0) { $nulCount++ } }
      if ($nulCount -gt ($bytes.Length / 4)) {
        $text += [System.Text.Encoding]::Unicode.GetString($bytes)
      } else {
        $text += [System.Text.Encoding]::UTF8.GetString($bytes)
      }
      $text += "`n"
    }
    # Strip NULs and ANSI colour escapes, then blank out every remaining
    # non-ASCII character (box-drawing table borders) so plain ASCII
    # matching of the alias / success line cannot be broken by encoding.
    $text = $text -replace "`0", ""
    $text = $text -replace "$([char]27)\[[0-9;]*m", ""
    $ascii = $text -replace "[^\x20-\x7E\r\n]", " "
    return @{ Text = $text; Ascii = $ascii; ExitCode = $firebaseExitCode }
  } finally {
    $env:FORCE_COLOR = $oldForceColor
    $env:NO_COLOR = $oldNoColor
    Remove-Item $outFile, $errFile -Force -ErrorAction SilentlyContinue
  }
}

# Preflight (opt-in only, skipped by default - see header): check the
# group alias really exists in the Firebase project before bumping the
# version or building the APK. Only runs with -CheckGroup.
if ($CheckGroup -and -not $SkipPreflight -and -not $Testers -and $Groups) {
  $groupResult = Invoke-FirebaseCaptured @("appdistribution:groups:list", "--project", $projectId)
  $groupExit = $groupResult.ExitCode
  $groupAscii = $groupResult.Ascii
  # If the table capture still does not show an alias, retry once with
  # --json: JSON has no box-drawing table, so there is nothing for the
  # console encoding to mangle.
  $missingAlias = $false
  foreach ($alias in ($Groups -split ",")) {
    $alias = $alias.Trim()
    if ($alias -and $groupAscii -notmatch [regex]::Escape($alias)) { $missingAlias = $true }
  }
  if ($missingAlias) {
    $jsonResult = Invoke-FirebaseCaptured @("appdistribution:groups:list", "--project", $projectId, "--json")
    if ($jsonResult.Ascii -match [regex]::Escape(($Groups -split ",")[0].Trim())) {
      $groupResult = $jsonResult
      $groupExit = $jsonResult.ExitCode
      $groupAscii = $jsonResult.Ascii
    }
  }
  # firebase-tools can print the full group table and "Groups listed
  # successfully" and THEN crash with "An unexpected error has occurred"
  # (exit code 2). The alias appearing in that table is the proof this
  # preflight needs, so a non-zero exit alone must not stop the release.
  # Only fail when an alias is missing from the output.
  foreach ($alias in ($Groups -split ",")) {
    $alias = $alias.Trim()
    if ($alias -and $groupAscii -notmatch [regex]::Escape($alias)) {
      Write-Host $groupResult.Text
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
} elseif (-not $Testers -and $Groups) {
  Write-Host "Skipping tester group preflight (default). Release will go to group '$Groups'; use -CheckGroup to verify it first."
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
# Agora config was resolved and printed at the top of this script
# (env or tools/agora.local.env); pass it into the build. The App
# Certificate is never part of the build.
# Split arm64 by default (see header): one APK with only the arm64
# native libraries instead of every CPU type, so testers download a
# much smaller file. -Universal restores the old all-CPU APK.
$buildArgs = @("build", "apk", "--release")
if ($Universal) {
  $apk = "build/app/outputs/flutter-apk/app-release.apk"
  Write-Host "Building UNIVERSAL APK (all CPU types, bigger download)."
} else {
  $buildArgs += "--split-per-abi"
  $buildArgs += "--target-platform=android-arm64"
  $apk = "build/app/outputs/flutter-apk/app-arm64-v8a-release.apk"
  Write-Host "Building split arm64 APK (smaller download; use -Universal only for a very old 32-bit phone)."
}
if ($agoraOk) {
  $buildArgs += "--dart-define=AGORA_APP_ID=$agoraAppId"
  if ($agoraSecure) {
    $buildArgs += "--dart-define=AGORA_TOKEN_ENDPOINT=$agoraTokenEndpoint"
  } else {
    $buildArgs += "--dart-define=AGORA_ALLOW_NO_TOKEN_TESTING=true"
  }
  Write-Host "Agora voice enabled in this build."
} else {
  Write-Host "Agora OFF for this build (-AllowWebRtc); WebRTC voice."
}
# Keep the full build output in a log file: when Gradle fails, the
# real error scrolls far above the final "exit code 1" line, so print
# the failure section again at the end where it can be screenshotted.
$buildLog = "build/release-build.log"
New-Item -ItemType Directory -Force "build" | Out-Null
flutter @buildArgs 2>&1 | Tee-Object -FilePath $buildLog
$buildExit = $LASTEXITCODE
if ($buildExit -ne 0) {
  Write-Host ""
  Write-Host "===== BUILD FAILED - real Gradle error below (full log: $buildLog) =====" -ForegroundColor Red
  $logLines = Get-Content $buildLog
  $failIndex = -1
  for ($i = 0; $i -lt $logLines.Count; $i++) {
    if ($logLines[$i] -match "FAILURE: Build failed|What went wrong") { $failIndex = $i; break }
  }
  if ($failIndex -ge 0) {
    $logLines[$failIndex..([math]::Min($failIndex + 40, $logLines.Count - 1))] | ForEach-Object { Write-Host $_ }
  } else {
    $logLines | Select-Object -Last 40 | ForEach-Object { Write-Host $_ }
  }
  Write-Host "===== END BUILD ERROR =====" -ForegroundColor Red
  throw "flutter build apk --release failed (exit code $buildExit). Nothing was distributed. Screenshot the BUILD FAILED section above."
}

if (-not (Test-Path $apk)) {
  throw "Build finished but $apk was not found. Nothing was distributed."
}
$apkSizeMb = [math]::Round((Get-Item $apk).Length / 1MB, 1)
Write-Host "APK ready: $apk ($apkSizeMb MB). Uploading to Firebase App Distribution..."
$argsList = @("appdistribution:distribute", $apk, "--app", $appId,
              "--release-notes-file", "distribution/release-notes.txt")
if ($Testers) { $argsList += @("--testers", $Testers) }
elseif ($Groups) { $argsList += @("--groups", $Groups) }
# Same firebase-tools crash-after-success as groups:list above: if the
# output already says the release was distributed successfully, a
# non-zero exit code afterwards does not mean nothing was distributed.
$distResult = Invoke-FirebaseCaptured $argsList
Write-Host $distResult.Text
$distExit = $distResult.ExitCode
if ($distExit -ne 0) {
  if ($distResult.Ascii -match "distributed[^\r\n]*successfully") {
    Write-Host "Note: firebase distribute exited with code $distExit after reporting success; treating the release as distributed."
  } else {
    throw "firebase appdistribution:distribute failed (exit code $distExit). Nothing was distributed."
  }
}
Write-Host "Done. Release sent to group '$Groups'. Testers in that group get the email / in-app update."
