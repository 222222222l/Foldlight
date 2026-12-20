function Test-FoldlightLaunch {
    param([string] $Executable, [string] $Log, [string] $Size='1280x720', [switch] $Compatibility)
    $parent=Split-Path -Parent $Executable
    $runArgs=@('--log-file',('"'+$Log+'"'),'--quit-after','150','--resolution',$Size,'--windowed')
    if ($Compatibility) { $runArgs += @('--rendering-method','gl_compatibility','--rendering-driver','opengl3') }
    $process=Start-Process -FilePath $Executable -ArgumentList $runArgs -WorkingDirectory $parent -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit(60000)) {
        $process.Kill()
        throw 'Export did not complete the 150-frame startup test within 60 seconds.'
    }
    if ($process.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $Log)) {
        throw "Failed to start the exported game. Exit code $($process.ExitCode)."
    }
    $output=[IO.File]::ReadAllText($Log)
    if ($output -match '(?im)^\s*(SCRIPT ERROR|ERROR|WARNING|FATAL):|Assertion failed|CHECK FAILED' -or $output -notmatch 'Godot Engine' -or $output -notmatch 'Using Device') {
        throw "Unexpected renderer or startup output. Inspect $Log"
    }
    if ($Compatibility -and $output -notmatch 'OpenGL API') {throw 'Renderer override did not take effect.'}
    Write-Host "PASS   Export ran for 150 frames at $Size and exited normally. Compatibility = $Compatibility"
}

function Test-FoldlightPack {
    param([string] $Engine,[string] $Pack,[string] $TestScript,[string] $Log)
    # All res:// references resolve in the exported resource pack. The test
    # controller alone lives in the source tree, outside the player build.
    $argsList=@('--main-pack',$Pack,'--script',$TestScript,'--resolution','1440x810','--quit-after','1000','--','no-shots')
    $null=Invoke-FoldlightStep $Engine $argsList $Log 'INPUT CHECKS 22 failed false' 'exported gameplay'
    # The player package deliberately excludes res://test. Resolve the base
    # class of the external controller to the sibling source file instead.
    $parent=Split-Path -Parent $Log
    $controller=Join-Path $parent 'packed-directions.gd'
    $navigationLog=Join-Path $parent 'packed-directions.log'
    $navigationScript=Join-Path (Split-Path -Parent $TestScript) 'directions_run.gd'
    $baseFile=(Resolve-Path -LiteralPath $TestScript).Path.Replace('\','/')
    $body=[IO.File]::ReadAllText($navigationScript).Replace('res://test/ui_run.gd',$baseFile)
    [IO.File]::WriteAllText($controller,$body,[Text.UTF8Encoding]::new($false))
    $navArgs=@('--main-pack',$Pack,'--script',$controller,'--resolution','1440x810','--quit-after','1000','--','no-shots')
    $null=Invoke-FoldlightStep $Engine $navArgs $navigationLog 'DIRECTIONS UI 35 failed false' 'exported directions'
}
