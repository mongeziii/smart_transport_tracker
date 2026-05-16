@echo off
setlocal EnableDelayedExpansion

set "SDK=%LOCALAPPDATA%\Android\Sdk"
set "SM=%SDK%\cmdline-tools\latest\bin\sdkmanager.bat"
if not exist "%SM%" set "SM=%SDK%\cmdline-tools\bin\sdkmanager.bat"
if not exist "%SM%" (
  echo [ERROR] sdkmanager not found. Install "Android SDK Command-line Tools" in Android Studio:
  echo   Settings -^> Languages ^& Frameworks -^> Android SDK -^> SDK Tools
  exit /b 1
)

REM sdkmanager validates JAVA_HOME: it must contain bin\java.exe (a "jbr" folder alone is not enough).
set "JAVA_HOME_RESOLVED="
set "JAVA_HOME_BAD=%JAVA_HOME%"

if defined JAVA_HOME (
  if exist "!JAVA_HOME!\bin\java.exe" set "JAVA_HOME_RESOLVED=!JAVA_HOME!"
)
if not defined JAVA_HOME_RESOLVED (
  if exist "%ProgramFiles%\Android\Android Studio\jbr\bin\java.exe" set "JAVA_HOME_RESOLVED=%ProgramFiles%\Android\Android Studio\jbr"
)
if not defined JAVA_HOME_RESOLVED (
  if exist "%ProgramFiles(x86)%\Android\Android Studio\jbr\bin\java.exe" set "JAVA_HOME_RESOLVED=%ProgramFiles(x86)%\Android\Android Studio\jbr"
)
if not defined JAVA_HOME_RESOLVED (
  if exist "%LOCALAPPDATA%\Programs\Android Studio\jbr\bin\java.exe" set "JAVA_HOME_RESOLVED=%LOCALAPPDATA%\Programs\Android Studio\jbr"
)
if not defined JAVA_HOME_RESOLVED (
  if exist "%LOCALAPPDATA%\Programs\Android Studio Preview\jbr\bin\java.exe" set "JAVA_HOME_RESOLVED=%LOCALAPPDATA%\Programs\Android Studio Preview\jbr"
)
REM Android SDK often ships OpenJDK 17+ under openjdk\ ^(prefer over a second Studio "jbr" tree^).
if not defined JAVA_HOME_RESOLVED (
  for /d %%D in ("%ProgramFiles(x86)%\Android\openjdk\jdk-*") do (
    if exist "%%D\bin\java.exe" (
      set "JAVA_HOME_RESOLVED=%%D"
      goto :java_found
    )
  )
)
if not defined JAVA_HOME_RESOLVED (
  for /d %%D in ("%ProgramFiles%\Android\openjdk\jdk-*") do (
    if exist "%%D\bin\java.exe" (
      set "JAVA_HOME_RESOLVED=%%D"
      goto :java_found
    )
  )
)
if not defined JAVA_HOME_RESOLVED (
  if exist "%ProgramFiles%\Android\Android Studio1\jbr\bin\java.exe" set "JAVA_HOME_RESOLVED=%ProgramFiles%\Android\Android Studio1\jbr"
)

REM JetBrains Toolbox installs (versioned folder under ch-*).
if not defined JAVA_HOME_RESOLVED (
  for /d %%D in ("%LOCALAPPDATA%\JetBrains\Toolbox\apps\AndroidStudio\ch-*") do (
    for /d %%E in ("%%D\*") do (
      if exist "%%E\jbr\bin\java.exe" (
        set "JAVA_HOME_RESOLVED=%%E\jbr"
        goto :java_found
      )
    )
  )
)
:java_found

REM Common standalone JDK installs (Temurin, Microsoft Build of OpenJDK).
if not defined JAVA_HOME_RESOLVED (
  for /d %%D in ("%ProgramFiles%\Eclipse Adoptium\jdk-*") do (
    if exist "%%D\bin\java.exe" (
      set "JAVA_HOME_RESOLVED=%%D"
      goto :java_found2
    )
  )
)
:java_found2
if not defined JAVA_HOME_RESOLVED (
  for /d %%D in ("%ProgramFiles%\Microsoft\jdk-*") do (
    if exist "%%D\bin\java.exe" (
      set "JAVA_HOME_RESOLVED=%%D"
      goto :java_found3
    )
  )
)
:java_found3

if not defined JAVA_HOME_RESOLVED (
  REM Broken Studio JBR: bin\ exists but java.exe missing ^(partial install / AV / failed update^).
  if exist "%ProgramFiles%\Android\Android Studio\jbr\bin" (
    if not exist "%ProgramFiles%\Android\Android Studio\jbr\bin\java.exe" (
      echo [HINT] Android Studio JBR looks broken: "%ProgramFiles%\Android\Android Studio\jbr\bin"
      echo        exists but java.exe is missing. Repair or reinstall Android Studio, or install JDK 17+ ^(Temurin^).
      echo.
    )
  )
)
if not defined JAVA_HOME_RESOLVED (
  echo [ERROR] No usable JDK found ^(need ...\bin\java.exe^).
  echo.
  if defined JAVA_HOME_BAD (
    echo JAVA_HOME is set to:
    echo   !JAVA_HOME_BAD!
    echo but "!JAVA_HOME_BAD!\bin\java.exe" does not exist ^(reinstall Android Studio or fix JAVA_HOME^).
    echo.
  )
  echo Fix one of these:
  echo   1^) Install JDK 17+ ^(Eclipse Temurin: adoptium.net^), set JAVA_HOME to that JDK root, reopen terminal, rerun this script.
  echo   2^) Repair or reinstall Android Studio so JBR includes bin\java.exe again.
  echo   3^) If you use JetBrains Toolbox, reinstall Android Studio from there ^(JBR under ch-*^).
  exit /b 1
)

set "JAVA_HOME=!JAVA_HOME_RESOLVED!"
REM sdkmanager.bat uses %JAVA_HOME% unquoted in places; ^(x86^) in the path breaks cmd parsing. Use 8.3 short path.
for %%I in ("!JAVA_HOME!") do set "JAVA_HOME=%%~sI"
set "PATH=%JAVA_HOME%\bin;%PATH%"
echo Using JAVA_HOME: %JAVA_HOME%
echo Using SDK: %SDK%

echo Accepting licenses ^(y repeated^)...
for /L %%i in (1,1,20) do echo y| "%SM%" --licenses >nul 2>&1

echo Installing Android SDK Build-Tools 35.0.0 ^(provides aapt/aapt2^)...
"%SM%" "build-tools;35.0.0"
if errorlevel 1 (
  echo Trying 34.0.0...
  "%SM%" "build-tools;34.0.0"
)

echo.
echo Done. Verify:
dir /b "%SDK%\build-tools" 2>nul
echo.
echo Set User environment variables ^(then restart terminal^):
echo   ANDROID_HOME = %SDK%
echo   ANDROID_SDK_ROOT = %SDK%
echo   JAVA_HOME = %JAVA_HOME%
endlocal
