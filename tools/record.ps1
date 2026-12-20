[CmdletBinding()]
param(
    [string] $Godot,
    [string] $FFmpeg,
    [ValidateRange(14,28)] [int] $Crf = 19,
    [switch] $SkipCapture,
    [switch] $OnlyChapters
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'engine.ps1')
$root = Split-Path -Parent $PSScriptRoot
$game = Join-Path $root 'game'
$work = Join-Path $root 'work'
$folder = Join-Path $work 'film'
$build = Join-Path $root 'build'
$raw = Join-Path $folder 'Foldlight.avi'
$temp = Join-Path $folder 'Foldlight-preview.mp4'
$enriched = Join-Path $folder 'Foldlight-chapters.mp4'
$output = Join-Path $build 'Foldlight-gameplay.mp4'
$log = Join-Path $work 'film-Foldlight.log'
$check = Join-Path $work 'video-inspection.log'
$override = Join-Path $game 'override.cfg'
New-Item -ItemType Directory -Path $folder,$build -Force | Out-Null
if (-not $FFmpeg) {
    $tool = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($tool) { $FFmpeg=$tool.Source }
    else { $FFmpeg = python -c "import imageio_ffmpeg;print(imageio_ffmpeg.get_ffmpeg_exe())" }
}
if (-not $FFmpeg -or -not (Get-Command $FFmpeg)) { throw 'Install FFmpeg with libx264 or use -FFmpeg <path>.' }
if (-not ($SkipCapture -or $OnlyChapters)) {
    $exe = Resolve-FoldlightEngine $Godot
    if (Test-Path -LiteralPath $override) { throw 'An override exists. Leaving it unchanged.' }
    $null = Invoke-FoldlightStep $exe @('--headless','--path',$game,'--editor','--import') (Join-Path $work 'film-import.log') '' 'resource import'
    $content=@'
[display]
window/size/window_width_override=1920
window/size/window_height_override=1080

[editor]
movie_writer/mjpeg_quality=0.955
'@
    try {
        [IO.File]::WriteAllText($override,$content,[Text.UTF8Encoding]::new($false))
        $flags = @('--path',$game,'--resolution','1920x1080','--disable-vsync','--fixed-fps','30','--write-movie',$raw,'--script','res://test/showcase.gd','--quit-after','4100')
        $null = Invoke-FoldlightStep $exe $flags $log 'FILM END frames=\d+ seconds=.+ failed=false' 'MovieWriter'
    } finally {
        if ((Test-Path -LiteralPath $override) -and [IO.File]::ReadAllText($override) -eq $content) {
            Remove-Item -LiteralPath $override
        }
    }
}
$all = [IO.File]::ReadAllText($log)
if ($all -notmatch 'FILM END frames=(\d+) seconds=.+ failed=false') { throw 'Incomplete film.' }
$n = [int]$Matches[1]
if ($n -le 2400 -or $n -ge 4100 -or $all -notmatch 'TAKE ranch at ' -or $all -notmatch 'TAKE kraken at ' -or $all -notmatch 'TAKE talents at ') { throw 'Unexpected film length or missing take.' }
$fade = ($n / 30.0 - 1.55).ToString('0.000',[Globalization.CultureInfo]::InvariantCulture)
if (-not $OnlyChapters) {
    & $FFmpeg -y -hide_banner -loglevel error -i $raw -map 0:v:0 -map 0:a:0 -c:v libx264 -preset medium -threads 8 -crf $Crf -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -vf 'scale=in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709' -c:a aac -b:a 192k -af "afade=t=in:d=0.35,afade=t=out:st=$($fade):d=1.35" -movflags +faststart $temp
    if ($LASTEXITCODE) { throw 'Could not encode MP4.' }
}
. (Join-Path $PSScriptRoot 'chapters.ps1')
Write-FoldlightChapters -Text $all -Frames $n -Folder $folder
$meta=Join-Path $folder 'chapters.txt'
$sub=Join-Path $folder 'guide.srt'
$recovered=Join-Path $folder 'checked.srt'
& $FFmpeg -y -hide_banner -loglevel error -i $temp -f ffmetadata -i $meta -i $sub -map 0:v:0 -map 0:a:0 -map 2:s:0 -map_chapters 1 -map_metadata 1 -c:v copy -c:a copy -c:s mov_text -metadata:s:s:0 language=zho -metadata:s:s:0 'handler_name=中文解说' -disposition:s:0 0 -movflags +faststart $enriched
if ($LASTEXITCODE) {throw 'Could not add chapters.'}
& $FFmpeg -y -hide_banner -loglevel error -i $enriched -map 0:s:0 -c:s srt $recovered
if ($LASTEXITCODE) {throw 'Could not recover MP4 captions.'}
$inputCues=([IO.File]::ReadAllText($sub) -replace '[\r\n]+',"`n").Trim()
$outputCues=([IO.File]::ReadAllText($recovered) -replace '[\r\n]+',"`n").Trim()
if ($inputCues -ne $outputCues) {throw "Caption round trip failed. Inspect $recovered"}
& $FFmpeg -hide_banner -nostats -xerror -i $enriched -af volumedetect -f null - *> $check
if ($LASTEXITCODE) { throw 'Could not decode MP4.' }
$data=[IO.File]::ReadAllText($check)
if ($data -notmatch "frame=\s*$n\s" -or $data -notmatch '1920x1080' -or $data -notmatch 'Audio: aac' -or $data -notmatch 'max_volume: -[\d.]+ dB') {
    throw "Unexpected video or audio format. Inspect $check"
}
if ($data -notmatch 'Chapter #0:23:' -or $data -notmatch 'Subtitle: mov_text') {throw 'MP4 needs 24 chapters and a subtitle stream.'}
Copy-Item -LiteralPath $enriched -Destination $output -Force
$summary=Join-Path $work 'film-timing.log'
Get-Content -LiteralPath $log -Encoding utf8 | Where-Object { $_ -match '^(TAKE |FILM END)' } | Set-Content -LiteralPath $summary -Encoding utf8
Select-String -LiteralPath $check -Pattern 'Duration:|frame=|volume:|Stream #0:(0|1)\[|Error' | ForEach-Object { $_.Line }
Get-Item -LiteralPath $output | Select-Object Name,Length
