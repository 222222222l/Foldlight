function Resolve-FoldlightEngine {
    param([string] $Godot)
    if ([string]::IsNullOrWhiteSpace($Godot)) { $Godot = $env:GODOT_BIN }
    if ($Godot) {
        if (Test-Path -LiteralPath $Godot -PathType Leaf) { return (Resolve-Path -LiteralPath $Godot).Path }
        return (Get-Command -Name $Godot -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    }
    foreach ($name in @('godot4_console','godot_console','godot4','godot')) {
        $found = Get-Command -Name $name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { return $found.Source }
    }
    if ($env:LOCALAPPDATA) {
        $installed = Join-Path $env:LOCALAPPDATA 'AstraCinemaTools/godot-4.8/Godot_v4.8-stable_win64_console.exe'
        if (Test-Path -LiteralPath $installed) { return $installed }
    }
    throw 'Set GODOT_BIN or pass -Godot with the path to the Godot 4.8 executable.'
}

function Invoke-FoldlightStep {
    param(
        [string] $Engine, [string[]] $Flags, [string] $Log,
        [string] $Match = '', [string] $Tag = 'Foldlight'
    )
    $watch = [Diagnostics.Stopwatch]::StartNew()
    & $Engine @Flags *> $Log
    $status = $LASTEXITCODE
    $watch.Stop()
    $output = [IO.File]::ReadAllText($Log)
    if ($status -ne 0 -or $output -match '(?im)^\s*(SCRIPT ERROR|ERROR|WARNING|FATAL):|Assertion failed|CHECK FAILED|Parse Error' -or ($Match -and $output -notmatch $Match)) {
        Get-Content -LiteralPath $Log -Tail 28 -Encoding utf8 | Write-Host
        throw "Failed $Tag (exit $status). Full output in $Log"
    }
    $duration = [Math]::Round($watch.Elapsed.TotalSeconds,2)
    Write-Host ("PASS   {0,-23} {1,7} s" -f $Tag,$duration)
    return $duration
}
