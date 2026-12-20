function Write-FoldlightChapters {
    param([string]$Text,[int]$Frames,[string]$Folder)
    # Times come from the captured frames, so a different combat duration
    # or a changed shot length shifts later captions without changing the text.
    $marks=[ordered]@{
        cover=@('折野长灯','《折野长灯》　Godot 实机分段演示')
        cast=@('十二位旅人','十二位旅人各有手艺和随身物资。')
        arrival=@('第一夜的准备','先拾取树枝和燧石，做一把石斧。')
        handcraft=@('手作与搭建','砍树，割草，找一块空地扎营。')
        talents=@('纸鸢乘风','赢得三枚印记，就能选一门专长。')
        dusk=@('营火','篝火带来光亮，也能让人安下心来。')
        bridge=@('穿过蜜枫河谷','跨过木桥，去北岸的驿馆。')
        post=@('村中的来信','有人托你把一封信送进洞窟。')
        blossom=@('花信丘','')
        desert=@('流金沙原','')
        snow=@('霜铃雪岭','')
        underworld=@('墨晶洞窟','')
        directions=@('手记里的路标','翻开长灯来信，把神龛标在地图上。')
        settlement=@('山谷里的家','把收获带回自己的农庄。')
        pot=@('四格炖锅','玉米、牛奶、鸡蛋、药草，煮成一碗热羹。')
        pasture=@('牧场的清晨','照顾好成对的牛羊，牧场里就会添新成员。')
        ranch=@('牧场簿','收好牛奶和羊毛，给幼崽留足草料。')
        gather=@('行囊与脚边物品','行囊里也能拾取脚边的物品。')
        snowbound=@('雪线上的铃声','接下独立远行，带迷路的羊回家。')
        night_watch=@('最后一更','守住灯火，熬过最后一更。')
        tide=@('潮汐邮路','下水就能展开纸船，顺风时航行更快。')
        kraken=@('珊瑚湾','留意水面的红圈，避开墨潮王的袭击。')
        guardian=@('雾杉林的守护者','向秋天的守护者献上祭品，取回灯芯。')
        home=@('提灯归家','点亮长灯后，仍然可以回到自己的营地。')
    }
    $cue=@{}
    foreach ($m in [regex]::Matches($Text,'(?m)^TAKE (\w+) at (\d+) ')) { $cue[$m.Groups[1].Value] = [int]$m.Groups[2].Value }
    $meta = [Collections.Generic.List[string]]::new()
    $sub = [Collections.Generic.List[string]]::new()
    $meta.Add(';FFMETADATA1')
    $meta.Add('title=折野长灯 · 实机演示')
    $meta.Add('comment=使用 Godot 游戏引擎录制。各段分别设置了时间、天气和场景。')
    $keys=@($marks.Keys)
    $num=0
    function Format-FoldlightCue([int]$f) {
        $span=[TimeSpan]::FromMilliseconds([Math]::Round(1000*$f/30))
        $span.ToString('hh\:mm\:ss\,fff')
    }
    for ($i=0;$i -lt $keys.Count;$i++) {
        $key=$keys[$i]
        $a=$cue[$key]
        $b=if ($i+1 -lt $keys.Count) { $cue[$keys[$i+1]] } else { $Frames }
        if ($null -eq $a -or $null -eq $b -or $b-$a -lt 20) {throw "Missing or short take $key."}
        $meta.Add('[CHAPTER]')
        $meta.Add('TIMEBASE=1/30')
        $meta.Add("START=$a")
        $meta.Add("END=$b")
        $meta.Add("title=$($marks[$key][0])")
        if ($marks[$key][1]) {
            $sub.Add([string](++$num))
            $sub.Add("$(Format-FoldlightCue ($a+6)) --> $(Format-FoldlightCue ([Math]::Min($b-6,$a+116)))")
            $sub.Add($marks[$key][1])
            $sub.Add('')
        }
    }
    $utf8=[Text.UTF8Encoding]::new($false)
    [IO.File]::WriteAllLines((Join-Path $Folder 'chapters.txt'),$meta,$utf8)
    [IO.File]::WriteAllLines((Join-Path $Folder 'guide.srt'),$sub,$utf8)
}
