# 折野长灯 · Foldlight

**版本 0.9.3 · Windows x64 · 中文 · 单人离线 · Godot 4.8**

![禾苗穿过纸桥，走向蜜枫河谷的旅店和集市](docs/screens/crossing.png)

大风吹散了山谷的来信。挑一位旅人，先在河边搭起过夜的营地，收集四季守护者的灯芯，回到塔下点亮长灯。主线过后，可以带着原来的行囊继续生活，经营牧场，闯一闯地下深处，或乘纸船替岛民送信。

本作以提供的纸景短片为视觉参考，使用原创角色、地图、故事、配方与关卡。参考片里的桥、草帽旅人、雪屋、沙原和雨林影响了镜头与美术选择。详情见[原片观察和设计记录](plans/foldlight/gameplay.md)。游戏运行无需参考片。

## 开始游戏

- **Windows 包**　将整个文件夹解压到本地，再双击 `Foldlight.exe`。让 `Foldlight.pck` 保持在同一目录。首次使用会创建图形缓存。默认使用 Forward+，若显卡驱动与默认模式不兼容，可运行 `Foldlight-OpenGL.cmd`。
- **源码包**　用 Godot 4.8 标准版导入 [game/project.godot](game/project.godot)。等资源导入完毕，按 F5 运行主场景。项目可离线运行，不需要外部插件、模型服务、Python 或 .NET。
- **第一次玩**　选「启程」与禾苗，季节选金秋。轻松探索可以选漫游，标准生存选远行。种子输入 `2026` 即可重走演示的河湾。点左边的树枝和右边的燧石，按 C 制作石斧。砍树、摘草，天黑前找一块空地，用两份木材和两份干草安放篝火。过北面的桥会看到驿馆和集市。
- **存档**　3 份旅途及偏好保存在 `%APPDATA%\Foldlight`。关闭游戏后再备份整个目录。孤灯难度中没有佩戴归心符的死亡会结束本次旅途。测试用的存档放在独立的 `checks` 子目录。
- **整理营地**　行囊里的「脚边物品」可以按需拾取散落的东西。木箱和冰窖的「存入同类」会把箱中已经有的同类物资放好。装备、工具与灯芯不会被这个按钮转移。
- **找到守护者**　按 J 打开「长灯来信」，查看时令或提前挑战的供礼，点「标记神龛」。若地表与地下相隔，先到洞口，穿过后再标记。点击「沿路前往」可以自动行走。已经唤醒的守护者可标记当前位置。拿到夜羽灯芯后，右上角可以标记出口。
- **离线手册**　[游玩手册](docs/游玩手册.html)可搜索配方和材料、查看每位旅人的专长、查阅海岛路线与难度规则。建议连同 `screens` 文件夹一起保留。游戏中按 F1 也可查看指南。

![选择旅人时可查看属性、本领和起始物品](docs/screens/heroes.png)

|想做的事|默认操作|
|---|---|
|行走、采集、点选|WASD 或方向键，左键前往或互动，按住空格连续采集|
|战斗、狩猎|F 攻击，Shift 闪避，右键狩猎温顺动物|
|看清周围|R 点灯，Q / E 旋转镜头，滚轮缩放，H 隐藏或恢复界面|
|安排营地|B 行囊，C 手作，T 旋转待放置的建筑|
|旅行|M 地图，J 手记，V 使用本领，K 查看专长|
|系统|Esc 返回或暂停，F5 手动保存，F11 全屏。设置里有 18 项可改键操作|

## 可以玩的内容

- 12 位旅人各有随身物资、被动特性和主动本领。每人有两门专长。单次旅途集齐 3 枚印记即可选择，8 枚可缩短本领间隔，15 枚可同时掌握两门。
- 河谷、针叶林、雪岭、沙原、花丘和苇泽构成地表。地下是墨晶洞窟，独立远行还可以前往风帆群岛。四季、六种天气、饱腹、体温、心神、湿度、食物保鲜、昼夜和来袭共同影响路线。
- 收集材料，管理工具耐久与随身装备。手作目录有 91 种配方，其中 35 项可安放。四格炖锅另有 16 种成功料理。可以种植、养蜂、领回牲畜、饲喂、繁育、加工奶制品、捕鱼、设陷阱、储藏或交易。
- 完成居民委托，送信、送礼，收集 20 枚印记。对战四季守护者，登塔点灯后继续挑战。另有雾林点火、雪岭寻羊、家宴、守夜、潮汐邮路五次独立远行。出发后主世界暂停，返程时恢复主世界的营地、物资与时间。

## 工程入口

|位置|用途|
|---|---|
|[game/main.gd](game/main.gd) 和 [game/scenes/main.tscn](game/scenes/main.tscn)|启动、场景、输入、音量、存档和主循环|
|[game/core](game/core)|独立于渲染的模拟。由 simulation.gd 统一推进，book.gd 和 almanac.gd 存放物品、配方及说明|
|[game/world](game/world) 和 [game/shaders](game/shaders)|三维纸景、桥面、角色关节、帆船与纸鸢、水面、光照与天气|
|[game/ui](game/ui)|界面、行囊、制作、手记、地图、对话、键鼠与专长|
|[game/art](game/art) 和 [game/audio](game/audio)|角色和景物图集、字形、声音、乐曲与实时混音|
|[game/test](game/test)|逻辑验证、实机输入、长期运行检查和演示分镜。导出时排除|
|[docs/验收记录.md](docs/验收记录.md)|验证范围、方法、证据与已知限制|

## 复现构建和测试

以下命令在工程根目录用 PowerShell 7 执行。使用 Godot 4.8 标准版的控制台程序，导出时需要相同版本的 Windows 导出模板。可直接用 `-Godot` 指定引擎，或设置 `GODOT_BIN`。测试脚本会先导入资源，输出写入临时目录 `work`。

```powershell
$env:GODOT_BIN = 'C:\Godot\Godot_v4.8-stable_win64_console.exe'
./tools/verify.ps1
./tools/verify.ps1 -Year -SeedSweep -RouteSweep -Graphics -Compatibility -Soak
./tools/longplay.ps1 -Audit
./tools/build.ps1
```

基础验证包含存档损坏恢复、导航、物资与制作、营地、牧场、人物能力、战斗、远行和声音。完整验证还会运行自然四季、更多地图种子、窗口尺寸、原生渲染、OpenGL 和 24 次连续换场。运行图形检查时请保留桌面会话。构建会把 Windows 游戏、开始说明、手册、截图与许可证放在 `build/Foldlight`，随后启动两种渲染模式。

[长期验证](tools/longplay.ps1)单独运行。使用 `-Section FirstNight` 会让 12 位旅人在四个季节分别开局、搭建营地和投宿，使用 `-Section Century` 则在正常时令下从第一天运行至第 101 天早晨。两项都使用独立测试存档。模拟直接调用游戏的行走、手作、交易和战斗动作，不需实时等待一百天。完成百日模拟后可用 `-Section Camp` 单独检查存档里的物品和农田。直接运行 `-Audit` 会按顺序完成这三项。

手册与原画、乐曲已经随源码提供。更改数据后需更新手册，先运行验证导出最新目录。手册与打包只用 Python 3.11 以上标准库。查询检查需要 Node.js。录制需要 FFmpeg，含 libx264 与 AAC 编码器，也可从 Python 的 imageio-ffmpeg 读取。仅在更新配图时需要依次完成图形验证、完整录制和截图归档。

```powershell
./tools/record.ps1
./tools/screens.ps1
python tools/manual.py
node tools/manual_check.mjs
./tools/build.ps1
python tools/evidence.py
python tools/package.py
./tools/validate_packages.ps1 -Rebuild -Graphics
```

录制会暂时写入 `game/override.cfg`，完成后恢复。已有同名文件时会停止，录制期间请勿并行运行导入和构建。打包器会检查路径、条目和 CRC，输出游戏包、源码包和 `SHA256SUMS.txt`。验证脚本解压至独立目录，核对校验值和文档，启动解压的游戏。`-Rebuild` 还会从无缓存的解压源码重新导入、测试和导出。

在相同 Godot 4.8、导出模板和平台下，脚本会比较新导出的 `Foldlight.pck` 与交付包的 SHA-256。主场景已保留根节点编号。可执行文件包含独立的 Windows 文件资源，单独检查版本和启动。

演示采用可跳转章节与可关闭的中文字幕。录制脚本按帧设置镜头、时间和预备物资。对照参考片的桥与雪夜，可直接跳到「穿过蜜枫河谷」和「霜铃雪岭」。运行完整验证和录制后，执行 `python tools/evidence.py` 可重新收集日志。手动编写的验收记录保留交付时的硬件和运行结果。

## 素材与发行说明

纸艺图集使用图像生成工具制作，[美术记录](docs/art/prompts.md)中保留了提示和用途。图集的透明像素测量工具使用 NumPy 和 Pillow。音乐与拟音由 [tools/compose.py](tools/compose.py) 合成，重新生成需要 NumPy 和 imageio-ffmpeg。项目内含成品资源。

引擎许可见 [Godot License](docs/GODOT-LICENSE.txt) 和 [Godot Copyright](docs/GODOT-COPYRIGHT.txt)。字形随附 [Noto Sans SC](docs/art/NotoSansSC-LICENSE.txt) 与 [Noto Serif SC](docs/art/NotoSerifSC-LICENSE.txt) 许可。原视频不随游戏和源码打包。Windows 程序未签名。这个版本用于试玩、评估和继续开发，正式发行前仍需跨设备兼容、玩家平衡、素材权属及发布流程核验。
