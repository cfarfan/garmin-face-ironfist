@echo off
setlocal
set "JAVA_HOME=C:\Program Files\Microsoft\jdk-17.0.20.101-hotspot"
set "PATH=%JAVA_HOME%\bin;%PATH%"
set "SDK_BIN=C:\Users\camil\AppData\Roaming\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-9.3.0-2026-10-20-95888f262\bin"

set "DEVICE=%~1"
if "%DEVICE%"=="" set "DEVICE=fenix843mm"

if not exist "build" mkdir "build"

echo [BUILDING] Compiling Iron Fist for %DEVICE%...
call "%SDK_BIN%\monkeyc.bat" -o "build\ironfist_%DEVICE%.prg" -f monkey.jungle -y developer_key -d %DEVICE%
if %ERRORLEVEL% equ 0 (
    copy /Y "build\ironfist_%DEVICE%.prg" "ironfist.prg" >nul
    echo [BUILD SUCCESS] PRG created at build\ironfist_%DEVICE%.prg and ironfist.prg
) else (
    echo [BUILD FAILED] monkeyc returned error code %ERRORLEVEL%
    exit /b %ERRORLEVEL%
)
