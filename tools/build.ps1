[CmdletBinding()]
param(
    [string] $Godot,
    [switch] $SkipImport,
    [switch] $SkipLaunch
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'engine.ps1')
$engine = Resolve-FoldlightEngine $Godot
$root = Split-Path -Parent $PSScriptRoot
$work = Join-Path $root 'work'
$project = Join-Path $root 'game'
$target = Join-Path $root 'build/Foldlight'
$exe = Join-Path $target 'Foldlight.exe'
$pck = Join-Path $target 'Foldlight.pck'
$docs = Join-Path $root 'docs'
$license = Join-Path $target 'licenses'
if (Test-Path -LiteralPath (Join-Path $project 'override.cfg')) { throw 'An editor override is present. Check the recording session before exporting.' }
New-Item -ItemType Directory -Path $work,$target,$license -Force | Out-Null
if (-not $SkipImport) {
    $null=Invoke-FoldlightStep $engine @('--headless','--path',$project,'--editor','--import') (Join-Path $work 'build-import.log') '' 'resource import'
}
$exportLog = Join-Path $work 'build-export.log'
$null=Invoke-FoldlightStep $engine @('--headless','--path',$project,'--export-release','Windows Desktop',$exe) $exportLog '' 'Windows export'
if ((Get-Item -LiteralPath $pck).Length -lt 20000000 -or (Get-Item -LiteralPath $exe).Length -lt 40000000) {throw 'Unexpected export size.'}
if (Select-String -LiteralPath $exportLog -Pattern 'res://test/' -Quiet) {throw 'Test scripts must be excluded in the export preset.'}
foreach ($name in @('GODOT-LICENSE.txt','GODOT-COPYRIGHT.txt','art/NotoSansSC-LICENSE.txt','art/NotoSerifSC-LICENSE.txt')) {
    Copy-Item -LiteralPath (Join-Path $docs $name) -Destination $license -Force
}
foreach ($name in @('游玩手册.html','开始游戏.txt')) {
    Copy-Item -LiteralPath (Join-Path $docs $name) -Destination $target -Force
}
$screenDir = Join-Path $target 'screens'
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Foldlight-OpenGL.cmd') -Destination $target -Force
New-Item -ItemType Directory -Path $screenDir -Force | Out-Null
foreach ($img in (Get-ChildItem -LiteralPath (Join-Path $docs 'screens') -Filter '*.png' -File)) {
    Copy-Item -LiteralPath $img.FullName -Destination $screenDir -Force
}
if (-not $SkipLaunch) {
    . (Join-Path $PSScriptRoot 'launch_check.ps1')
    Test-FoldlightLaunch -Executable $exe -Log (Join-Path $work 'shipping.log')
    Test-FoldlightLaunch -Executable $exe -Log (Join-Path $work 'shipping-gl.log') -Compatibility
    Test-FoldlightPack -Engine $engine -Pack $pck -TestScript (Join-Path $project 'test/ui_run.gd') -Log (Join-Path $work 'packed-ui.log')
}
Get-Item -LiteralPath $exe,$pck | Select-Object Name,Length,LastWriteTime
