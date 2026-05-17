<#
.SYNOPSIS
  Verify Android SDK / adb, optional PATH fix, optional AVD + emulator, then Flutter prep.

.NOTES
  Run in PowerShell:  cd "<project>\smart_transport_tracker\scripts"
                       .\setup_android_flutter.ps1

  Your draft mixed pseudo-syntax; this is valid Windows PowerShell.
  Emulator uses the host PC network (NAT); DNS/firewall issues are environmental.

.PARAMETER SdkRoot
  Android SDK root (default: %LOCALAPPDATA%\Android\Sdk).

.PARAMETER AvdName
  Name of the AVD to create/start (default: Pixel_7a). Run: emulator -list-avds

.PARAMETER SkipEmulator
  Only verify SDK, adb, flutter_map in pubspec, flutter pub get — do not launch emulator.

.PARAMETER InstallSystemImage
  Run sdkmanager to install API 34 Google Play arm64-v8a (large download). Implies license prompts.

.PARAMETER CreateAvd
  Run avdmanager create after system image exists (use with -InstallSystemImage on first run).
#>
[CmdletBinding()]
param(
    [string] $SdkRoot = "$env:LOCALAPPDATA\Android\Sdk",
    [string] $AvdName = "Pixel_7a",
    [switch] $SkipEmulator,
    [switch] $InstallSystemImage,
    [switch] $CreateAvd
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$PlatformTools = Join-Path $SdkRoot "platform-tools"
$EmulatorExe = Join-Path $SdkRoot "emulator\emulator.exe"
$Pkg = "system-images;android-34;google_apis_playstore;arm64-v8a"

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }

function Get-CmdlineToolsBin {
    $candidates = @(
        (Join-Path $SdkRoot "cmdline-tools\latest\bin"),
        (Join-Path $SdkRoot "cmdline-tools\bin")
    )
    foreach ($c in $candidates) {
        if (Test-Path (Join-Path $c "sdkmanager.bat")) { return $c }
    }
    return $null
}

Write-Step "1) Android SDK"
if (-not (Test-Path $SdkRoot)) {
    Write-Error "Android SDK not found at: $SdkRoot`nInstall Android Studio and SDK first."
}
Write-Host "  OK: $SdkRoot" -ForegroundColor Green

Write-Step "2) platform-tools (adb)"
$adb = Join-Path $PlatformTools "adb.exe"
if (-not (Test-Path $adb)) {
    Write-Error "adb missing: $adb`nOpen Android Studio > SDK Manager > install Android SDK Platform-Tools."
}
Write-Host "  OK: $adb" -ForegroundColor Green

Write-Step "3) User PATH (platform-tools)"
$userPath = [Environment]::GetEnvironmentVariable("PATH", "User")
$needle = $PlatformTools.TrimEnd("\")
if ($userPath -notlike "*$needle*") {
    $newPath = if ([string]::IsNullOrEmpty($userPath)) { $needle } else { "$userPath;$needle" }
    [Environment]::SetEnvironmentVariable("PATH", $newPath, "User")
    $env:PATH = "$env:PATH;$needle"
    Write-Host "  Added platform-tools to User PATH. Open a NEW terminal for it to apply everywhere." -ForegroundColor Yellow
} else {
    Write-Host "  platform-tools already on User PATH" -ForegroundColor Green
}
# Ensure current session can find adb
if ($env:PATH -notlike "*$needle*") { $env:PATH = "$env:PATH;$PlatformTools" }

Write-Step "4) adb version"
& $adb version
if ($LASTEXITCODE -ne 0) { Write-Error "adb failed." }

Write-Step "5) flutter_map in pubspec"
$pubspec = Join-Path $ProjectRoot "pubspec.yaml"
if (-not (Test-Path $pubspec)) { Write-Error "pubspec.yaml not found at $pubspec" }
$content = Get-Content $pubspec -Raw
if ($content -match "flutter_map:") {
    Write-Host "  flutter_map already listed" -ForegroundColor Green
} else {
    Write-Warning "  flutter_map not found in pubspec — add it manually or run: flutter pub add flutter_map latlong2"
}

Write-Step "6) Flutter (project: $ProjectRoot)"
Push-Location $ProjectRoot
try {
    flutter --version
    flutter clean
    flutter pub get
    flutter doctor -v
} finally {
    Pop-Location
}

if ($SkipEmulator) {
    Write-Step "Done (emulator skipped)"
    exit 0
}

$bin = Get-CmdlineToolsBin
if (-not $bin) {
    Write-Warning "cmdline-tools not found under SDK. Install via Android Studio: SDK Tools > Android SDK Command-line Tools."
    Write-Host "You can still start an AVD from Device Manager and run:  flutter run" -ForegroundColor Yellow
    exit 0
}

$sdkmanager = Join-Path $bin "sdkmanager.bat"
$avdmanager = Join-Path $bin "avdmanager.bat"

if ($InstallSystemImage) {
    Write-Step "7a) sdkmanager — install system image (download + licenses)"
    Write-Host "  Package: $Pkg" -ForegroundColor Gray
    # Pipe yes for non-interactive license accepts (may still prompt in some setups)
    cmd /c "echo y | `"$sdkmanager`" --licenses >nul 2>&1"
    & $sdkmanager $Pkg
    if ($LASTEXITCODE -ne 0) { Write-Error "sdkmanager failed." }
}

if ($CreateAvd) {
    Write-Step "7b) avdmanager — create AVD $AvdName"
    if (-not (Test-Path $avdmanager)) { Write-Error "avdmanager.bat not found: $avdmanager" }
    $avdList = & (Join-Path $SdkRoot "emulator\emulator.exe") -list-avds 2>$null
    if ($avdList -contains $AvdName) {
        Write-Host "  AVD '$AvdName' already exists — skipping create." -ForegroundColor Yellow
    } else {
        # "no" answers custom hardware profile prompt when using cmd pipe
        cmd /c "echo no | `"$avdmanager`" create avd -n `"$AvdName`" -k `"$Pkg`" --device pixel_7a"
        if ($LASTEXITCODE -ne 0) {
            Write-Warning "avdmanager create failed (install system image first: -InstallSystemImage)."
        }
    }
}

if (-not (Test-Path $EmulatorExe)) {
    Write-Error "emulator.exe not found: $EmulatorExe"
}

Write-Step "8) Start emulator (non-blocking)"
$existing = & $adb devices 2>$null | Select-String "emulator-\d+\s+device"
if ($existing) {
    Write-Host "  Device already online: $existing" -ForegroundColor Green
} else {
    Write-Host "  Launching $EmulatorExe -avd $AvdName ..." -ForegroundColor Gray
    Start-Process -FilePath $EmulatorExe -ArgumentList @("-avd", $AvdName, "-dns-server", "8.8.8.8,8.8.4.4") -WindowStyle Normal
    Write-Host "  Wait 60–120s for boot, then:  adb devices" -ForegroundColor Yellow
    $deadline = (Get-Date).AddMinutes(4)
    do {
        Start-Sleep -Seconds 5
        $boot = & $adb shell getprop sys.boot_completed 2>$null
        if ($boot -eq "1") { break }
    } while ((Get-Date) -lt $deadline)
    & $adb devices
}

Write-Step "9) flutter run (when a device is listed)"
Write-Host "  From project folder:  cd `"$ProjectRoot`"`n  flutter run" -ForegroundColor Green
Write-Host "`nOptional first-time AVD setup (one line each in elevated/normal shell as needed):" -ForegroundColor DarkGray
Write-Host "  .\setup_android_flutter.ps1 -InstallSystemImage -CreateAvd" -ForegroundColor DarkGray
Write-Host "`nEnvironment check finished." -ForegroundColor Cyan
