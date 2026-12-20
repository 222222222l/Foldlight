extends "res://ui/ink.gd"

func title_choice(key:String,label:String,y:float,primary:=false,small:="",available:=true):
	var rect=Rect2(143,y-30,378,60)
	var on=add_area(key,rect)
	var x=rect.get_center().x+(6 if on else 0)
	if pressed==key:y+=2
	var r=183.0 if not primary else 202.0
	var h=28.0 if not primary else 32.0
	var bg=Color("a73b24") if primary else Color("153f36ed")
	if on:bg=Color("cd542a") if primary else Color("306a51")
	if not available:bg=Color("263b33a5")
	for i in 4:
		var inset=[-2.0,0.0,2.0,6.0][i]
		var width=r-inset
		var height=h-inset
		var points=PackedVector2Array()
		var off=5 if i==0 else 0
		for v in [[-width,0],[-width+12,-height],[-width+32,-height],[-width+40,-height-2],[width-24,-height],[width-13,-height+2],[width,0],[width-12,height],[width-42,height-0.4],[-width+32,height+1],[-width+13,height]]:
			points.append(Vector2(x+v[0],y+v[1]+off))
		if i<3:draw_colored_polygon(points,[Color("21161098"),Color("e6b153") if on or primary else Color("c49861"),bg][i])
		else:
			points.append(points[0])
			draw_polyline(points,Color("ebb76596"),1.06,true)
	var fg=IVORY if available else Color("adab8d")
	for dir in [1,-1]:
		diamond(x+dir*(r-27),y,5,HONEY if on or primary else BRASS)
		if primary:
			draw_line(Vector2(x+dir*(r-37),y),Vector2(x+dir*(r-70),y),Color("f7c66b"),1,true)
		if on:diamond(x+dir*(r+12),y,6,HONEY)
	center(label,x,y-(5 if small!="" else 1),26 if primary else 23,fg,2)
	if small!="":center(small,x,y+17,13,Color("f1d192"),0)

func draw_cover():
	draw_texture_rect(shade,Rect2(0,0,970,900),false)
	draw_texture_rect(gradient(Color("14221e7d"),Color("14221e00"),Vector2.RIGHT),Rect2(0,0,720,900),false)
	draw_texture_rect(gradient(Color("191c1300"),Color("181b13ab"),Vector2.DOWN),Rect2(0,711,1600,189),false)
	draw_rect(Rect2(20,20,1560,860),Color("ffe5a887"),false,1.35)
	for dir in [-1,1]:
		for sign_y in [-1,1]:
			var at=Vector2(800+dir*780,450+sign_y*430)
			diamond(at.x,at.y,5,HONEY)
			sprig(at+Vector2(dir*-6,-sign_y*6),PI if dir>0 else 0,48,Color("f2d290"))
			sprig(at+Vector2(dir*-6,-sign_y*6),-sign_y*PI/2,48,Color("f2d290"))
	picture(crest,Rect2(50,67+sin(t*1.2)*2.5,580,308))
	center("F  O  L  D  L  I  G  H  T",334,392,23,Color("ffe0a0"),3,3)
	var last=store_cache_last()
	var first=last==0
	if first:
		title_choice("new","启 程",494,true)
		title_choice("slots","旅 行 存 档",574,false,"",not broken_slots.is_empty() or not maps.all(func(x):return x.is_empty()))
	else:
		var slot=maps[last-1]
		title_choice("resume:"+str(last),"继 续 旅 行",480,true,Book.CAST[slot.hero][0]+"    ·    第 %d 天"%slot.day)
		title_choice("new","新 的 旅 程",560)
		title_choice("slots","旅 行 存 档",631)
	title_choice("prefs","设 置",650 if first else 702)
	title_choice("exit","离 开",724 if first else 773)
	var i=0
	for option in [["guide","指南","magic12"],["badges","印记","magic0"],["audio","声音","magic11"]]:
		var x=1520-i*82
		var on=add_area(option[0],Rect2(x-34,43,68,86),option[1])
		mark_icon(option[2],Vector2(x,74),24 if not on else 28,on)
		var label=option[1] if option[0]!="audio" else ("静音" if app.muted else "声音")
		center(label,x,115,16,IVORY,1,4)
		i+=1
	var about=add_area("credits",Rect2(55,810,195,49))
	text("旅途鸣谢   ·   v"+str(ProjectSettings.get_setting("application/config/version")),65,836,16,HONEY if about else Color("f1d4a3"),-1,LEFT,0,2)
	draw_line(Vector2(1342,836),Vector2(1402,836),Color("f6deb1ab"),1.25,true)
	diamond(1409,836,3.8,IVORY)
	text("蜜枫河谷",1428,835,21,IVORY,-1,LEFT,2,3)

func store_cache_last()->int:
	var index=0
	var when=0.0
	for i in maps.size():
		if maps[i].is_empty() or maps[i].ended:continue
		if maps[i].stamp>when:
			index=i+1
			when=maps[i].stamp
	return index

func draw_slots():
	warm_fade()
	var choosing=screen=="choose"
	var r=Rect2(278,132,1044,636)
	topbar(r,"选择旅途" if choosing else "旅行存档","每个存档保留一座独立的山谷","stock23")
	for i in 3:
		var info=maps[i]
		var row=Rect2(324,251+149*i,952,130)
		var empty=info.is_empty()
		var broken=(i+1) in broken_slots
		var available=choosing or (not empty and not info.ended)
		var key=("choose:" if choosing else "resume:")+str(i+1)
		var on=add_area(key,row) and available
		slab(row,Color("ffefc9") if on else Color("edd4a4"),7,RED if on else LINE,2 if on else 1)
		var y=row.get_center().y
		center("0"+str(i+1),374,y,30,MUTE,3)
		draw_line(Vector2(420,y-42),Vector2(420,y+42),LINE,1)
		if broken:
			stamp("stock23",497,y,71,Color(1,1,1,.59))
			text("无法读取这封信",580,y-15,25,RED,-1,LEFT,2)
			text("当前进度和备份均不可用。覆盖前请先留存原文件。",581,y+24,17,MUTE)
		elif empty:
			stamp("stock23",497,y,71,Color(1,1,1,.59))
			text("一封尚未寄出的信",580,y-15,25,INK,-1,LEFT,2)
			text("空白旅途",581,y+24,18,MUTE)
		else:
			stamp("cast"+str(info.hero),499,y,110)
			var state="已结束" if info.ended else ("灯塔已亮" if info.won else "旅行中")
			if info.has("excursion"):state="远行中"
			text(Book.CAST[info.hero][0]+"    第 %d 天"%info.day+("   ·   将从备份恢复" if info.get("backup",false) else ""),573,y-21,24,INK,-1,LEFT,2)
			text("  ·  ".join([Book.DIFFICULTIES[info.mode],Book.SEASONS[info.season],Book.REGIONS[info.region],state]),575,y+17,18,MUTE)
			text("种子  "+str(info.seed)+("    ·    "+game.LETTERS[info.excursion][0] if info.has("excursion") else ""),575,y+44,14,MUTE)
		var word="使用" if choosing else "继续"
		if (not empty or broken) and choosing:word="另起新篇"
		if available:button(key,word,Rect2(1082,y-25,161,50),1 if choosing and (not empty or broken) else 0)
		elif broken:text("读取失败",1072,y,19,RED,178,CENTER)
		elif not empty:text("旅程已落幕",1072,y,19,MUTE,178,CENTER)
	center("新旅程覆盖已有进度前会再次确认。" if choosing else "每次清晨、重要事件以及返回封面时自动保存。",800,723,17,MUTE)

func draw_pick():
	warm_fade(0.65)
	var r=Rect2(110,56,1380,789)
	topbar(r,"选择旅人","十二段不同的来路，走进同一片山谷。","stock23")
	var h=Book.CAST[hero_index]
	slab(Rect2(140,158,522,660),Color("ead09b"),7,Color("c79b59"),1)
	slab(Rect2(155,174,492,629),Color.TRANSPARENT,5,Color("b48852"),1)
	center(h[1],402,223,21,RED,2)
	rule(282,252,240)
	var p=Vector2(399,379+sin(t*2.3)*3)
	dot(p,111,Color("f7e3b8"),Color("d7ae69"),2.0)
	draw_arc(p,101,0,TAU,100,Color("cc9d61"),1.2,true)
	sprig(Vector2(311,463),-2.18,81,TEAL)
	sprig(Vector2(487,463),-0.98,81,TEAL)
	stamp("cast"+str(hero_index),p.x,p.y-3,243)
	center(h[0],400,539,34,INK,2)
	center("“"+h[8]+"”",401,582,17,MUTE,2)
	line(183,610,433)
	center(h[5],400,643,22,RED,1)
	para(h[6],189,678,420,18,INK,27,0,CENTER)
	for i in 3:
		var x=248+i*152
		stamp("magic"+str(i+9),x-34,758,36)
		center(str(h[2+i]),x+16,758,23,INK,3)
	text("旅 人 名 册",703,186,22,PINE,-1,LEFT,2)
	text("第 %02d / 12 位" % (hero_index+1),1245,185,17,MUTE,187,RIGHT)
	for i in 12:
		var cell=Rect2(701+(i%4)*188,220+floori(i/4.)*148,172,136)
		var on=add_area("hero:"+str(i),cell)
		var a=i==hero_index
		slab(cell,Color("ffe6ac") if on else (Color("f4c775") if a else Color("f0d6a6")),7,RED if a else (BRASS if on else Color("c59f65")),3 if a else 1)
		if a:
			slab(cell.grow(-6),Color.TRANSPARENT,3,Color("d0723a"),1)
			diamond(cell.end.x-17,cell.position.y+16,6.8,RED)
		var xy=cell.get_center()
		stamp("cast"+str(i),xy.x,xy.y-15,96 if not on else 100)
		center(Book.CAST[i][0],xy.x,xy.y+47,18,RED if a else INK,1)
	text("随身携带",704,685,17,MUTE,-1,LEFT,1)
	var col=0
	for key in h[7]:
		var pos=Vector2(829+col*85,685)
		stamp(game.book.items[key].icon,pos.x,pos.y,37)
		text("×"+str(h[7][key]),pos.x+20,pos.y+6,14,MUTE)
		add_area("info:"+key,Rect2(pos-Vector2(21,21),Vector2(66,44)),game.book.title(key))
		col+=1
	var talent=game.TALENTS[hero_index]
	stamp(talent[2],730,760,51)
	text(talent[0]+"  ·  "+app.key_name("talent"),770,746,19,PINE,-1,LEFT,2)
	text("悬停查看本领    /    ←  → 切换旅人",770,779,16,MUTE)
	add_area("info:talent",Rect2(701,725,421,73),talent[0]+"   ·   "+str(talent[3])+" 秒\n"+talent[1])
	button("to_world","选择旅途",Rect2(1154,728,282,70),1,true,24,"magic13")

func draw_setup():
	warm_fade()
	var r=Rect2(202,83,1196,735)
	topbar(r,"装好行囊","世界与生存规则","magic13")
	paper(Rect2(236,189,376,587),Color("eed19b"),5,false)
	var h=Book.CAST[hero_index]
	center("与 "+h[0]+" 同行",424,239,29,INK,2)
	rule(329,275,190)
	stamp("cast"+str(hero_index),424,404+sin(t*1.8)*2,217)
	center(Book.DIFFICULTIES[new_game.mode],424,557,25,RED,2)
	para(Book.MODES[new_game.mode],266,602,306,18,MUTE,29,0,CENTER)
	button("to_pick","更换旅人",Rect2(300,689,248,54),2)
	var rows=[
		["mode","生存方式",Book.DIFFICULTIES],
		["first","起始季节",Book.SEASONS],
		["length","每季天数",["3 天","6 天","10 天"]],
		["pace","一日时长",["3 分钟","4 分 30 秒","7 分钟"]],
		["rich","物资密度",["稀疏","自然","繁盛"]],
		["raids","狼群来袭",["关闭","开启"]],
		["seasonal","守护神龛",["自由挑战","随季开启"]]
	]
	var y=220
	for row in rows:
		text(row[1],664,y,20,INK,-1,LEFT,1)
		var w=542./row[2].size()
		for j in row[2].size():
			var v=int(new_game[row[0]])==j
			button("set:"+row[0]+":"+str(j),row[2][j],Rect2(798+w*j,y-23,w-11,45),0 if v else 2,true,18)
		y+=59
	text("世界种子",664,y,20,INK,-1,LEFT,1)
	var field=Rect2(798,y-23,364,48)
	var on=add_area("seed",field,"点击后输入数字，回车确认")
	slab(field,CREAM,5,RED if on or field_seed else LINE,2)
	var val=seed_text+("│" if fmod(t,1.0)<0.5 else "") if field_seed else str(new_game.seed)
	text(val,818,y,22,INK,-1,LEFT,3)
	button("shuffle","换一片山谷",Rect2(1175,y-23,154,45),2,true,17)
	line(662,683,667)
	para("神龛随季节开放，备齐供礼也可以提前挑战。" if new_game.seasonal else "神龛随时可挑战，四时依旧轮替。",664,717,329,17,MUTE,27)
	button("start","踏上旅程",Rect2(1030,702,299,62),1,true,24,"tools11")


func draw_pause():
	warm_fade()
	var rect=Rect2(520,118,560,663)
	paper(rect)
	center("暂歇片刻",800,191,37,PINE,2)
	rule(648,234,304)
	center("%s  ·  第 %d 天  ·  %s"%[game.hero[0],game.day(),Book.REGIONS[game.region(game.s.pos)]],800,270,19,MUTE)
	button("close","继续旅行",Rect2(614,312,372,59),1,true,22)
	button("save","保存进度",Rect2(614,393,372,57))
	button("guide","生存指南",Rect2(614,467,372,57))
	button("prefs","设置",Rect2(614,541,372,57))
	button("return","保存并返回封面",Rect2(614,615,372,57),2)
	center("存档  %02d    ·    世界种子  %d"%[save_index,game.s.seed],800,725,17,MUTE)
	cross_btn("close",1030,169)

func draw_prompt():
	warm_fade(.66)
	paper(Rect2(482,261,636,378))
	stamp("stock23",800,327,75)
	center("请确认",800,395,31,PINE,2)
	para(upload_prompt,544,450,492,21,INK,33,0,CENTER)
	button("close","取消",Rect2(551,535,218,57),2)
	button("accept","确认",Rect2(829,535,218,57),1)

func draw_prefs():
	warm_fade()
	var rect=Rect2(295,76,1010,748)
	topbar(rect,"旅途设置","即时生效，自动保留","magic15")
	for i in 3:link("pref_tab:"+str(i),["画面与声音","游玩偏好","按键设置"][i],Rect2(346+i*304,182,288,49),prefs_tab==i)
	line(346,251,906)
	if prefs_tab==0:
		for i in 4:
			var key=["music","fx","tilt","shake"][i]
			var y=294+61*i
			text(["音乐音量","音效音量","景深强度","受击震动"][i],368,y,21,INK,-1,LEFT,1)
			var r=Rect2(646,y-17,454,35)
			var on=add_area("slide:"+key,r.grow(9))
			progress_bar(Rect2(646,y-6,454,12),cfg[key],RED if on else TEAL,Color("bd9765"))
			dot(Vector2(646+454*cfg[key],y),12,HONEY if on else PAPER,PINE,2.5)
			text("%d%%"%roundi(cfg[key]*100),1123,y,20,INK,97,RIGHT,1)
		line(369,519,851)
		for i in 3:
			var p=[["quality","画质",["轻量","标准","精细"]],["fullscreen","显示方式",["窗口","全屏"]],["vsync","垂直同步",["关闭","开启"]]][i]
			var y=564+i*62
			text(p[1],369,y,21,INK,-1,LEFT,1)
			var size=587.0/p[2].size()
			for j in p[2].size():
				button("pref:"+p[0]+":"+str(j),p[2][j],Rect2(646+size*j,y-20,size-12,40),0 if int(cfg[p[0]])==j else 2,true,17)
	elif prefs_tab==1:
		for i in 5:
			var p=[["labels","交互提示","在附近物品上方显示操作与名称。"],["auto","自动装备","制作后装备到空槽，损坏时换同款，入夜自动开灯。"],["hold","连续采集","按住交互键，自动收集近处可采材料。"],["hints","旅途提示","在画面右侧显示当前建议与操作提示。"],["showfps","帧率","在画面边缘显示实时帧率。"]][i]
			var y=304+87*i
			text(p[1],371,y-6,22,INK,-1,LEFT,1)
			text(p[2],371,y+24,17,MUTE)
			button("pref:"+p[0]+":"+str(1-int(cfg[p[0]])),"开启" if cfg[p[0]] else "关闭",Rect2(1059,y-18,162,46),0 if cfg[p[0]] else 2,true,19)
	else:
		var labels=app.ACTIONS
		var keys=labels.keys()
		for i in keys.size():
			var x=360+int(i/9.0)*454
			var y=288+(i%9)*47
			var k=keys[i]
			text(labels[k][0],x,y,19,INK)
			button("bind:"+k,"按下新键" if rebind==k else app.key_name(k),Rect2(x+180,y-19,205,39),1 if rebind==k else 2,true,17)
		center("点选按键后按下新键，Esc 取消。重复键会互换。",800,711,16,MUTE)
	button("defaults","恢复默认",Rect2(369,748,180,45),2,true,17)
	button("close","完成",Rect2(1029,742,196,51),1,true,20)

func draw_death():
	warm_fade(.73)
	var s=game.s
	var hard=s.ended
	var rect=Rect2(422,134,756,630)
	paper(rect)
	stamp("magic3" if hard else "tools11",800,234,108)
	center("孤灯已熄" if hard else "在火光中醒来",800,332,37,PINE,2)
	rule(588,382,424)
	center("%s  ·  第 %d 天  ·  因%s倒下"%[game.hero[0],game.day(),s.cause],800,429,21,RED,1)
	var story="这本手记已经合上，属于你的旅途印记仍会保留。"
	if not hard:
		story="贴身装备与灯芯还在。打开地图，寻找包裹图案，取回其余随身物品。" if s.mode==1 and s.grave!=game.NO_POINT else "你的行囊安然无恙。余光会守护你片刻，趁现在备好食物和火种。"
	para(story,520,488,552,20,INK,33,0,CENTER)
	center("行走 %d 米     采集 %d 次     击败 %d 只     建造 %d 处"%[s.stats.distance,s.stats.harvest,s.stats.kills,s.stats.build],800,585,18,MUTE)
	button("return","回到封面",Rect2(506,646,261,63),2)
	button("new" if hard else "close","新的旅程" if hard else "起身",Rect2(821,646,262,63),1)
func draw_ending():
	warm_fade(0.71)
	var r=Rect2(324,98,952,704)
	paper(r)
	for i in 4:stamp("magic"+str(i),642+i*106,209+sin(t*2+i)*6,83)
	center("来自山谷另一端的信",800,320,38,PINE,2)
	rule(609,365,382)
	text("亲爱的"+game.hero[0]+"，",488,425,24,INK,-1,LEFT,2)
	para("今晚，我们终于看到了河湾的灯。隔着四座山，它小得像针脚。孩子们怕你找不到回来的路，也把窗边的灯一盏盏点亮了。\n\n山谷还会下雪。什么时候回来都好。",490,481,620,22,INK,33,2)
	text("—— 等你的人",922,645,22,MUTE,-1,LEFT,2)
	button("return","保存并返回",Rect2(511,695,265,60),2)
	button("close","留在山谷",Rect2(826,695,264,60),1)

func draw_badges():
	warm_fade()
	var r=Rect2(152,74,1296,750)
	topbar(r,"旅途印记","跨旅程珍藏    %d / %d"%[store.history.size(),game.book.achievements.size()],"magic0")
	var i=0
	for id in game.book.achievements:
		var a=game.book.achievements[id]
		var done=store.history.has(id)
		var x=186+309*(i%4)
		var y=187+122*floori(i/4.)
		slab(Rect2(x,y,299,113),Color("ffefbb") if done else Color("e7d2a9"),6,BRASS if done else Color("c2a272"),1)
		stamp(a[2],x+53,y+54,72,Color.WHITE if done else Color(.65,.55,.44,.55))
		text(a[0],x+108,y+34,22,RED if done else MUTE,-1,LEFT,2)
		para(a[1],x+108,y+68,171,16,MUTE,22)
		if done:diamond(x+269,y+28,6,RED)
		i+=1

func draw_credits():
	warm_fade()
	var r=Rect2(396,87,808,726)
	topbar(r,"旅途鸣谢","F O L D L I G H T     /     "+str(ProjectSettings.get_setting("application/config/version")),"magic5")
	picture(crest,Rect2(555,184,490,206))
	rule(648,421,304)
	center("献给每一个在天黑以前，想要点一盏灯的人。",800,470,22,PINE,2)
	center("纸艺插画  ·  生成式图像与程序化场景",800,534,18,MUTE)
	center("字形  ·  Noto Serif SC   /   Noto Sans SC",800,575,18,MUTE)
	center("声音  ·  原创合成器乐与环境音效",800,616,18,MUTE)
	center("Godot Engine 4.8   ·   MIT License",800,655,18,MUTE)
	center("Godot Engine contributors   ·   godotengine.org/license",800,690,15,MUTE)
	button("close","返回",Rect2(683,728,234,51),0)
