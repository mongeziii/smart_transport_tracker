<#
.SYNOPSIS
  Applies common Android emulator DNS / captive-portal / connectivity fixes via adb.

.USAGE
  Start your emulator (wait until home screen), then:
    cd scripts
    .\emulator_network_fix.ps1

  If you get "not digitally signed" / execution policy errors, either:
    powershell -ExecutionPolicy Bypass -File .\emulator_network_fix.ps1
  or run the same steps without PowerShell:
    emulator_network_fix.cmd

  If Google / Chrome still says "problem communicating with Google servers",
  use Device Manager -> Cold Boot Now or Wipe Data; on the host PC disable VPN.
#>
$ErrorActionPreference = "Continue"
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
if (-not (Test-Path $adb)) {
    Write-Error "adb not found: $adb"
    exit 1
}

Write-Host "Waiting for a device (start emulator first)..." -ForegroundColor Cyan
& $adb wait-for-device
Start-Sleep -Seconds 2

Write-Host "Turning off airplane mode (if supported)..." -ForegroundColor Cyan
& $adb shell settings put global airplane_mode_on 0 2>$null
& $adb shell cmd connectivity airplane-mode disable 2>$null

Write-Host "Disabling Private DNS (often breaks lookups on emulators)..." -ForegroundColor Cyan
& $adb shell settings put global private_dns_mode off
& $adb shell settings put global private_dns_specifier ""

Write-Host "Relaxing captive portal checks (reduces false 'no network')..." -ForegroundColor Cyan
# 0 = do not use captive portal detection in a strict way (varies by API)
& $adb shell settings put global captive_portal_mode 0 2>$null

Write-Host "Enabling Wi-Fi / mobile data toggles (best-effort)..." -ForegroundColor Cyan
& $adb shell svc wifi enable 2>$null
& $adb shell svc data enable 2>$null

Write-Host "Flushing emulator DNS cache (best-effort)..." -ForegroundColor Cyan
& $adb shell "ndc resolver clearnetdns wlan0 2>/dev/null || true"

Write-Host "`nDone. Next steps:" -ForegroundColor Green
Write-Host "  1) In the emulator open Chrome -> https://www.google.com" -ForegroundColor White
Write-Host "  2) If Play / Google still errors: Android Studio -> Device Manager -> Cold Boot Now" -ForegroundColor White
Write-Host "  3) Host PC: turn VPN off; confirm Edge/Chrome on Windows opens google.com" -ForegroundColor White
Write-Host "  4) Open Play Store and update 'Google Play system update' / Play services if offered" -ForegroundColor White
