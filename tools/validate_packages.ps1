[CmdletBinding()]
param(
    [string] $Godot,
    [switch] $Rebuild,
    [switch] $Graphics
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'engine.ps1')
. (Join-Path $PSScriptRoot 'launch_check.ps1')
$engine = Resolve-FoldlightEngine $Godot
$root = Split-Path -Parent $PSScriptRoot
$build = Join-Path $root 'build'
$work = Join-Path $root 'work'
$check = Join-Path $work ('clean-折野 ' + [Guid]::NewGuid().ToString('N').Substring(0,9))
$null = New-Item -ItemType Directory -Path $check
$manifest = @{}
foreach ($line in Get-Content -LiteralPath (Join-Path $build 'SHA256SUMS.txt')) {
    if ($line -notmatch '^([0-9a-f]{64})  ([^\\:]+)$') { throw 'Invalid SHA256SUMS line.' }
    $name=$Matches[2]
    $hash=$Matches[1]
    if ($name -notin @('Foldlight-Windows-x64.zip','Foldlight-Godot-source.zip','Foldlight-gameplay.mp4','Foldlight/Foldlight.exe','Foldlight/Foldlight.pck')) { throw "Unknown file $name in manifest." }
    if ($manifest.ContainsKey($name) -or (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $build $name)).Hash -ne $hash) { throw "Problem with $name in SHA256SUMS." }
    $manifest[$name]=$hash
}
foreach ($required in @('Foldlight-Windows-x64.zip','Foldlight-Godot-source.zip','Foldlight/Foldlight.exe','Foldlight/Foldlight.pck')) {
    if (-not $manifest.ContainsKey($required)) {throw "Missing checksum $required."}
}
Write-Host "PASS   Validated $($manifest.Count) checksums."
foreach ($archive in @('Foldlight-Windows-x64.zip','Foldlight-Godot-source.zip')) {
    [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $build $archive),$check)
    Write-Host "PASS   Extracted $archive"
}
foreach ($file in @('Foldlight/Foldlight.exe','Foldlight/Foldlight.pck')) {
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $check $file)).Hash -ne $manifest[$file]) { throw "$file changed after extraction." }
}
$dist=Join-Path $check 'Foldlight'
$source=Join-Path $check 'Foldlight-source'
$exe=Join-Path $dist 'Foldlight.exe'
foreach ($name in @('Foldlight-OpenGL.cmd','开始游戏.txt','游玩手册.html','licenses/GODOT-LICENSE.txt','licenses/GODOT-COPYRIGHT.txt','licenses/NotoSerifSC-LICENSE.txt','licenses/NotoSansSC-LICENSE.txt')) {
    if (-not (Test-Path -LiteralPath (Join-Path $dist $name) -PathType Leaf)) { throw "Missing document $name." }
}
$book = [IO.File]::ReadAllText((Join-Path $dist '游玩手册.html'))
$images = [Regex]::Matches($book,'src="(screens/[^"]+\.png)"')
if ($images.Count -lt 8) {throw 'Fewer than eight manual images.'}
foreach ($m in $images) {
    if (-not (Test-Path -LiteralPath (Join-Path $dist $m.Groups[1].Value) -PathType Leaf)) { throw "Missing illustration $m." }
}
Write-Host "PASS   $($images.Count) manual images resolved in extracted folder."
$extras = @{
    'tools/Foldlight-OpenGL.cmd' = 'Foldlight-OpenGL.cmd'
    'docs/开始游戏.txt' = '开始游戏.txt'
    'docs/游玩手册.html' = '游玩手册.html'
    'docs/GODOT-LICENSE.txt' = 'licenses/GODOT-LICENSE.txt'
    'docs/GODOT-COPYRIGHT.txt' = 'licenses/GODOT-COPYRIGHT.txt'
    'docs/art/NotoSerifSC-LICENSE.txt' = 'licenses/NotoSerifSC-LICENSE.txt'
    'docs/art/NotoSansSC-LICENSE.txt' = 'licenses/NotoSansSC-LICENSE.txt'
}
foreach ($img in (Get-ChildItem -LiteralPath (Join-Path $source 'docs/screens') -Filter '*.png' -File)) {
    $extras["docs/screens/$($img.Name)"]="screens/$($img.Name)"
}
foreach ($file in $extras.Keys) {
    $original = Get-FileHash -LiteralPath (Join-Path $source $file)
    $packaged = Get-FileHash -LiteralPath (Join-Path $dist $extras[$file])
    if ($original.Hash -ne $packaged.Hash) { throw "Source and game disagree on $file." }
}
if ((Get-ChildItem -LiteralPath $dist -File -Force -Recurse).Count -ne ($extras.Count+2)) {
    throw 'Unexpected files inside the portable Windows package.'
}
Write-Host "PASS   All $($extras.Count) companion files match between Windows and source packages."
if (Test-Path -LiteralPath (Join-Path $source 'game/.godot')) { throw 'Source included a local import cache.' }
foreach ($file in (Get-ChildItem -Path $source -File -Recurse -Force)) {
    $rel = [IO.Path]::GetRelativePath($source,$file.FullName)
    if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath (Join-Path $root $rel)).Hash) { throw "Source differs at $rel." }
}
Write-Host 'PASS   Source files match the working tree, no imported cache.'
Test-FoldlightLaunch -Executable $exe -Log (Join-Path $check 'start-vulkan.log')
Test-FoldlightLaunch -Executable $exe -Log (Join-Path $check 'start-gl.log') -Compatibility
Test-FoldlightPack -Engine $engine -Pack (Join-Path $dist 'Foldlight.pck') -TestScript (Join-Path $source 'game/test/ui_run.gd') -Log (Join-Path $check 'packed-ui.log')
if ($Rebuild) {
    $flags=@{Godot=$engine}
    if ($Graphics) { $flags.Graphics=$true }
    & (Join-Path $source 'tools/verify.ps1') @flags
    & (Join-Path $source 'tools/build.ps1') -Godot $engine -SkipImport
    Write-Host 'PASS   Fresh source imported, tested and re-exported.'
    $second = Get-FileHash -LiteralPath (Join-Path $source 'build/Foldlight/Foldlight.pck') -Algorithm SHA256
    if ($second.Hash -eq $manifest['Foldlight/Foldlight.pck']) {
        Write-Host "PASS   Rebuilt Foldlight.pck is byte-identical, SHA256 $($second.Hash)"
    } else {
        Write-Host "Rebuilt resource pack differs. Compare engine version, export settings and imported resources. Rebuilt SHA256 $($second.Hash)"
    }
}
Write-Host "PACKAGE CHECK PASSED in $check"
