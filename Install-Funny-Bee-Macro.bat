<# :
@echo off
title Funny Bee Macro
set "SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Invoke-Expression ([IO.File]::ReadAllText($env:SELF))"
if errorlevel 1 pause
exit /b
#>
# Funny Bee Macro installer. Puts everything in one folder, adds a desktop shortcut and starts it.
# No admin rights needed. To remove it, delete the folder and the shortcut.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$repo   = 'https://github.com/noahkcarmstrong-ops/FunnyBeeMacro/archive/refs/heads/main.zip'
$ahk    = 'https://github.com/AutoHotkey/AutoHotkey/releases/download/v2.0.36/AutoHotkey_2.0.36.zip'
$ahkSum = '1ee596f7ea09bef288de4576148b870ffc4a87927450efb0756e253d73fb545f'
$home1  = Join-Path $env:LOCALAPPDATA 'FunnyBeeMacro'
$temp   = Join-Path ([IO.Path]::GetTempPath()) ('fbm' + [Guid]::NewGuid().ToString('N'))
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    New-Item -ItemType Directory -Force $temp, $home1, (Join-Path $home1 'app') | Out-Null
    $web = New-Object Net.WebClient
    Write-Host ''
    Write-Host '  Funny Bee Macro' -ForegroundColor Yellow
    Write-Host '  Downloading...'
    $web.DownloadFile($repo, (Join-Path $temp 'macro.zip'))
    [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $temp 'macro.zip'), (Join-Path $temp 'macro'))
    $src = (Get-ChildItem (Join-Path $temp 'macro') -Directory | Select-Object -First 1).FullName
    $exe = Join-Path $home1 'app\AutoHotkey64.exe'.Replace('\', [IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path $exe)) {
        Write-Host '  Getting AutoHotkey (the official one)...'
        $zip = Join-Path $temp 'ahk.zip'
        $web.DownloadFile($ahk, $zip)
        if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $ahkSum) { throw 'AutoHotkey did not download correctly. Please run this again.' }
        $z = [IO.Compression.ZipFile]::OpenRead($zip)
        foreach ($e in $z.Entries) {
            if ($e.FullName -eq 'AutoHotkey64.exe' -or $e.FullName -eq 'license.txt') {
                [IO.Compression.ZipFileExtensions]::ExtractToFile($e, (Join-Path (Join-Path $home1 'app') $e.Name), $true)
            }
        }
        $z.Dispose()
    }
    # every file has to match the published list. Settings from before stay as they are
    foreach ($line in (Get-Content (Join-Path $src 'latest.txt') | Select-Object -Skip 1)) {
        if (-not $line) { continue }
        $sum, $file = $line -split ' ', 2
        $from = Join-Path $src $file; $to = Join-Path $home1 $file
        if ((Get-FileHash $from -Algorithm SHA256).Hash -ne $sum) { throw "$file did not download correctly. Please run this again." }
        New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null
        Copy-Item $from $to -Force
    }
    Copy-Item (Join-Path $src 'bee.ico') $home1 -Force
    $script = Join-Path $home1 'FunnyBeeMacro.ahk'
    $link = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Funny Bee Macro.lnk'))
    $link.TargetPath = $exe
    $link.Arguments = '"' + $script + '"'
    $link.WorkingDirectory = $home1
    $link.IconLocation = Join-Path $home1 'bee.ico'
    $link.Save()
    Start-Process $exe -ArgumentList ('"' + $script + '"') -WorkingDirectory $home1
    Write-Host '  Done! It is open now, and there is a shortcut on your desktop.' -ForegroundColor Green
    Start-Sleep 3
} catch {
    Write-Host ''
    Write-Host ('  That did not work: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host '  Check your internet and run it again.'
    exit 1
} finally {
    if (Test-Path $temp) { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
}
