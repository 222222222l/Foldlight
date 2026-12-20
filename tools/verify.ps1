[CmdletBinding()]
param(
    [string] $Godot,
    [switch] $Year,
    [switch] $Graphics,
    [switch] $SeedSweep,
    [switch] $RouteSweep,
    [switch] $Compatibility,
    [switch] $Soak,
    [switch] $SkipImport
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'engine.ps1')
$exe = Resolve-FoldlightEngine $Godot
$base = Split-Path -Parent $PSScriptRoot
$game = Join-Path $base 'game'
$work = Join-Path $base 'work'
$logRoot = Join-Path $work 'verification'
New-Item -ItemType Directory -Path $logRoot -Force | Out-Null
$ver = (& $exe --version | Select-Object -First 1)
Write-Host "Godot $ver"
$results = [Collections.Generic.List[Object]]::new()
function Invoke-FoldlightTest {
    param(
        [string] $Name, [string] $Text, [string] $Run = '',
        [string[]] $Extra = @(), [switch] $Graphical, [switch] $OpenGL, [int] $Frames = 2
    )
    if (-not $Run) { $Run=$Name }
    $log = Join-Path $logRoot ($Run+'.log')
    $flags = @('--path',$game)
    if ($Graphical) { $flags += @('--resolution','1440x810') } else { $flags += '--headless' }
    if ($OpenGL) { $flags += @('--rendering-method','gl_compatibility','--rendering-driver','opengl3') }
    $flags += @('--quit-after',[string] $Frames,'--script',("res://test/{0}.gd" -f $Name))
    if ($Extra.Count) { $flags += '--'; $flags += $Extra }
    $time = Invoke-FoldlightStep $exe $flags $log $Text $Run
    $details = Get-Content -LiteralPath $log -Encoding utf8 | Where-Object { $_ -match $Text } | Select-Object -Last 1
    $results.Add([ordered]@{test=$Run; seconds=$time; result='PASS'; output=$details.Substring(0,[Math]::Min(182,$details.Length))})
}
if (-not $SkipImport) {
    $importLog = Join-Path $logRoot 'import.log'
    $null = Invoke-FoldlightStep $exe @('--headless','--path',$game,'--editor','--import') $importLog '' 'resource import'
}
Invoke-FoldlightTest book_check 'FOLDLIGHT:'
Invoke-FoldlightTest catalog 'CATALOG .* plans .* dishes'
Invoke-FoldlightTest land_check 'underworld '
Invoke-FoldlightTest workshop_check 'PASS \|'
Invoke-FoldlightTest trail 'PASS first loop'
Invoke-FoldlightTest survival 'PASS \|'
Invoke-FoldlightTest storage 'STORAGE CHECKS .* errors=0'
Invoke-FoldlightTest ground 'GROUND checks=.* errors=0'
Invoke-FoldlightTest directions 'DIRECTIONS checks=.* errors=0'
if ($Soak) {
    Invoke-FoldlightTest soak 'SOAK cycles=24 .* errors=0' -Frames 19000 -Graphical
}
Invoke-FoldlightTest homestead 'HOMESTEAD .*failed=false'
Invoke-FoldlightTest pasture 'PASTURE CHECKS .* errors=0'
Invoke-FoldlightTest talents 'TALENT CHECKS .* errors=0'
Invoke-FoldlightTest community 'COMMUNITY .*failed=false'
Invoke-FoldlightTest post 'POST CHECKS .*failed=(false|0)'
Invoke-FoldlightTest encounter 'ENCOUNTERS .* 0 errors'
Invoke-FoldlightTest path_grid 'NAV GRID CHECK .*mismatched=0'
Invoke-FoldlightTest approaches 'CROSSINGS .*blocked=0'
Invoke-FoldlightTest paths 'AUTOWALK .*blocked=0'
Invoke-FoldlightTest expedition 'EXPEDITION .*failed=false'
Invoke-FoldlightTest journeys 'JOURNEYS .*failed=false'
Invoke-FoldlightTest marine 'TIDE CHECKS .* errors=0'
if ($SeedSweep) {
    foreach ($number in @(1,22,97,8832,133792,202612,7456789,999999999)) {
        Invoke-FoldlightTest journeys 'JOURNEYS .*failed=false' -Run "journeys-$number" -Extra @([string]$number)
    }
}
if ($Year) {
    Invoke-FoldlightTest expedition 'EXPEDITION .*failed=false' -Run 'year' -Extra @('2026','year')
}
if ($RouteSweep) {
    foreach ($number in @(1,22,97,8832,133792,202612,7456789,999999999,31415,1103,888,17,16801,888888,220187,72,300000,56210,7654321,321,202619,202620,202621)) {
        Invoke-FoldlightTest expedition 'EXPEDITION .*failed=false' -Run "route-$number" -Extra @([string]$number)
    }
}
Invoke-FoldlightTest listen 'AUDIO CHECKS .*failed false' -Frames 2400
Invoke-FoldlightTest exit 'EXPLICIT EXIT CHECK' -Frames 1800
if ($Compatibility) {
    Invoke-FoldlightTest ui_run 'INPUT CHECKS .*failed false' -Run 'alternate_ui' -Graphical -OpenGL -Frames 1200
    Invoke-FoldlightTest tides_run 'ISLANDS UI .*failed false' -Run 'alternate_islands' -Graphical -OpenGL -Frames 1200
    Invoke-FoldlightTest directions_run 'DIRECTIONS UI .*failed false' -Run 'alternate_directions' -Graphical -OpenGL -Frames 1200
}
if ($Graphics) {
    $uiTests=[ordered]@{
        ui_run='INPUT CHECKS'
        ground_run='GROUND UI'
        directions_run='DIRECTIONS UI'
        orders_run='ORDERS UI'
        pasture_run='PASTURE UI'
        talents_run='TRAVELER UI'
        options_run='OPTIONS UI'
        village_run='VILLAGE UI'
        kitchen_run='KITCHEN UI'
        post_run='POST UI'
        letters_run='LETTERS UI'
        tides_run='ISLANDS UI'
        resolutions='RESIZE CHECKS'
        hinges='HINGES'
    }
    foreach ($test in $uiTests.Keys) {
        Invoke-FoldlightTest $test ($uiTests[$test]+' .*failed false') -Graphical -Frames 1200
    }
    Invoke-FoldlightTest benchmark 'RENDER CHECK failures=0' -Frames 4200 -Graphical
}
$report=[ordered]@{
    engine=$ver
    full_year=[bool]$Year
    additional_seeds=[bool]$SeedSweep
    additional_routes=[bool]$RouteSweep
    graphics=[bool]$Graphics
    compatibility=[bool]$Compatibility
    soak=[bool]$Soak
    results=$results
}
$report | ConvertTo-Json -Depth 5 | Set-Content -Path (Join-Path $logRoot 'summary.json') -Encoding utf8
Write-Host "All $($results.Count) tests passed. Evidence in $logRoot"
