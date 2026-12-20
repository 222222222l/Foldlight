extends RefCounted
const Almanac=preload("res://core/almanac.gd")
## All balancing data. Hours use world time. Durability uses hits, or seconds for lights.
const CAST = [
	["禾苗","远行邮差",120,145,150,"风的来信","行走快 15%，地图探索范围更大，随身带一盏手灯。",{"lantern":1,"berry":3},"我替你把信带到有灯的地方。"],
	["榛叔","伐木人",165,155,95,"一斧两得","砍伐快一倍，每棵树多得一根木材。食量大 20%。",{"axe":1,"log":3},"树轮会告诉我，上一个冬天有多长。"],
	["茉莉","花圃师",105,140,160,"长夏","种植用时缩短约 40%，每次收成额外获得两份蔬菜。采花必得种子。",{"seed":6,"herb":3,"hoe":1},"给我一点土。别急，明早再看。"],
	["石榴","探矿员",150,150,110,"听石","采矿快一倍，额外获得矿物。地下心神流失减半。",{"pick":1,"torch":1,"stone":2},"有人在山底下，轻轻地敲钟。"],
	["米洛","巡游厨师",130,190,130,"好胃口","进食额外恢复 35% 饱腹和 5 点体力。背包食物变质更慢。",{"stew":1,"veg":2,"salt":1},"别碰那口锅，我还差一片香叶！"],
	["红绒","林地猎手",135,135,115,"狐步","攻击额外造成 30% 伤害，布下的捕兽夹更快捕获猎物。",{"bow":1,"arrow":12,"trapkit":1},"你听，是风，还是爪子踩断了树枝？"],
	["苏婆","草药医生",95,135,200,"愈合","治疗用品的体力恢复翻倍，采药时额外获得一份药草。",{"salve":3,"herb":3,"tonic":1},"有些伤口，晒一晒太阳就会合上。"],
	["泊舟","摆渡人",140,155,125,"逐浪","垂钓更快，一次收获两尾鱼。衣服淋湿的速度减半。",{"rod":1,"fish":2,"grass":3},"河水会把失物送回来，早晚的事。"],
	["小雪","雪线向导",140,155,135,"驭寒","能抵御 18 度严寒。炎热时体温上升更快。",{"coat":1,"jerky":2},"跟上我的脚印，别踩进蓝色的雪。"],
	["沙祈","沙海商人",125,145,145,"风沙客","能抵御 18 度暑热。买入打八折，卖出多得一枚铜星。",{"coin":10,"cactus":3},"好故事跟好货物，都怕烂在手里。"],
	["柚子","钟表匠",115,135,165,"精工","工具和武器有 35% 概率免损。基础工作台配方可随身制作。",{"gear":2,"hammer":1,"gold":1},"每个齿轮，都在等它的另一半。"],
	["星砚","观星者",90,120,225,"借月光","月下能看清道路，黑暗伤害延后，法杖更强。生命较低。",{"staff":1,"shard":2},"纸的背面，是星星的海。"]
]
const SEASONS = ["金秋","深冬","芳春","炎夏"]
const WEATHER = ["晴朗","细雨","落雪","雷雨","燥风","薄雾"]
const REGIONS = ["蜜枫河谷","雾杉林","霜铃雪岭","流金沙原","花信丘","苇泽","墨晶洞窟","风帆群岛"]
const DIFFICULTIES = ["漫游","远行","孤灯"]
const MODES = ["消耗和来袭较轻，倒下后保留随身物品。","标准生存。倒下后在营地醒来，行囊留在原地。","消耗与敌伤提高。没有还魂物时，旅程永久结束。"]
const CATEGORIES = ["随身","营地","精工","衣装","食物","灵术","家园","牧场"]
const SLOTS = ["手持","衣着","背负","灯火","护符"]
const HOLDS = ["hand","body","back","light","charm"]
const STATIONS = {"":"徒手","bench":"木工台","forge":"锻造炉","fire":"火堆","pot":"炖锅","loom":"织机","altar":"星盘","churn":"搅乳桶","creamery":"熟成架"}
const RELICS = ["leafseal","snowseal","sunseal","nightseal"]
const BOSS = ["stag","bear","scorpion","raven"]
const GOALS = ["枫心","霜花","日珀","夜羽"]
const FESTIVAL = [0,1,3,2]
const TRIBUTE = [{"jam":1,"honey":2},{"jerky":2,"wool":4},{"cactus":5,"ice":3},{"shard":6,"cloth":2}]
const GUIDE = [
	["初至河岸","用 WASD 行走，也可点击地面。按住空格靠近并收集，或直接点一下目标。西边有一片雾杉林，北岸有常亮的驿馆。先在出生地周围找树枝和燧石，按 C 制作一把石斧。","砍倒树，采集两束干草。做一座篝火，把它放在干燥的空地。点击火堆添柴或烤食物。熄灭的火堆仍可重新点燃。"],
	["火光和饥饿","白天、黄昏、夜晚依次到来。夜色深时远离火光会逐步失去心神，接着受到伤害。尽早在背包装备火把或手灯，按 R 切换。没有灯时，回到亮窗的驿馆。","饥饿见底会扣除体力。背包中可吃东西或用药。低心神会招来墨影，赏花、吃熟食、火边休息和睡眠有助于恢复。食材变质后可以用作肥料。"],
	["手作与营地","树枝和燧石用于工具，树木产出木材和松果，矿脉产出石料和金粒。采集时会自动借用背包中的斧、镐、锹。建木工台后在附近打开手作页，可做锻造炉、炉灶等。","点击建筑放置在身边，右键取消。锤子可在建筑详情中拆除自建物，返还部分材料。木箱和冰窖能存入同类物品。穿戴背包扩容，卸下前先腾空。按 B 查看脚边物品，右键收一份。"],
	["田园与溪流","在田圃播种，腐肥能催熟。靠近河边的鱼群，带钓竿抛线，浮漂下沉时再收线。捕兽夹过一段时间可收取猎物。使用松果可以种树。","蜜蜂出没的地方能找到蜂巢。对羊使用剪刀采毛，给犬喂食可让它跟随作战。鸡会下蛋。晾架将肉风干，炖锅可把多种食材做成菜肴。"],
	["行猎与自保","按住 F 攻击附近威胁，点选生物可锁定。对温顺的动物可以右击狩猎。弓消耗箭，法杖消耗耐久。看到红色蓄势圈，立刻离开范围，按 Shift 做短距离闪避。","野兽会追击、丢失目标或退回巢穴。狼群来袭前会在远处嚎叫。清理巢穴、设置地刺、穿护甲、治疗并拉开距离，比硬扛有效。"],
	["四季与气候","北边雪岭格外寒冷，南方沙原常有热浪。冬季与夏季还会改变全境的温度和昼长。淋雨会增加湿度，火边可烘干，蓑衣能避雨。穿上毛皮衣防冻，暑天用冰和凉帽。","雷雨时远离易燃物，注意火灾。靠近建筑可打开管理界面。营帐能睡到下个早晨。下雨会加快田圃生长，冬季会延缓成熟。"],
	["迷途与归家","M 打开地图，滚轮缩放。已走过的地方会被绘出，点击地图放路标，选“沿路前往”自动行走。Q、E 转动视角，滚轮改变远近。J 查看手记和任务。按 H 隐藏界面拍照。","每个清晨和关键事件会存档。F5 手动保存，Esc 暂停并返回封面。远行模式倒下后，请回到地图的遗物标记取回背包。孤灯模式可提前制作护符。"],
	["四方长灯","山谷曾用四枚灯芯为远行的人照路。西林的冠角鹿、北岭的冰熊、南原的金甲蝎与地下的墨羽占着旧神龛。按 J，在「长灯来信」查看唤醒条件，标记神龛。跨层先标记洞口，到另一侧后再标记神龛。","应季开启的神龛会一直开放。等不及换季时，也能带着供礼提前挑战。自由挑战模式无需供礼。将四枚灯芯带回河湾，点亮长灯塔后仍能继续在谷中生活。"],
	["家园与雷雨","在木工台旁造集雨桶。雨水能加快作物生长，用冰块也能补水。玻璃温室不受冬季减速影响，稻草人周围六米内的田地会多收两份。","在锻造炉旁造避雷针，保护周围十二米的营地。雷击后可以收取星晶。设施起火时尽快靠近，点开它灭火。手里有磨损的工具，也别忘了带两块燧石去磨刀架。"],
	["一锅四味","点炖锅，选择自由烹饪，依次放入四份食材。先试两份红莓、一份蜂蜜和一份苹果，煮一锅莓子酱。试出的做法会记在锅里的食谱上。","喂奶牛一束干草可得牛乳。把牛乳、冰块和红莓放进锅里，再添一样食材，夏天就有冰点了。磨坊能把一份玉米磨成三份谷粉，用来做点心。"],
	["村民与书信","驿馆、摊位或林间信筒都能领取书信。信件不占行囊，一次带一封，途中可以退回。跟随路标找到收件人，交谈时亲手递信。去地下前带好灯。","每天可送给每位村民一件喜欢的礼物。初次结识、送礼和投信都会增进交情。关系亲近后别忘了向对方领取留念。送完十二封信，白天在地面行走更快。"],
	["点灯之后","四枚灯芯在行囊中很安全，倒下也不会遗失。点亮长灯塔后，可以继续收集手记中的纪念章、试出新菜、建小屋或走完十二条邮路。","想再比试一次，就带三枚星晶去地表的星盘或长灯塔。赤龙会绕着你降落一圈火焰，脚下还有迟来的落雷。记住闪避的时机，每天只能战胜它一次。"],
	["旅人本领","按 V 施展专属本领，左下角的圆章会显示还要休息几秒。右击圆章、点击头像或按 K，可查看旅人的能力与专长。","本次旅途获得三枚印记后，可选择一门专长。在火堆或驿馆旁可以更换。八枚印记让使用间隔缩短四分之一，十五枚印记能同时掌握两门专长。"],
	["群岛行船","在长灯塔的远山来信页选「潮汐邮路」。靠岸自动收船，下水时展开船帆。方向键或鼠标均可操船，顺着左侧风标航行会更快。","打捞漂流箱能找到木材和干草，点击左侧航行面板，花一份木材修船。小心避开暗礁和涌浪。去三座岛帮忙，最后回灯塔交信。"],
	["沿溪放牧","在木工台旁造牧棚和牧铃，手作备好草料。把牧铃拿在手上，点击无主的绵羊、花奶牛、鸡或野鸭。消耗一份草料，它会跟着你。沿桥回家，走近牧棚让它入栏。","每只动物在清晨吃一份草料。连续两天喂饱同种成畜，就有机会迎来幼崽。幼崽吃饱两天长大，冬天暂停繁育。食槽能增加储草量，梳毛能让次日增产。在熟成架和搅乳桶边可以做奶酪和黄油。"]
]

var items := {}
var recipes := {}
var mobs := {}
var places := {}
var flora := {}
var trades := []
var jobs := []
var achievements := {}

func item(id:String, label:String, icon:String, note:String, extra:Dictionary = {}) -> void:
	var d = {"label":label,"icon":icon,"note":note,"stack":40,"wear":0,"slot":"","dmg":0,"range":1.8,"armor":0.0,"life":0,"feed":0,"hp":0,"mind":0}
	d.merge(extra,true)
	items[id] = d

func food(id:String,label:String,num:int,note:String,feed:int,hp:int,mind:int,life:float) -> void:
	item(id,label,"food"+str(num),note,{"feed":feed,"hp":hp,"mind":mind,"life":life,"stack":20})

func gear(id:String,label:String,num:int,note:String,slot:String,wear:int,dmg:=0,reach:=1.8,armor:=0.0) -> void:
	item(id,label,"tools"+str(num),note,{"slot":slot,"stack":1,"wear":wear,"dmg":dmg,"range":reach,"armor":armor})

func plan(id:String, cat:int, cost:Dictionary, station:="", qty:=1) -> void:
	recipes[id] = {"id":id,"cat":cat,"cost":cost,"station":station,"qty":qty,"build":places.has(id)}

func place(id:String,label:String,img:String,h:float,r:float,note:String) -> void:
	places[id] = {"label":label,"icon":img,"h":h,"r":r,"note":note}

func creature(id:String,label:String,num:int,h:float,hp:int,speed:float,dmg:int,loot:Dictionary,reach:=1.6,aggro:=0.0) -> void:
	mobs[id] = {"label":label,"icon":"animals"+str(num),"h":h,"hp":hp,"speed":speed,"dmg":dmg,"loot":loot,"reach":reach,"aggro":aggro}

func plant(id:String,label:String,img:String,h:float,r:float,tool:String,hits:int,drops:Dictionary,delay:float) -> void:
	flora[id] = {"label":label,"icon":img,"h":h,"r":r,"tool":tool,"hits":hits,"drops":drops,"delay":delay}

func _init():
	var ids = ["twig","flint","grass","log","stone","gold","herb","seed","ice","honey","wool","silk","hide","coal","shard","rope","board","brick","cloth","gear","cone","coin","sap","letter","feather"]
	var names = ["树枝","燧石","干草","木材","石块","金粒","药草","菜籽","冰块","蜂蜜","羊毛","蛛丝","兽皮","木炭","星晶","草绳","木板","石砖","细布","齿轮","松果","铜星","松脂","旧信","青羽"]
	var notes = ["地上的落枝，也能从小树采得。","锋利的灰色碎石，常在岩地附近。","割下的野草。捆成绳，或做火种。","伐木获得。放进营火能烧很久。","一镐下去，石屑纷飞。","金色矿脉中的发亮碎粒。","野花的茎叶，可以调药。","在田圃播种。","清凉解暑，也能建一座冰窖。","林间蜂巢的甜蜜馈赠。","用剪刀替绵羊理毛。","打败蜘蛛或清理蛛巢。","可缝制厚衣。","用营火烧制木材。","来自地下的紫色晶簇。","用干草搓成的粗绳。","打磨过的松木板。","耐火，适合搭炉子。","织机织出的衣料。","精巧的传动零件。","在身边种下一棵小树。","驿馆通行的货币。","能为提灯补充燃料。","信封上的邮戳指向河湾。","在野鸟的羽翼间泛着绿光。"]
	for i in ids.size(): item(ids[i],names[i],"stock"+str(i),notes[i])
	items.honey.merge({"feed":14,"hp":5,"mind":4,"life":8.0},true)
	items.ice.merge({"feed":3,"mind":1,"life":2.0},true)
	items.coin.stack = 999
	for i in RELICS.size():
		item(RELICS[i],GOALS[i]+"灯芯","magic"+str(i),"嵌入河湾的长灯塔。",{"stack":1,"key":true})
	item("rot","腐肥","food19","腐烂的食物。可给田圃施肥。")
	item("salt","香料","food18","与肉和蔬菜一同入锅。")
	item("arrow","木箭","tools7","弓每次射击消耗一支。",{"stack":60})
	item("salve","草药膏","tools20","敷在伤口上，恢复 30 体力。",{"hp":30})
	item("tonic","安神露","tools21","舒缓惊惧，恢复 45 心神。",{"mind":45})
	item("trapkit","捕兽夹包","sites10","在身边放下一只捕兽夹。")
	_make_food()
	_make_gear()
	_make_world()
	_make_plans()
	_make_journal()
	Almanac.extend_catalog(self)
	Almanac.homes(self)
	Almanac.pasture(self)
	Almanac.islands(self)


func _make_food():
	food("berry","红莓",0,"灌丛里采到的野果。",12,1,2,2)
	food("veg","胡萝卜",1,"洗去泥土就能吃。",17,3,0,4)
	food("mush","红菇",2,"生吃会让人晕头转向。",11,-3,-14,2)
	food("meat","生肉",3,"烤熟后更安全。",18,-7,-10,1.5)
	food("fish","鲜鱼",4,"适合在火上烤。",16,-3,-6,1)
	food("egg","鸡蛋",5,"鸡群的馈赠。",10,0,-3,3)
	food("cactus","仙果",6,"沙原上天然的清凉饮料。",16,2,4,4)
	food("bread","炉烤面包",7,"驿馆的招牌早餐。",35,6,6,6)
	food("roast","香烤肉",8,"能恢复少许体力。",35,9,5,3)
	food("trout","烤鱼",9,"鱼皮焦脆，添一点柠檬。",32,11,5,2)
	food("skewer","炙菇串",10,"火候正好，令人安心。",19,2,12,3)
	food("omelet","煎蛋",11,"撒上了切碎的野草。",21,5,3,3)
	food("stew","河谷炖肉",12,"热腾腾的大餐，让身体回暖。",84,32,16,4)
	food("jam","莓子酱",13,"甜味会留到冬天。",49,6,24,10)
	food("jerky","肉干",14,"远行的好伴侣。",39,14,15,12)
	food("cake","蜂蜜糕",15,"一朵带着甜香的云。",60,22,34,6)
	food("salad","野蔬盘",16,"香草让蔬菜更清甜。",40,14,15,3)
	food("soup","雪岭鱼汤",17,"一道驱寒的老菜。",68,38,15,3)

func _make_gear():
	gear("axe","石斧",0,"自动用于砍树。","hand",42,15)
	gear("pick","石镐",1,"自动用于开采岩石和矿脉。","hand",48,13)
	gear("hoe","园艺锹",2,"清除树桩，挖出埋藏的旧物。","hand",32,10)
	gear("hammer","木槌",3,"在营地管理页拆除自建物。","hand",32,16)
	gear("rod","钓竿",4,"点河里的鱼群。浮漂沉下时收线。","hand",20,6)
	gear("spear","猎矛",5,"趁敌人扑来前刺出。","hand",65,27,2.6)
	gear("bow","短弓",6,"远程射击消耗木箭。","hand",60,32,8.5)
	gear("sword","淬火剑",8,"锋利而迅捷的近战武器。","hand",140,47,2.25)
	gear("staff","月华杖",9,"远距离打出冰星，减慢敌人行动。","hand",38,51,8.0)
	gear("torch","火把",10,"随身光源。按 R 切换，燃尽后消失。","light",100)
	gear("lantern","手灯",11,"按 R 开关。耗尽后用松脂续燃。","light",300)
	gear("pack","旅行背包",12,"多装八格物品。","back",0)
	gear("shears","剪刀",13,"靠近长毛的绵羊就可剪取羊毛。","hand",22,12)
	gear("goldaxe","铜刃斧",14,"两倍砍伐效率。","hand",120,32,2.05)
	gear("armor","木甲",15,"抵消一半所受的战斗伤害。","body",38,0,1.8,0.50)
	gear("coat","羊绒大衣",16,"防寒，稍微抵挡攻击。","body",60,0,1.8,0.20)
	gear("hat","阔檐凉帽",17,"抵挡沙原和夏日的酷暑。","body",40,0,1.8,0.1)
	gear("raincoat","蓑衣",18,"防止大部分雨水浸湿衣衫。","body",55,0,1.8,0.15)
	gear("mail","鳞甲",19,"吸收七成战斗伤害。","body",80,0,1.8,0.70)
	gear("amulet","归心符",22,"倒下时消耗护符，就地重生。","charm",1)
	gear("goldpick","精工镐",23,"两倍开矿效率。","hand",140,24)
	gear("boots","风行靴",24,"行走快 25%，采仙人掌时不受刺伤。","charm",0)
	item("blink","归乡符","magic4","返回地面营火或河湾。只能用一次。")
	item("ward","定光符","magic5","短时间发出宁静的光，照亮周围。")
	item("frost","凝霜符","magic6","冻结附近敌人并降温。")
	item("spark","焰心符","magic7","掀起一圈烈焰，驱散敌人。")

func _make_world():
	plant("tree","枫树","trees0",3.65,0.35,"axe",3,{"log":3,"cone":1},0)
	plant("fir","云杉","trees3",4.3,0.38,"axe",4,{"log":4,"cone":1,"sap":1},0)
	plant("palm","海枣树","trees8",3.1,0.34,"axe",3,{"log":3,"cactus":1},0)
	plant("blossom","花信树","trees6",3.55,0.38,"axe",3,{"log":2,"herb":2,"cone":1},0)
	plant("sapling","树苗","flora7",1.3,0.0,"",1,{"twig":2},1.45)
	plant("sticks","落枝","flora14",0.54,0.0,"",1,{"twig":3},2)
	plant("flint","燧石","stock1",0.42,0.0,"",1,{"flint":2},2.4)
	plant("grass","野草","flora4",0.92,0.0,"",1,{"grass":3},1.35)
	plant("reed","芦苇","flora5",1.16,0.0,"",1,{"grass":2,"seed":1},1.7)
	plant("berry","红莓丛","flora1",1.05,0.0,"",1,{"berry":3},1.65)
	plant("flower","野花","flora3",0.63,0.0,"",1,{"herb":1},1.25)
	plant("mush","蘑菇圈","flora6",0.84,0.0,"",1,{"mush":2},1.65)
	plant("rock","岩石","flora8",1.25,0.54,"pick",3,{"stone":4,"flint":1},5)
	plant("ore","金矿脉","flora9",1.35,0.56,"pick",4,{"stone":3,"gold":2,"flint":1},6)
	plant("crystal","星晶簇","flora10",1.6,0.56,"pick",4,{"shard":3,"stone":1},5)
	plant("stump","树桩","flora11",0.56,0.15,"hoe",1,{"log":1},0)
	plant("cactus","仙人掌","flora12",1.15,0.05,"",1,{"cactus":2},1.8)
	plant("ice","冰脉","stock8",1.2,0.43,"pick",2,{"ice":4},2)
	plant("carrot","野萝卜","food1",0.58,0.0,"",1,{"veg":2,"seed":1},1.6)
	plant("hive","蜂巢","village10",1.2,0.42,"",2,{"honey":3,"sap":1},2.2)
	plant("web","蛛巢","village11",1.5,0.52,"axe",4,{"silk":4,"shard":1},5)
	plant("cache","埋藏的信箱","village12",0.85,0.2,"hoe",2,{"coin":4,"gear":1,"letter":1},0)
	place("fire","篝火","sites0",0.83,0.38,"点灯取暖、烤制食物。雨中烧得更快。")
	place("hearth","石炉","sites1",1.0,0.46,"燃料更耐用，照亮更大范围。")
	place("bench","木工台","sites2",1.38,0.62,"在附近手作，解锁基础加工与装备。")
	place("chest","木箱","sites3",0.95,0.52,"存放最多 16 叠物品。")
	place("pot","炖锅","sites4",1.34,0.55,"用不同食材烹调家乡菜。")
	place("farm","田圃","sites5",0.85,0.71,"播下菜籽，施肥后收获蔬菜。")
	place("tent","帆布帐篷","sites6",2.0,0.95,"睡至清晨，恢复体力与心神。")
	place("rack","晾肉架","sites7",1.62,0.6,"将肉或鱼晾成耐放的干粮。")
	place("loom","织机","sites8",1.68,0.62,"纺织细布、制作衣物。")
	place("forge","锻造炉","sites9",1.89,0.68,"用木炭与金属打造更好的工具。")
	place("trap","捕兽夹","sites10",0.53,0.22,"放置后等待小动物上钩。")
	place("fridge","冰窖","sites11",1.35,0.59,"用寒冰把变质速度降至四分之一。")
	place("altar","星盘","sites12",1.92,0.65,"用星晶绘制符咒和护符。")
	place("lamp","路灯","sites13",2.45,0.26,"一盏不灭的暖灯，指引归家。")
	place("wall","木栅栏","sites14",1.1,0.56,"拦住敌人，可用木材修复。")
	place("spike","地刺","sites15",0.50,0.09,"扎伤经过的敌人，最多触发十二次。")
	place("inn","河湾驿馆","village0",3.65,1.33,"在此交易、休息、交付村民的委托。")
	place("hut","村屋","village1",2.95,1.12,"温暖的灯光驱散黑暗，门前可避雨。")
	place("stall","行商摊位","village2",2.38,0.95,"买卖物资，接取村里的委托。")
	place("tower","长灯塔","village3",5.1,1.02,"收集四枚灯芯，重燃山谷的长灯。")
	place("gate","矿洞入口","village4",2.55,0.95,"进入终日无光的墨晶洞窟。")
	place("exit","回到地表","village5",2.55,0.95,"循着梯子返回入口。")
	place("sign","路牌","village6",1.62,0.17,"看看路牌指向哪里。")
	place("fishspot","鱼群","village7",0.6,0.0,"带上钓竿，等浮漂下沉时收线。")
	place("grave","遗物","village8",1.3,0.3,"上次倒下时留下的东西。")
	place("well","古井","village9",1.9,0.64,"洗去暑气，缓解焦虑。")
	place("shrine","守望神龛","village13",2.8,0.75,"献上勇气，唤醒一位守护者。")
	place("warp","折页门","village14",2.3,0.62,"从纸张两面的捷径穿过，将消耗一些心神。")
	place("nest","狼穴","village15",1.53,0.6,"用镐摧毁它，能减少附近的狼。")
	place("sprout","新栽的树","flora7",0.88,0.0,"一株长得很快的小树。")
	creature("sheep","绵羊",0,1.09,45,2.1,0,{"meat":2,"wool":1})
	creature("hen","芦花鸡",1,0.73,18,2.75,0,{"meat":1,"feather":2})
	creature("dog","牧犬",2,0.98,105,4.1,0,{})
	creature("rabbit","野兔",3,0.64,16,4.0,0,{"meat":1,"hide":1})
	creature("deer","梅花鹿",4,1.56,62,4.35,0,{"meat":3,"hide":2})
	creature("duck","野鸭",5,0.72,23,2.95,0,{"meat":1,"feather":3})
	creature("bee","蜜蜂",6,0.45,16,3.25,6,{"honey":1},1.1,0)
	creature("fox","赤狐",7,0.9,55,3.9,11,{"hide":1,"meat":1},1.5,0)
	creature("wolf","灰狼",8,1.12,76,3.12,16,{"meat":2,"hide":1},1.85,7.0)
	creature("boar","野猪",9,1.15,115,2.95,22,{"meat":3,"hide":2},2.25,4.3)
	creature("spider","洞蛛",10,0.73,43,2.82,10,{"silk":2},1.5,5.8)
	creature("bat","蝙蝠",11,0.72,33,3.5,8,{"meat":1,"shard":1},1.5,6.0)
	creature("shade","墨影",12,1.65,78,2.68,15,{"shard":2},1.75,13.0)
	creature("stag","冠角鹿",13,3.65,440,3.15,26,{"leafseal":1,"hide":4,"sap":4},2.7,18.0)
	creature("bear","霜脊熊",14,3.26,600,2.82,32,{"snowseal":1,"ice":7,"wool":5},3.2,18.0)
	creature("scorpion","金甲蝎",15,2.76,540,3.3,24,{"sunseal":1,"gold":5,"gear":2},2.7,18.0)
	creature("raven","噬夜墨羽",12,3.1,725,3.64,28,{"nightseal":1,"shard":6,"feather":6},3.0,22.0)


func _make_plans():
	plan("axe",0,{"twig":2,"flint":1})
	plan("pick",0,{"twig":2,"flint":2})
	plan("torch",0,{"twig":1,"grass":2})
	plan("rope",0,{"grass":3})
	plan("spear",0,{"twig":2,"flint":1,"rope":1})
	plan("hoe",0,{"twig":2,"flint":2,"rope":1})
	plan("hammer",0,{"twig":2,"stone":2})
	plan("rod",0,{"twig":2,"rope":1,"grass":2})
	plan("salve",0,{"herb":2,"grass":1})
	plan("arrow",0,{"twig":2,"flint":1},"",6)
	plan("fire",1,{"grass":2,"log":2})
	plan("hearth",1,{"stone":8,"log":2})
	plan("bench",1,{"log":4,"stone":3,"gold":1})
	plan("chest",1,{"board":2,"rope":1})
	plan("farm",1,{"log":3,"grass":3,"stone":1})
	plan("trap",1,{"twig":3,"grass":4})
	plan("tent",1,{"rope":3,"twig":4,"silk":2},"bench")
	plan("pot",1,{"stone":4,"coal":3,"twig":4},"bench")
	plan("rack",1,{"twig":3,"rope":2},"bench")
	plan("loom",1,{"board":2,"rope":2,"wool":1},"bench")
	plan("forge",1,{"brick":2,"coal":4,"gold":2},"bench")
	plan("fridge",1,{"gear":1,"ice":4,"board":2},"bench")
	plan("lamp",1,{"log":2,"gold":1,"shard":1},"bench")
	plan("wall",1,{"log":2,"twig":1})
	plan("spike",1,{"flint":2,"twig":3},"bench")
	plan("board",2,{"log":3})
	plan("brick",2,{"stone":3})
	plan("coal",2,{"log":1},"fire",2)
	plan("cloth",2,{"wool":2},"loom",2)
	plan("lantern",2,{"gold":1,"sap":1,"twig":3},"bench")
	plan("bow",2,{"twig":3,"rope":1,"silk":1},"bench")
	plan("shears",2,{"flint":2,"twig":2},"bench")
	plan("gear",2,{"gold":2,"stone":2,"coal":2},"forge")
	plan("sword",2,{"gold":3,"coal":2,"twig":2},"forge")
	plan("goldaxe",2,{"gold":2,"twig":2,"flint":1},"forge")
	plan("goldpick",2,{"gold":2,"twig":3,"stone":1},"forge")
	plan("pack",3,{"rope":2,"grass":4,"twig":3},"bench")
	plan("armor",3,{"log":5,"rope":2})
	plan("hat",3,{"grass":6,"rope":1})
	plan("coat",3,{"hide":2,"wool":2,"cloth":1},"loom")
	plan("raincoat",3,{"silk":2,"cloth":2,"grass":3},"loom")
	plan("mail",3,{"gold":4,"gear":2,"hide":2},"forge")
	plan("boots",3,{"hide":2,"feather":3,"cloth":1},"loom")
	plan("roast",4,{"meat":1},"fire")
	plan("trout",4,{"fish":1},"fire")
	plan("skewer",4,{"mush":1},"fire")
	plan("omelet",4,{"egg":1},"fire")
	plan("stew",4,{"meat":2,"veg":1,"mush":1},"pot")
	plan("jam",4,{"berry":4,"honey":1},"pot",2)
	plan("cake",4,{"honey":2,"egg":1,"berry":2},"pot")
	plan("salad",4,{"veg":2,"herb":1})
	plan("soup",4,{"fish":1,"veg":1,"salt":1},"pot")
	plan("tonic",4,{"berry":2,"herb":2,"honey":1},"pot",2)
	plan("altar",5,{"brick":2,"shard":3,"gold":2},"bench")
	plan("staff",5,{"shard":4,"gold":1,"twig":3},"altar")
	plan("amulet",5,{"shard":5,"gold":3,"silk":2},"altar")
	plan("blink",5,{"shard":1,"feather":1},"altar")
	plan("ward",5,{"shard":1,"sap":1},"altar")
	plan("frost",5,{"ice":2,"shard":1},"altar")
	plan("spark",5,{"coal":2,"shard":1},"altar")

func _make_journal():
	trades = [
		["bread",1,3],["egg",2,2],["salt",2,1],["wool",3,4],["silk",2,4],["flint",3,2],
		["seed",4,2],["ice",4,4],["gear",1,8],["sap",2,3],["hide",2,5],["gold",2,6],
		["log",4,-2],["berry",4,-2],["trout",1,-3],["feather",3,-3],["board",2,-3],["honey",2,-4],
		["gold",1,-2],["letter",1,-6],["wool",2,-2],["shard",2,-6],["veg",3,-2],["jerky",2,-6]
	]
	jobs = [
		["篱笆漏风","牧人 · 立秋","羊总从背风的一侧溜走。给我带些直木和绳吧。",{"log":4,"rope":1},{"coin":5,"wool":3}],
		["橱窗里的甜","面包师 · 桃子","山路太滑，孩子们没法过来。我想送一篮野莓派上山。",{"berry":6,"egg":1},{"cake":2,"coin":4}],
		["河水的消息","灯塔看守 · 弥安","上游安静了好几天。送两尾鱼来，让我知道河还活着。",{"fish":2},{"gear":2,"gold":2}],
		["修好旧邮车","驿长 · 鹿白","旧车断了轴。如果你有多余的零件，就让它重新上路吧。",{"gear":1,"board":2},{"coin":10,"shard":2}],
		["无主的信","邮童 · 剪剪","林子里埋了好多信，邮戳都褪了色。我替它们找回收件人。",{"letter":2},{"lantern":1,"coin":12}],
		["寒潮来信","山医 · 艾叶","雪岭即将封路。我想在大雪来临前为他们备好药。",{"salve":3,"jerky":1},{"tonic":2,"hide":3,"coin":7}],
		["织给月亮","染坊 · 桑桑","蛛丝在月下会泛着银色，再添些羽毛织一张小小的帆。",{"silk":4,"feather":2},{"cloth":4,"coin":8}],
		["星星的重量","老钟匠 · 云石","给我一些洞里的星晶。等灯塔重新点亮，我就能校准那座钟。",{"shard":4,"gold":2},{"amulet":1,"coin":12}]
	]
	achievements = {
		"gather":["掌中林野","第一次采集","stock0"],
		"craft":["物尽其用","第一次手作","tools0"],
		"camp":["晚风有家","建成一处火堆","sites0"],
		"morning":["天光初现","迎来第二天","magic8"],
		"garden":["种下明天","收获田地里的蔬菜","food1"],
		"fish":["河底银光","钓上一尾鱼","food4"],
		"dog":["两双脚印","与牧犬结伴","animals2"],
		"job":["顺手捎来","完成一份委托","stock23"],
		"feast":["柴火的味道","烹制炖肉","food12"],
		"cave":["另一个天空","抵达洞窟","village4"],
		"fight":["荒野有声","第一次战胜敌人","tools5"],
		"guardian":["将灯带回","打败一只守护者","magic0"],
		"map":["一页山河","走过地面六种地域","magic13"],
		"winter":["飞雪来信","经历一次季节变化","magic1"],
		"year":["岁岁如新","度过完整四季","magic12"],
		"end":["长夜有灯","重新点亮长灯塔","village3"]
	}

func spec(id:String) -> Dictionary:
	if items.has(id): return items[id]
	if places.has(id): return places[id]
	if mobs.has(id): return mobs[id]
	if flora.has(id): return flora[id]
	return {"label":"","icon":"","note":""}

func title(id:String) -> String:
	return spec(id).label

func material_text(cost:Dictionary) -> String:
	var parts = PackedStringArray()
	for k in cost: parts.append(title(k)+" ×"+str(cost[k]))
	return "  ".join(parts)
