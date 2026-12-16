@echo off
setlocal
echo ===================================================
echo   IRON FIST - Garmin Connect IQ Simulator Launcher
echo ===================================================

set "JAVA_HOME=C:\Program Files\Microsoft\jdk-17.0.20.101-hotspot"
set "PATH=%JAVA_HOME%\bin;%PATH%"
set "SDK_BIN=C:\Users\camil\AppData\Roaming\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-9.3.0-2026-10-20-95888f262\bin"
set "PROJECT_DIR=%~dp0"

set "DEVICE=%~1"
if "%DEVICE%"=="" set "DEVICE=fenix843mm"

set "PRG_PATH=%PROJECT_DIR%build\ironfist_%DEVICE%.prg"

echo [1/3] Building watch face for %DEVICE%...
call "%PROJECT_DIR%build_prg.bat" %DEVICE%
if %ERRORLEVEL% neq 0 (
    echo [ERROR] Build failed.
    exit /b %ERRORLEVEL%
)

echo [2/3] Checking Garmin Connect IQ Simulator...
tasklist /FI "IMAGENAME eq simulator.exe" 2>NUL | find /I /N "simulator.exe" >NUL
if %ERRORLEVEL% neq 0 (
    echo Starting simulator.exe...
    start "" "%SDK_BIN%\simulator.exe"
    echo Waiting for simulator to initialize...
    ping 127.0.0.1 -n 5 >nul
) else (
    echo Simulator is already running.
)

echo [3/3] Loading %DEVICE% onto simulator...
call "%SDK_BIN%\monkeydo.bat" "%PRG_PATH%" %DEVICE%

echo.
echo Watch face loaded in official Garmin simulator!
