# Compile Map.ahk literals as data. Nothing from the map is executed.
$ErrorActionPreference = 'Stop'
$map = Get-Content (Join-Path $PSScriptRoot '../lib/Map.ahk') -Raw
function Read-RouteList([string]$body) {
    $items = [regex]::Matches($body, '"([^"]+)"')
    if (!$items.Count -or ($body -replace '"[^"]+"','' -replace '[,\s]','')) {
        throw "Unexpected path in Map.ahk: $body"
    }
    foreach ($item in $items) { $item.Groups[1].Value }
}
$prefixes = @{}
foreach ($match in [regex]::Matches($map, '(?m)^global (LANE|CLIFF) := \[([^\]]*)\]')) {
    $prefixes[$match.Groups[1].Value] = @(Read-RouteList $match.Groups[2].Value)
}
$rows = @{}
foreach ($item in [regex]::Matches($map, '"([^"]+)",\s*\{bees:\s*\d+,\s*long:\s*[\d.]+,\s*wide:\s*[\d.]+,\s*path:\s*(?:Join\((\w+),\s*)?\[([^\]]*)\]\)?\}')) {
    $field = $item.Groups[1].Value
    $prefix = $item.Groups[2].Value
    $steps = @(Read-RouteList $item.Groups[3].Value)
    if ($prefix) {
        if (!$prefixes.ContainsKey($prefix)) { throw "Unknown route prefix $prefix" }
        $steps = $prefixes[$prefix] + $steps
    }
    $rows.Add("walk|$field",($steps -join ';'))
}
foreach ($kind in 'HOMES','FLIGHTS') {
    $mode = if ($kind -eq 'HOMES') { 'home' } else { 'fly' }
    $block = [regex]::Match($map, "(?ms)^global $kind := Map\((.*?)^\)").Groups[1].Value
    foreach ($item in [regex]::Matches($block, '"([^"]+)",\s*\[([^\]]*)\]')) {
        $field = $item.Groups[1].Value
        if (!$rows.ContainsKey("walk|$field")) { throw "No walk for $field" }
        $rows.Add("$mode|$field",((Read-RouteList $item.Groups[2].Value) -join ';'))
    }
}
foreach ($mode in 'walk','home','fly') {
    $expected = if ($mode -eq 'fly') { 12 } else { 17 }
    if (@($rows.Keys -like "$mode|*").Count -ne $expected) { throw "Unexpected count for $mode routes" }
}
$bin = Join-Path $PSScriptRoot 'bin'
New-Item -ItemType Directory -Force $bin | Out-Null
$rows.Keys | Sort-Object | ForEach-Object { "$_|$($rows[$_])" } | Set-Content (Join-Path $bin 'routes.txt') -Encoding ascii
