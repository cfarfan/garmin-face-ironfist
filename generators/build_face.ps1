# Compiles the Gauge Field face for every fenix 8 size, stamping the build time into the face's
# Customize menu ("Build" item), so the copy on the watch can be told apart from older ones.
# Usage: powershell -ExecutionPolicy Bypass -File tools\build_face.ps1 [-Key path\to\developer_key]
param(
    [string]$Key = (Join-Path $PSScriptRoot "developer_key"),
    [string[]]$Devices = @("fenix843mm", "fenix847mm", "fenix8solar47mm")
)
$ErrorActionPreference = 'Stop'
$app = Split-Path -Parent $PSScriptRoot
$face = Join-Path $app 'faces\gauge-field'
$ciq = Join-Path $env:APPDATA 'Garmin\ConnectIQ'
$sdkRel = (Get-Content (Join-Path $ciq 'current-sdk.cfg') -Raw).Trim()
$sdk = if (Test-Path $sdkRel) { $sdkRel } else { Get-ChildItem (Join-Path $ciq 'Sdks') | Select-Object -Last 1 -ExpandProperty FullName }
if (-not $env:JAVA_HOME) { $env:JAVA_HOME = "C:\Program Files\Microsoft\jdk-17.0.20.101-hotspot" }
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"

# the build stamp shown in the face's Customize menu
$stamp = Get-Date -Format 'yyyy-MM-dd HH:mm'
$xml = "<strings>`n    <!-- written by tools/build_face.ps1 -->`n    <string id=""BuildStamp"">$stamp</string>`n</strings>`n"
New-Item -ItemType Directory -Force (Join-Path $face 'resources\build') | Out-Null
[IO.File]::WriteAllText((Join-Path $face 'resources\build\build.xml'), $xml)

Push-Location $face
try {
    foreach ($d in $Devices) {
        & (Join-Path $sdk 'bin\monkeyc.bat') -o "iron-fist-$d.prg" -f monkey.jungle -y $Key -d $d
        if ($LASTEXITCODE -ne 0) { throw "monkeyc failed for $d" }
    }
    Get-ChildItem *.prg | Select-Object Name, Length, LastWriteTime
    Write-Output "Build stamp: $stamp (shown as 'Build' in the face's Customize menu)"
} finally {
    Pop-Location
}
# the source zip the simulator offers for download
& (Join-Path $PSScriptRoot 'pack_face_source.ps1')

