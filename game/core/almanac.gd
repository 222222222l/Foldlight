extends RefCounted
## Valley residents, local ecology, farm machinery and cooking records.
## Resident fields are name, occupation, home, preferred gift, keepsake, story, advice, farewell.
const FOLK=[
	["立秋","牧人",Vector2(-6.1,-9.4),"grass",{"wool":4,"milk":1},"白额头那只最怕过桥。你看，我把一撮干草摆在对岸，它就肯走了。","绵羊的毛可以剪。带一把剪刀去就好，过些日子还会长出来。","听见铃铛就回家吧。今后你也算羊群里的一员啦。"],
	["桃子","面包师",Vector2(-2.72,-12.44),"berry",{"cake":2,"flour":3},"面包刚出炉的时候，街角的鸡都要跑来看一眼。你来的正是时候。","锅里放面粉、苹果和甜味食材，做出来的派最香。记得把四个格子都填满。","我在派皮上刻了一枚邮戳。往后你带着它，走到哪里都算家信。"],
	["弥安","灯塔看守",Vector2(4.12,-14.88),"sap",{"lantern":1,"sap":4},"四方的灯不再亮了。那些写着地址的信，只能摞在我窗下，越摞越高。","长灯来信里记着四座神龛。即便错过了节令，已经敞开的门也不会合上。","等灯塔亮了，我就在塔上数你走过的每一座桥。"],
	["鹿白","驿长",Vector2(1.31,-10.6),"board",{"gear":2,"coin":6},"过去每到早晨，邮车就会从这里带走一大袋信。四封从没寄出的信，最叫我挂念。","村民托付的差事，可以在任意一座驿馆交付。自己做一个信筒，在营地也能收信。","把这个齿轮收好。我想哪怕路再远，见信也就像见面。"],
	["剪剪","邮童",Vector2(-1.97,-7.32),"seed",{"blink":2,"letter":1},"你要过河吗？昨晚我看见信封顶着风，一路飞到桥的那头。","找地面上露出半截的红信箱。拿园艺锹挖一挖，里面可能藏着旧信。","你有空时，能替我看看那一头的雪吗？不必回信，回来告诉我就好。"],
	["艾叶","山医",Vector2(32.15,-34.64),"herb",{"salve":3,"soup":1},"我把夏天收的花藏在窗台上。大雪落下，屋子里还闻得到草味。","夜里冷得快，捧一碗热汤再走。山脚和河谷的气温可差得远。","取些药再走吧。下回见你，可别又冻红了鼻尖。"],
	["桑桑","染匠",Vector2(45.6,-11.63),"silk",{"cloth":3,"feather":4},"染缸边停了一只蓝燕。我猜它想看看，自己的翅膀到底是哪一种蓝。","羽毛和兽皮能缝进风行靴。要是有了织机，可以用羊毛织细布。","我给你缝了个口袋，里面正好能放进一小片天空。"],
	["云石","钟匠",Vector2(-30.44,22.95),"stone",{"gold":2,"gear":2},"以前整点都能听见钟声。现在只剩地底的石头，还在跟着钟摆一下一下地响。","神龛的回声在地下东北方。入口处的路灯只能照见一小段路，提前备好松脂。","钟摆又走起来了。它说，现在是老朋友该喝茶的时刻。"],
	["乌沙","行商",Vector2(15.27,54.9),"cactus",{"ice":5,"coin":9},"南风穿过帐篷，吹得地毯像波浪。沙里也能走船，我年轻时真这么想过。","仙果能降温。沙原走得累了，在井边歇脚，比在大太阳下赶路划算。","挑块喜欢的地毯吧。你总得有个能坐下来数星星的地方。"],
	["晚舟","茶婆婆",Vector2(36.14,-36.1),"honey",{"soup":2,"tonic":1},"屋顶的雪压住了烟囱。我总想，若把整座山放进茶壶，也许能快些等来春天。","冒着热气的炖肉和鱼汤能保暖。在帐篷里睡一宿，潮气也就散了。","你的杯子我替你搁在最上面，什么时候回来都有热茶。"],
	["阿梨","养蜂人",Vector2(47.8,-15.1),"herb",{"honey":4,"seed":6},"有一只蜜蜂，总在我记账的时候爬进笔帽。它怕我算错了蜂蜜的斤两。","把蜂箱放在花旁边，别摘完附近的野花。花多的时候，蜜也酿得快。","开花的地方就有路。到春天，我们再一起去找那棵最高的花树。"],
	["望舒","守夜人",Vector2(-3.3,1.47),"shard",{"ward":2,"frost":1},"地面的人用太阳记日子。我们靠数洞口飘下的落叶，猜现在是什么季节。","黑暗会让人心慌。用定光符保护自己，留意墨羽的扇状影箭，预先躲开。","这是从前写给黎明的信。你替我打开窗吧，我想亲眼看看它。"]
]
const JOB_REPLY=[
	"围栏补好了。那只总爱趁风跑掉的羊，现在挨着我睡呢。",
	"我多烤了两块糕，托你带给下一个没吃早饭的人。",
	"鱼鳞上带着上游的光。原来河水没有忘记回家的路。",
	"车轮转得真好。明早出发，我替你带一封信。",
	"找到收信人了！他在门口等了好多年，今天总算肯进屋了。",
	"药已经送上山，第一场雪来的时候，家家灯下都有热茶。",
	"一张小小的帆，正好装下一晚的风。明天我们就放它走。",
	"我把时针向前拨了一格。听见没有？那是明天的声音。"
]
const COST_GIFT=3
const FLY=["bee","bat","shade","raven","owl","robin","butterfly","hornet","dragon","peacock","gull","seal","kraken"]
const PEACEFUL=["dog","folk","cat","butterfly","peacock","gull","seal"]
const FRIENDLY=["hen","sheep","dog","cow","folk","cat","squirrel","butterfly","goose","owl","robin","peacock"]


static func extend_catalog(b):
	var wild=[
		["toad","苔背蛙",1,.87,47,2.53,9,{"meat":1,"mush":2},1.49,4.0],
		["badger","花背獾",2,1.14,83,3.15,13,{"meat":2,"hide":2,"fang":1},1.73,0.0],
		["lizard","赤沙蜥",3,.91,63,3.85,12,{"hide":1,"fang":1},1.8,4.95],
		["squirrel","松鼠",4,.61,15,4.1,0,{"nut":3},1.,0.],
		["goose","白鹅",5,1.07,41,2.88,5,{"feather":4,"meat":2},1.38,0.],
		["cow","花奶牛",6,1.52,132,2.33,23,{"meat":5,"hide":3},2.07,0.],
		["cat","花袜猫",7,.81,38,3.7,0,{},1.,0.],
		["owl","谷仓鸮",8,.84,37,3.25,0,{"feather":4},1.,0.],
		["robin","红胸鸟",9,.56,12,4.86,0,{"feather":2},1.,0.],
		["butterfly","凤尾蝶",10,.38,12,1.71,0,{},1.,0.],
		["peacock","月白孔雀",11,1.3,160,3.11,0,{},1.,0.],
		["golem","苔岩卫士",13,2.16,255,1.96,28,{"gold":2,"stone":5,"shard":2},2.43,5.84],
		["hornet","朱甲蜂",14,.97,73,3.87,15,{"honey":2,"fang":1},1.9,6.03],
		["dragon","踏云赤龙",15,3.74,1060,3.96,40,{"amulet":1,"gold":9,"shard":7,"fang":4},3.35,23.0],
	]
	for d in wild:
		b.creature.callv(d)
		b.mobs[d[0]].icon="wilder"+str(d[2])
	b.creature("folk","村民",0,1.49,100,1.68,0,{})
	b.mobs.folk.icon="folk0"
	b.mobs.raven.icon="wilder12"
	b.mobs.shade.icon="wilder0"
	b.mobs.wolf.loot.fang=1
	b.mobs.boar.loot.fang=1
	var groceries=[
		["corn","玉米","田圃与温室收获，也能磨成面粉。",17,3,1,5.0],
		["pumpkin","小南瓜","田里种出的金黄果实，适合煮汤。",22,4,4,7.0],
		["apple","苹果","枫林边缘野生的苹果，偶尔随落叶掉下来。",16,4,4,4.0],
		["milk","牛乳","用干草向花奶牛换来的新鲜牛乳。",18,7,5,1.55],
		["flour","谷粉","用风车将玉米磨成粉，适合焙烤。",0,0,0,0],
		["nut","榛果","给松鼠喂菜籽，它会送出藏好的坚果。",11,3,1,8.0],
		["fang","兽牙","坚硬的兽牙，可用于制造利器。",0,0,0,0],
		["water","一壶水","从雨桶取水，浇灌田里的作物。",0,0,0,0],
		["chowder","奶油玉米羹","用牛乳和玉米炖成，风雪中能暖身。",73,27,24,3.0],
		["pie","红苹果派","用谷粉、苹果与蜂蜜合烤的酥皮派。",86,24,40,5.0],
		["bisque","南瓜浓汤","南瓜配牛乳，柔滑的暖汤。",68,43,21,3.0],
		["pancake","蜂糖松饼","谷粉、鸡蛋与蜂蜜的香甜组合。",95,32,30,5.0],
		["platter","香草烤肉","大量肉类加上香草，填饱饥饿的肚子。",106,42,15,4.0],
		["sorbet","山莓冰糕","冰块、莓子、牛乳制成，能长时间降温。",58,17,49,1.6],
		["porridge","榛菇粥","坚果、菌菇和杂粮的热粥。",64,25,27,3.0],
		["sludge","糊锅杂烩","有点焦，还能吃，吃完心情不太好。",23,-1,-6,1.0]
	]
	for i in groceries.size():
		var d=groceries[i]
		b.item(d[0],d[1],"larder"+str(i),d[2],{"feed":d[3],"hp":d[4],"mind":d[5],"life":d[6],"stack":20})
	b.plant("appletree","野果树","trees6",2.83,.27,"",1,{"apple":3,"nut":1},1.62)
	b.plant("grain","野玉米","larder0",.89,.0,"",1,{"corn":2,"seed":2},1.65)
	b.plant("squash","野南瓜","larder1",.72,.0,"",1,{"pumpkin":2,"seed":1},1.89)
	b.flora.squash.icon="larder1"
	b.flora.grain.icon="larder0"
	b.plan("bread",4,{"flour":2,"egg":1},"pot",2)
	b.plan("jerky",4,{"meat":1,"salt":1},"fire",1)


const HOMES=[
	["apiary","木蜂箱",0,1.24,.58,"靠近野花和花树能更快酿蜜。",{"board":2,"honey":2,"grass":3},"bench"],
	["rodpole","避雷针",1,2.68,.32,"保护十二米内的营地，收集雷电凝成星晶。",{"gold":2,"brick":1,"gear":1},"forge"],
	["barrel","集雨桶",2,1.28,.49,"雨天蓄水供田地浇灌。也能消耗冰块制水。",{"board":2,"rope":1},"bench"],
	["coop","鸡舍",3,1.39,.65,"用菜籽喂鸡，收获鸡蛋与羽毛。",{"board":2,"grass":4,"egg":1},"bench"],
	["door","栅栏门",4,1.61,.63,"可开关的营门，关闭时挡住野兽。",{"log":3,"rope":1},""],
	["masonry","石墙",6,1.02,.54,"比木栅栏更牢固的营防，可用石块加固。",{"brick":1,"stone":1},"bench"],
	["shadecloth","凉篷",7,1.93,.44,"避雨遮阳。篷下比周围更凉爽。",{"cloth":2,"rope":1,"twig":4},"loom"],
	["aviary","百鸟笼",8,1.75,.45,"用菜籽引来候鸟，收集羽毛和树种。",{"twig":6,"silk":2,"feather":1},"bench"],
	["scarecrow","稻草人",9,1.77,.29,"护住六米内的作物，让收成增加两份。",{"log":1,"grass":6,"rope":1},""],
	["whetstone","磨刀架",10,1.39,.54,"用燧石修理手持工具或武器的耐久。",{"stone":6,"board":2,"gear":1},"bench"],
	["fountain","月光泉",11,1.77,.72,"消耗星晶唤起月光，抚慰心神。",{"shard":3,"brick":2,"gold":1},"altar"],
	["mill","风车磨坊",12,3.28,.82,"磨碎玉米得到做面包和点心的谷粉。",{"board":3,"gear":1,"cloth":2},"bench"],
	["homehut","山野小屋",13,3.28,1.12,"保温遮雨，彻夜亮灯，可以设为归处并休息。",{"board":4,"brick":3,"cloth":2,"gear":1},"bench"],
	["postbox","林间信筒",14,1.58,.25,"从自己的营地接取、交付村民委托。",{"board":1,"twig":3,"coin":1},"bench"],
	["glass","玻璃温室",15,2.41,.91,"冬季也能迅速种菜，丰收更多。",{"shard":3,"brick":2,"gear":1},"bench"]
]
const CROP=["veg","pumpkin","corn"]
const GARDENS=["farm","glass"]
const WALLS=["wall","masonry","door"]
const OUTSIDE=["farm","glass","homehut","mill","apiary","barrel","coop","rodpole","aviary","scarecrow","shadecloth"]
const GROUPS=["apiary","coop","aviary","mill","barrel","rodpole"]
const FOODSTUFF=["meat","fish","mush","egg","milk","flour","veg","pumpkin","corn","nut","herb","salt","berry","apple","honey","ice","cactus","bread"]
const DISHES=[
	["sorbet",{"ice":1,"berry":1,"milk":1},"冷藏莓子和牛乳"],
	["pie",{"flour":1,"apple":1,"honey":1},"苹果、谷粉和蜂蜜"],
	["pancake",{"flour":1,"egg":1,"honey":1},"谷粉、鸡蛋和蜂蜜"],
	["chowder",{"milk":1,"corn":1},"牛乳和玉米"],
	["bisque",{"pumpkin":1,"milk":1},"南瓜和牛乳"],
	["platter",{"meat":2,"herb":1},"两份肉和香草"],
	["porridge",{"nut":1,"mush":1},"榛果和蘑菇"],
	["soup",{"fish":1,"veg":1,"salt":1},"鲜鱼、萝卜与香料"],
	["stew",{"meat":1,"veg":1,"mush":1},"生肉、萝卜和蘑菇"],
	["cake",{"honey":1,"egg":1,"berry":1},"鸡蛋、野莓和蜂蜜"],
	["jam",{"berry":2,"honey":1},"两份野莓与蜂蜜"],
	["salad",{"veg":1,"herb":1},"萝卜和香草"],
	["trout",{"fish":2},"两尾鲜鱼"],
	["omelet",{"egg":2},"两个鸡蛋"],
	["roast",{"meat":2},"两份生肉"],
	["skewer",{"mush":2},"两份蘑菇"]
]
static func homes(b):
	for row in HOMES:
		b.place(row[0],row[1],"works"+str(row[2]),row[3],row[4],row[5])
		b.plan(row[0],6,row[6],row[7])
	b.plan("fangblade",2,{"fang":4,"silk":1,"twig":2},"bench")
	b.item("fangblade","猎牙刃","larder6","兽牙磨成的利刃，挥击间隔更短。",{"slot":"hand","stack":1,"wear":72,"dmg":36,"range":1.99})
	b.plan("seed",0,{"veg":1},"",2)
	b.plan("rot",0,{"mush":2,"grass":1},"",2)
	b.achievements.merge({
		"friends":["人人识君","结识全部十二位村民","folk3"],
		"table":["四方席","发现八种锅料理","larder9"],
		"home":["安心落脚","建造一座山野小屋","works13"],
		"dragon":["风云又起","击败踏云赤龙","wilder15"]
	})


## Return address, recipient, subject, letter, reply and parcel.
const MAIL=[
	[3,0,"铃在桥那头","清早的邮车捡到一只铜铃。车夫按铃声找过去，白额头已经跟到车旁了。今天过桥，我替你照看它。","难怪它回来时，满身都是车上的松针。铃声还跟从前一样。",{"wool":3,"coin":5}],
	[0,6,"一小朵云","信封里有一撮春天剪下的羊毛，请你把它染成河水的颜色。我想给去海边的人织一双不怕湿的袜子。","从白毛染到河绿，得分三天。她那样心急，肯定已经在等了。",{"cloth":2,"feather":2}],
	[6,1,"蓝布包裹","新染的布寄到了没有？别舍不得用，包一篮最松软的面包吧。蓝色衬着金色，最像雾散开后的早晨。","下一篮面包就用它。打结的那头朝上，让所有人都看得到。",{"bread":2,"flour":2}],
	[1,5,"给雪线上的人","有人把窗台扫得很干净，可山路上只有一串脚印。附上一张南瓜浓汤的做法，请你替我去看看他。","他刚刚喝下两碗。下雪前，我会把另一串脚印也留下。",{"salve":2,"soup":1}],
	[5,9,"炉边留一盏","药包在门外第二级台阶，别用开水煮。天冷了，等最后一个病人睡着，我就来坐一会儿。","给她留的茶是温的，坐垫已经放到火边了。",{"tonic":2,"honey":3}],
	[9,8,"沙原的第一杯茶","我把北岭的第一场雪盛进小瓶。若到你那里只剩清水，请拿它泡一杯茶，让我也尝尝沙原的味道。","她忘了说用什么茶叶。我想，放一片仙果也许就很好。",{"ice":6,"cactus":3}],
	[8,7,"不肯停的表","这表明明被沙子堵住了，到了夜里，还会在衣袋里滴答响。劳烦看一眼，是不是装进了一只蟋蟀？","果然，发条旁夹着一片会响的草叶。比我做的机芯还准。",{"gear":2,"gold":2}],
	[7,10,"午时的翅膀","花园的钟坏了。请替我数数第一只蜜蜂几点飞来，最后一只又几点离开。我想让钟跟着花开花落。","我数了三天。写在这张纸上的，是第三百零一对翅膀。",{"honey":4,"sap":2}],
	[10,4,"寄信给一棵树","树没有门牌。请你找到开花最早的那棵，把这封信夹在枝头。等蜜蜂归来，它就知道我的谢意了。","我认得它。往年冬天，我总把没有地址的信带到那里去。",{"letter":2,"coin":8}],
	[4,11,"地下有星星吗","山上的星星有好多缺口。你住的地方离它们最近吗？若有一颗掉了下来，请帮我收在信封里。","洞顶的星晶会在夜里响。我敲下一片，替她装回去。",{"ward":2,"shard":4}],
	[11,2,"星星的落款","把这枚透明的石头放在灯的背面。点灯时，影子会落在东岸。有个人曾在那里等我回去。","我试过了。影子的轮廓像一只鸟，正朝村口飞去。",{"blink":1,"lantern":1}],
	[2,3,"回程邮车","雾里听见了铃声，今晚能走最后一班吗？若有空位，请给守夜人留一张票。他很久没看过日出了。","只要有人想回家，邮车就有空位。你也上车吧。",{"amulet":1,"coin":12}]
]
const RESIDENCE=["河湾西岸","河湾驿馆","长灯塔","河湾集市","北桥灯下","霜铃雪岭","花信丘","雾杉林南缘","流金沙原","霜铃雪岭","花信丘","墨晶洞窟"]


const STOCK=["sheep","cow","hen","duck"]
const CALVES=["小羊羔","小牛犊","小鸡仔","小鸭仔"]
const PRODUCE=["wool","milk","egg","feather"]
const YOUNG_SPRITES=["pasture4","pasture5","pasture6","pasture7"]
const FARM_NAMES=["红铃","柠檬","白茶","松塔","麦芽","青团","毛豆","杏仁","晴天","米糕","冬枣","铜钱"]
const RANCH=["barn","manger","churn","creamery"]
static func pasture(b):
	b.place("barn","红顶牧棚","pasture0",3.12,1.18,"最多照料六只动物。清晨喂养、收获和繁育。")
	b.place("manger","长食槽","pasture1",.94,.58,"在牧棚六米内放置，储草容量从 12 份增至 36 份。")
	b.place("churn","搅乳桶","pasture2",1.43,.43,"在桶旁手作黄油。")
	b.place("creamery","熟成架","pasture3",2.02,.76,"消耗牛乳和香料，做经得起远行的干酪。")
	b.item("bell","牧铃","pasture8","手持牧铃，用一份草料领一只牛、羊、鸡或鸭回家。",{"slot":"hand","stack":1,"wear":40})
	b.item("fodder","草料","pasture9","招引动物与清晨饲喂。放进红顶牧棚。")
	b.item("brush","木梳","pasture10","在牧棚为动物梳毛，下一次喂饱后增产。",{"slot":"hand","stack":1,"wear":32})
	b.item("yarn","毛线团","pasture11","梳理羊群的馈赠。织机可以把它织成细布。")
	b.item("butter","黄油","pasture12","温软的牛乳香。和面包搭配更好。",{"feed":18,"hp":3,"mind":5,"life":5.,"stack":20})
	b.item("cheese","干酪","pasture13","适合带去远方的乳食，十分耐放。",{"feed":53,"hp":12,"mind":10,"life":15.,"stack":20})
	b.item("toast","香煎酪面包","pasture14","酥脆的金色面包，走一整天都不饿。",{"feed":93,"hp":28,"mind":22,"life":5.,"stack":20})
	b.item("custard","野莓蛋羹","pasture15","牧场的午后小点，安抚心神。",{"feed":55,"hp":18,"mind":38,"life":3.,"stack":20})
	b.plan("barn",7,{"board":3,"grass":5,"rope":2},"bench")
	b.plan("manger",7,{"board":2,"twig":3},"bench")
	b.plan("bell",7,{"gold":1,"rope":1,"twig":2},"bench")
	b.plan("fodder",7,{"grass":2,"seed":1},"",4)
	b.plan("brush",7,{"twig":2,"feather":2,"grass":1},"bench")
	b.plan("churn",7,{"board":1,"rope":2,"twig":2},"bench")
	b.plan("creamery",7,{"board":2,"brick":1,"cloth":1},"bench")
	b.plan("butter",7,{"milk":1},"churn")
	b.plan("cheese",7,{"milk":2,"salt":1},"creamery")
	b.plan("toast",7,{"cheese":1,"butter":1,"bread":1},"fire")
	b.plan("custard",7,{"egg":1,"berry":2,"milk":1},"pot")

static func islands(b):
	b.place("beaconhouse","回潮灯塔","tide0",4.34,1.1,"启航的地方。带三封回信回来交给守灯人。")
	b.place("boathouse","白贝渔舍","tide1",2.73,.95,"渔民正等着两条鲜鱼。带上钓竿，在海面找跃出水面的鱼。")
	b.place("shipbell","落帆坞","tide2",2.18,.66,"把打散的木板重新捆起来，钟声就会回来。")
	b.place("lifering","珊瑚湾","tide3",2.1,.45,"击退珊瑚湾近海的墨潮王，找回失散的来信。")
	b.place("buoy","信号浮标","tide6",1.16,.23,"旗帜标着航线。可以靠近修理，或查看来信。")
	b.place("reef","牡蛎礁","tide7",1.27,.65,"绕过暗礁，靠近船身时注意浪花。")
	b.plant("flotsam","漂流箱","tide5",1.01,.21,"",1,{"log":3,"grass":3,"salve":1},0)
	b.plant("seashell","扇贝滩","tide11",.51,.0,"",1,{"salt":2,"meat":1},1.38)
	for row in [["crab","赤甲蟹",12,.79,42,2.2,9,{"meat":1,"salt":1},1.15,2.7],["seal","斑点海豹",13,.98,70,2.1,0,{},1.,0.],["kraken","墨潮王",14,2.94,335,2.05,23,{"shard":3,"fish":2},2.58,12.5],["gull","银翅海鸥",15,.8,4,3.24,0,{},1.,0.]]:
		b.creature.callv(row)
		b.mobs[row[0]].icon="tide"+str(row[2])
