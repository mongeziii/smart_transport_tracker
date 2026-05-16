@echo off
setlocal
set "EMU=%LOCALAPPDATA%\Android\Sdk\emulator\emulator.exe"
if not exist "%EMU%" (
  echo [ERROR] Emulator not found:
  echo   %EMU%
  echo Install Android Emulator from Android Studio -^> SDK Manager -^> SDK Tools.
  exit /b 1
)

echo Available AVDs:
"%EMU%" -list-avds
echo.

set "AVD=%~1"
if "%AVD%"=="" set "AVD=Pixel_7a"

echo Starting: %AVD%  (Google DNS 8.8.8.8 / 8.8.4.4 — helps "can't reach server" on some AVDs^)
echo Tip: If Google still errors, close emulator then run (PowerShell: .\start_emulator.cmd^)
echo      then after boot: .\emulator_network_fix.cmd   (cmd.exe: drop the .\^)
echo      Or: flutter run -d chrome   (uses PC network^)
echo.
"%EMU%" -avd %AVD% -dns-server 8.8.8.8,8.8.4.4
endlocal
