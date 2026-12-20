[CmdletBinding()]
param(
    [string] $Godot,
    [switch] $SkipImport,
    [switch] $Audit,
    [ValidateSet('All','FirstNight','Century','Camp')] [string] $Section='All'
)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'engine.ps1')
$engine=Resolve-FoldlightEngine $Godot
$root=Split-Path -Parent $PSScriptRoot
$game=Join-Path $root 'game'
$work=Join-Path $root 'work'
$folder=Join-Path $work 'longplay'
$null=New-Item -ItemType Directory -Path $folder -Force
if (-not $SkipImport) {
    $null=Invoke-FoldlightStep $engine @('--headless','--path',$game,'--editor','--import') (Join-Path $folder 'import.log') '' 'resource import'
}
$common=@('--headless','--path',$game,'--quit-after','3','--script')
if ($Section -in @('All','FirstNight')) {
    $log=Join-Path $folder 'openings.log'
    $null=Invoke-FoldlightStep $engine ($common+@('res://test/first_night.gd')) $log 'FIRST NIGHT routes=48 .* errors=0' '12 heroes, four seasons'
    Get-Content -LiteralPath $log -Tail 1
    $trials=[IO.File]::ReadAllText((Join-Path $work 'first-night.json')) | ConvertFrom-Json
    if ($trials.passes -ne 48 -or $trials.failed -or $trials.samples.Count -ne 48) {throw 'Incomplete opening results.'}
    if (($trials.samples.seed | Sort-Object -Unique).Count -ne 48 -or ($trials.samples.hero | Sort-Object -Unique).Count -ne 12 -or ($trials.samples.season | Sort-Object -Unique).Count -ne 4) {throw 'The opening sample is incomplete.'}
    foreach ($person in ($trials.samples|Group-Object hero)) {
        if (($person.Group.season| Sort-Object -Unique).Count -ne 4) {throw 'Missing starting season for one hero.'}
    }
}
if ($Section -in @('All','Century')) {
    $log=Join-Path $folder 'century.log'
    $null=Invoke-FoldlightStep $engine ($common+@('res://test/expedition.gd','--','2026','hundred')) $log 'EXPEDITION seed=2026 .*failed=false' '100 days'
    Get-Content -LiteralPath $log -Tail 3
    if (-not (Select-String -LiteralPath $log -Pattern 'LONG RUN day=101 .+ deaths=0' -Quiet)) {throw 'Missing postgame checkpoint.'}
    if ((Select-String -LiteralPath $log -Pattern '^RECOVERY day=').Count -ne 12) {throw 'Expected twelve additional seasonal reloads.'}
}
if ($Audit -or $Section -eq 'Camp') {
    $campLog=Join-Path $folder 'camp.log'
    $null=Invoke-FoldlightStep $engine @('--path',$game,'--resolution','1440x810','--script','res://test/late_camp.gd','--quit-after','760') $campLog 'CAMP AUDIT day=101' 'hundred-day camp'
    $report=[IO.File]::ReadAllText($campLog)
    if ($report -notmatch 'PILE CHECK .* conserved=true' -or $report -notmatch 'FIELD HIT TEST 3/3') {throw 'Camp contents or hit test failed.'}
    Get-Content -LiteralPath $campLog -Tail 4
}
Write-Host "Longplay checks passed. Evidence in $folder"
