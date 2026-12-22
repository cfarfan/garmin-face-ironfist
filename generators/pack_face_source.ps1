# Packs the Iron Fist face's source into faces\gauge-field-source.zip: everything needed to
# build it (manifest, jungle, source, resources, fonts) plus the generators that made its art,
# fonts and tables. Build outputs (.prg, gen, mir folders, settings json) are left out. The
# simulator embeds the zip and offers it with its "Source" button.
# Usage: powershell -ExecutionPolicy Bypass -File tools\pack_face_source.ps1
$ErrorActionPreference = 'Stop'
$app = Split-Path -Parent $PSScriptRoot
$face = Join-Path $app 'faces\gauge-field'
$zip = Join-Path $app 'faces\gauge-field-source.zip'
$stage = Join-Path ([IO.Path]::GetTempPath()) ("gauge-field-source-" + [Guid]::NewGuid().ToString('N'))
$root = Join-Path $stage 'iron-fist'
New-Item -ItemType Directory -Force $root | Out-Null
try {
    foreach ($f in @('manifest.xml', 'monkey.jungle', 'README.md')) {
        Copy-Item (Join-Path $face $f) $root
    }
    foreach ($d in @('source', 'resources', 'fonts-src')) {
        Copy-Item (Join-Path $face $d) (Join-Path $root $d) -Recurse
    }
    Get-ChildItem $face -Directory -Filter 'resources-*' | ForEach-Object {
        Copy-Item $_.FullName (Join-Path $root $_.Name) -Recurse
    }
    # the AMOLED watch-face guide (a skill: SKILL.md and its references)
    $docs = Join-Path $app 'docs\skills'
    if (Test-Path $docs) { Copy-Item $docs (Join-Path $root 'docs') -Recurse }
    $gen = Join-Path $root 'generators'
    New-Item -ItemType Directory -Force $gen | Out-Null
    foreach ($f in @('tools\make_gauge_field_svgs.js', 'tools\build_face.ps1', 'tools\pack_face_source.ps1',
                     'examples\make_bmfont.rs', 'examples\make_time_digits.rs', 'examples\make_week_marks.rs',
                     'examples\make_sec_segments.rs')) {
        $p = Join-Path $app $f
        if (Test-Path $p) { Copy-Item $p $gen }
    }
    # the shared build script points at a key next to it, not at this computer's key
    $bf = Join-Path $gen 'build_face.ps1'
    (Get-Content $bf -Raw) -replace '\[string\]\$Key = "[^"]*"', '[string]$Key = (Join-Path $PSScriptRoot "developer_key")' |
        Set-Content $bf -Encoding utf8
    if (Test-Path $zip) { Remove-Item $zip -Force }
    # entries with forward slashes, so the zip opens the same on Windows, macOS and Linux
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::Open($zip, [IO.Compression.ZipArchiveMode]::Create)
    try {
        Get-ChildItem $stage -Recurse -File | ForEach-Object {
            $rel = $_.FullName.Substring($stage.Length).TrimStart('\', '/').Replace('\', '/')
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $_.FullName, $rel, [IO.Compression.CompressionLevel]::Optimal) | Out-Null
        }
    } finally {
        $archive.Dispose()
    }
    $size = (Get-Item $zip).Length
    Write-Output ("Source: {0} ({1:N0} KB)" -f $zip, ($size / 1KB))
} finally {
    Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue
}
