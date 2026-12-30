# Build from the same field map and trained model as the macro.
$ErrorActionPreference = "Stop"
Push-Location $PSScriptRoot
try {
    New-Item -ItemType Directory -Force bin | Out-Null
    & "$PSScriptRoot/Routes.ps1"
    $rows = foreach ($line in Get-Content ../lib/Map.ahk) {
        if ($line -match '"([^"]+)", \{bees: (\d+), long: ([\d.]+), wide: ([\d.]+)') {
            "$($Matches[1])|$($Matches[4])|$($Matches[3])|$($Matches[2])"
        }
    }
    if ($rows.Count -lt 17) { throw "Incomplete field list" }
    $rows | Set-Content bin/fields.txt -Encoding ascii
    & "$env:windir/Microsoft.NET/Framework64/v4.0.30319/csc.exe" /nologo /target:winexe /platform:x64 /optimize+ /unsafe /win32icon:../bee.ico /resource:bin/routes.txt,routes /resource:../lib/views.ini,views /resource:../lib/tokens.txt,model /resource:bin/fields.txt,fields /resource:../bee.ico,bee /out:bin/FunnyBeePreview.exe *.cs
    if ($LASTEXITCODE) { throw "Build failed" }
    Copy-Item ../LICENSE.md bin/
} finally { Pop-Location }
