@echo off
setlocal
set "ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
if not exist "%ADB%" (
  echo adb not found: %ADB%
  exit /b 1
)

echo Waiting for device...
"%ADB%" wait-for-device
timeout /t 2 /nobreak >nul

echo Airplane mode off ^(best-effort^)...
"%ADB%" shell settings put global airplane_mode_on 0 2>nul
"%ADB%" shell cmd connectivity airplane-mode disable 2>nul

echo Private DNS off...
"%ADB%" shell settings put global private_dns_mode off
"%ADB%" shell settings put global private_dns_specifier ""

echo Captive portal relaxed...
"%ADB%" shell settings put global captive_portal_mode 0 2>nul

echo Wi-Fi / data on ^(best-effort^)...
"%ADB%" shell svc wifi enable 2>nul
"%ADB%" shell svc data enable 2>nul

echo DNS flush ^(best-effort^)...
"%ADB%" shell "ndc resolver clearnetdns wlan0 2>/dev/null || true" 2>nul

echo.
echo Done. Next: Chrome in emulator -^> https://www.google.com
echo If still broken: Device Manager -^> Cold Boot Now or Wipe Data; turn off VPN on PC.
endlocal
