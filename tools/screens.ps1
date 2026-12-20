[CmdletBinding()]
param()
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$work=Join-Path $root 'work'
$docs=Join-Path $root 'docs/screens'
$mapping=[ordered]@{
    crossing='film_crossing'
    first='film_arrival'
    heroes='film_cast'
    snow='film_snow'
    blossom='film_blossom'
    desert='film_desert'
    cave='film_crystal'
    directions='film_trailbook'
    trailmap='film_trailmap'
    farm='film_homestead'
    ranch='film_ranch'
    letters='film_journeys'
    duel='film_duel'
    skills='film_talents'
    sailing='film_sailing'
    kraken='film_shoreline'
    ground='test_ground'
    sorting='test_store_matching'
    orders='test_order'
}
$images=@()
foreach ($key in $mapping.Keys) {
    $name=$mapping[$key]
    $png=Join-Path $work ($name+'.png')
    if (-not (Test-Path -LiteralPath $png)) {throw "Run verify.ps1 -Graphics and record.ps1 first. Missing $name."}
    $fp=[IO.File]::OpenRead($png)
    try {
        $buf=[byte[]]::new(24)
        if ($fp.Read($buf,0,24) -ne 24 -or [BitConverter]::ToString($buf,0,8) -ne '89-50-4E-47-0D-0A-1A-0A') {throw "Bad PNG $name"}
        $width=[int]$buf[18]*256+[int]$buf[19]
        $height=[int]$buf[22]*256+[int]$buf[23]
    } finally {$fp.Dispose()}
    $expected=if ($name -like 'film_*') { '1920x1080' } else { '1440x810' }
    if ("$($width)x$height" -ne $expected) {throw "$name has unexpected dimensions. Use a full recording."}
    $images+=@{source=$png;dest=(Join-Path $docs ($key+'.png'))}
}
$null=New-Item -ItemType Directory -Path $docs -Force
foreach ($pair in $images) { Copy-Item -LiteralPath $pair.source -Destination $pair.dest -Force }
Write-Host "Copied $($images.Count) verified screenshots."
