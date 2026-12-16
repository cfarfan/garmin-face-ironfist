@echo off
setlocal
if defined JAVA_HOME set "PATH=%JAVA_HOME%\bin;%PATH%"
if not defined SDK_BIN (
    if exist "%APPDATA%\Garmin\ConnectIQ\current-sdk.cfg" (
        set /p SDK_ROOT=<"%APPDATA%\Garmin\ConnectIQ\current-sdk.cfg"
    )
)
if not defined SDK_BIN if defined SDK_ROOT set "SDK_BIN=%SDK_ROOT%\bin"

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
