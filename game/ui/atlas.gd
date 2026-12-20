extends "res://ui/satchel.gd"
const MAP_RECT=Rect2(192,164,730,636)
const HINTS=["雾杉林深处，西北方向","越过北面的积雪线","流金沙原的西南部","进入洞窟后向东北走"]
const LORE=[
	"河的尽头有座塔，每到秋天，灯塔看守就把一年的信送出去。可是风把四枚灯芯吹散了。到桥北找长灯塔，追寻四方守护者。",
	"木工台能把河谷变成家。火堆和驿馆都能度过黑夜。和村民交换物资，换好衣物，再踏入下一个季节。",
	"走近神龛，主动唤醒守护者。注意它脚下的红圈。你可以暂时撤退，再带着护甲、药膏和更锋利的武器回来。"
]

const CHART_RES=400
var chart_image:Image
var chart_cells={}
var waiting_cells:Array=[]
var chart_population:=-1
var chart_ink:=[]
var chart_update:=false
var chart_layer:=0

func refresh_chart(limit:=0):
	var g=game
	var s=g.s
	var key=str(s.seed,"_",s.level,"_",g.season())
	if chart_key!=key:
		chart_key=key
		chart_cells.clear()
		waiting_cells.clear()
		chart_population=-1
		chart_ink.clear()
		for hex in g.REGION_COLORS:chart_ink.append(Color(hex))
		chart_image=Image.create(CHART_RES,CHART_RES,false,Image.FORMAT_RGB8)
		chart_image.fill(Color("e4c997"))
		for i in range(0,CHART_RES,20):
			chart_image.fill_rect(Rect2i(i,0,1,CHART_RES),Color("d6bb89"))
			chart_image.fill_rect(Rect2i(0,i,CHART_RES,1),Color("d6bb89"))
		chart_update=true
	if chart_population!=g.world.seen.size():
		chart_population=g.world.seen.size()
		for at in g.world.seen:
			if not chart_cells.has(at):
				chart_cells[at]=true
				waiting_cells.append(at)
	var max_cells=waiting_cells.size() if limit==0 else mini(limit,waiting_cells.size())
	for j in max_cells:fill_cell(waiting_cells.pop_back())
	if max_cells:chart_update=true
	if limit==0 and chart_update:
		# Only upload the atlas on a frame when the chart is actually visible.
		if chart:chart.update(chart_image)
		else:chart=ImageTexture.create_from_image(chart_image)
		chart_update=false

func fill_cell(at:Vector2i):
	var g=game
	var below=g.s.level==1
	var winter=g.season()==1
	var width=g.boundary()*2.0/CHART_RES
	var corner=Vector2(at)*g.TILE
	var top=Vector2i(((corner+Vector2.ONE*g.boundary())/width-Vector2.ONE*.5).ceil())
	var bottom=Vector2i(((corner+Vector2.ONE*(g.boundary()+g.TILE))/width-Vector2.ONE*.5).ceil())
	var ink=RandomNumberGenerator.new()
	ink.seed=int(at.x*15731+at.y*1949+17)
	for y in range(maxi(0,top.y),mini(CHART_RES,bottom.y)):
		for x in range(maxi(0,top.x),mini(CHART_RES,bottom.x)):
			var p=(Vector2(x,y)-Vector2.ONE*(CHART_RES*.5-.5))*width
			var col:Color=chart_ink[g.region(p)]
			if not below:
				if winter:col=col.lerp(Color("d9e2e0"),.40)
				if g.road_dist(p)<1.0:col=Color("fedba1")
				var wet=g.wet_land(p)
				if wet<.18:col=Color("eca958")
				if wet<0:col=Color("3e9286")
				if g.bridge_near(p)!=1000:col=Color("9f5936")
			if x%10==0 or y%10==0:col=col.darkened(.04)
			chart_image.set_pixel(x,y,col.lightened(ink.randf_range(-.059,.059)))

func map_unit()->float:return MAP_RECT.size.y/(2.0*game.boundary())*map_zoom
func chart_to_view(p:Vector2)->Vector2:return MAP_RECT.get_center()+(p-map_pos)*map_unit()
func view_to_chart(p:Vector2)->Vector2:return map_pos+(p-MAP_RECT.get_center())/map_unit()
func clamp_map():
	var bounds=Vector2.ONE*game.boundary()
	var limit=(bounds-MAP_RECT.size*0.5/map_unit()).max(Vector2.ZERO)
	map_pos=map_pos.clamp(-limit,limit)
func pin(p:Vector2):
	if maxf(absf(p.x),absf(p.y))>game.boundary():return
	game.s.pins[game.s.level]=p
	game.sound.emit("page")

func draw_chart():
	warm_fade(.54)
	refresh_chart()
	var s=game.s
	var r=Rect2(135,48,1330,804)
	topbar(r,"群岛航图" if game.at_sea() else ("山谷地图" if not s.level else "洞窟地图"),"滚轮缩放  ·  拖动平移  ·  点击标记  ·  右键清除","magic13")
	var inner=MAP_RECT
	slab(inner.grow(7),Color("a87c49"),5,Color("77512b"),2)
	slab(inner,Color("e7ca94"),1)
	var bounds=Vector2.ONE*game.boundary()
	var a=chart_to_view(-bounds)
	var b=chart_to_view(bounds)
	var whole=Rect2(a,b-a)
	var view=whole.intersection(inner)
	var pix=chart.get_size()/whole.size
	draw_texture_rect_region(chart,view,Rect2((view.position-whole.position)*pix,view.size*pix))
	texture_grain(inner,.76)
	add_area("map_field",inner)
	var waypoint=s.pins[s.level]
	if waypoint!=game.NO_POINT:
		var seg=Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([chart_to_view(s.pos),chart_to_view(waypoint)]),PackedVector2Array([inner.position,Vector2(inner.end.x,inner.position.y),inner.end,Vector2(inner.position.x,inner.end.y)]))
		for pair in seg:
			if pair.size()>1:draw_dashed_line(pair[0],pair[-1],Color("93381ecf"),2.35,7)
	for o_id in game.world.landmarks:
		var o=game.obj(o_id)
		if o.is_empty() or o.k in ["wall","door","masonry","sprout","spike","grave"]:continue
		if o.k=="reef":continue
		var known=game.is_seen(o.p)
		var deposit=o.k in ["hive","web","cache","nest","ore","crystal"]
		if not known and o.k not in ["gate","shrine","tower","exit","beaconhouse","shipbell","boathouse","lifering"]:continue
		if deposit and (chart_layer!=1 or o.ready>s.time):continue
		if chart_layer==2 and not o.k in ["inn","gate","exit","tower","shrine"]:continue
		var xy=chart_to_view(o.p)
		if not inner.grow(-14).has_point(xy):continue
		if not known:
			dot(xy,10.8,Color("f7e3b8cc"),Color("8c623a"),1)
			stamp(game.appearance(o),xy.x,xy.y,19,Color(1,1,1,.72))
		elif deposit:
			dot(xy,9.8,Color("fbeaaf"),MUTE,1)
			stamp(game.appearance(o),xy.x,xy.y,18)
		elif o.k in ["inn","tower","gate","shrine","exit","warp","fire","hearth","tent","homehut","beaconhouse","shipbell","boathouse","lifering"]:
			dot(xy,12.5,IVORY,Color("603916"),1.3)
			stamp(game.appearance(o),xy.x,xy.y,22)
		else:diamond(xy.x,xy.y,3.8,PINE)
		if cursor.distance_to(xy)<13:
			tip=game.display_name(o)
			over="map_field"
	if chart_layer==2:
		for m in game.world.mobs.values():
			if m.k!="folk":continue
			var xy=chart_to_view(m.p)
			if not inner.grow(-18).has_point(xy):continue
			var met=s.bonds.get(m.folk,{}).get("met",false)
			dot(xy,15.2,IVORY,TEAL if met else BRASS,2)
			stamp("folk"+str(m.folk),xy.x,xy.y,27)
			if cursor.distance_to(xy)<16:
				tip=game.display_name(m)+"  ·  "+Book.Almanac.FOLK[m.folk][1]
				over="map_field"
	for id in game.world.managed:
		var o=game.obj(id)
		if o.get("k","")!="grave":continue
		var p=chart_to_view(o.p)
		if inner.grow(-18).has_point(p):
			dot(p,17,IVORY,RED,2)
			stamp("village8",p.x,p.y,27)
	if s.level==0 and s.home!=game.NO_POINT and not game.at_sea():
		var h=chart_to_view(s.home)
		if inner.grow(-16).has_point(h):mark_icon("magic4",h,13.5)
	var player=chart_to_view(s.pos)
	if inner.grow(-13).has_point(player):
		dot(player,13,DEEP,IVORY,2)
		var dir=Vector2(sin(stage.angle),cos(stage.angle))*-1
		var l=dir.orthogonal()
		fill_poly([player+dir*12,player-dir*6+l*7,player-dir*3,player-dir*6-l*7],HONEY)
	var marker=s.pins[s.level]
	if marker!=game.NO_POINT:
		var p=chart_to_view(marker)
		if inner.grow(-18).has_point(p):
			dot(p,12,RED,IVORY,2.0)
			diamond(p.x,p.y,4.5,HONEY)
	dot(Vector2(237,210),30,Color("f9e4b9ce"),MUTE,1)
	center("北",237,202,17,INK,2)
	fill_poly([Vector2(237,211),Vector2(228,228),Vector2(237,225),Vector2(246,228)],RED)
	slab(Rect2(212,743,140,38),PANEL,6)
	center("比例  %.1f ×" % map_zoom,282,762,17,IVORY,1)
	button("map_home","定位自己",Rect2(758,733,146,48),0,true,17)
	var sx=967
	text(Book.REGIONS[game.region(s.pos)],sx,190,31,PINE,-1,LEFT,2)
	text("第 %d 天   ·   %s   ·   %s"%[game.day(),Book.SEASONS[game.season()],game.phase()],sx,234,19,MUTE)
	line(sx,270,444)
	var targets=[]
	if game.traveling():
		targets=game.guide_targets()
	elif s.level:
		targets=[["矿洞出口",game.CAVE_EXIT,"village5"],[game.shrine_label(3),game.SHRINES[3],"magic3"]]
	else:
		targets=[["河湾驿馆",Vector2(-3.94,-10.94),"village0"],["长灯塔",game.TOWER,"village3"],["墨晶洞窟",game.shrine_route(3),"village4"]]
		for i in 3:targets.append([game.shrine_label(i),game.SHRINES[i],"magic"+str(i)])
	if s.grave_level==s.level and s.grave!=game.NO_POINT:targets.push_front(["遗留行囊",s.grave,"village8"])
	map_marker={}
	for i in targets.size():
		var item=targets[i]
		map_marker[i]=item[1]
		var box=Rect2(sx,292+i*56,441,49)
		var on=add_area("map_to:"+str(i),box,"在地图上标记目的地")
		if on or item[1]==marker:slab(box,INSET,5,BRASS,1)
		stamp(item[2],sx+27,box.get_center().y,38)
		text(item[0],sx+69,box.get_center().y,19,RED if on else INK,-1,LEFT,1)
		text("%d 米"%roundi(item[1].distance_to(s.pos)),sx+264,box.get_center().y,17,MUTE,152,RIGHT)
	line(sx,695,444)
	if marker!=game.NO_POINT:
		text("离路标 %d 米"%roundi(marker.distance_to(s.pos)),sx,742,17,PINE,-1,LEFT,1)
		button("unpin","清除",Rect2(1113,718,88,48),2,true,17)
		button("travel_pin","沿路前往",Rect2(1215,716,185,52),1,true,18,"magic13","按方向键或 Esc 停下，遇袭也会停步")
	else:para("选择上方地点，或在地图上单击，返回山谷后会显示路标方向。",sx,740,410,18,MUTE,28)
	if game.traveling() and chart_layer==2:chart_layer=0
	for i in (2 if game.traveling() else 3):
		link("map_layer:"+str(i),["地标","物产","村民"][i],Rect2(203+98*i,806,92,36),i==chart_layer,false,16)
	text(["浅色区域尚未探索","显示矿脉与巢穴","显示十二位村民所在的区域"][chart_layer],529,825,15,MUTE)

func far_page(): pass

func draw_guide():
	warm_fade(.66)
	var r=Rect2(160,68,1280,764)
	topbar(r,"野外手记","沿路翻阅，随时暂停","magic12")
	var tabs=["生存指南","长灯来信","旅途记事","物品图鉴","行囊印记","投递簿","远山来信"]
	var shown=[0,6,2,3,4] if game.traveling() else [0,1,2,3,4,5,6]
	if not app.playing:shown=[0]
	var tab_w=minf(215.,1187./shown.size())
	for j in shown.size():
		var i=shown[j]
		link("book_tab:"+str(i),tabs[i],Rect2(211+j*tab_w,174,tab_w-11.,46),book_tab==i,false,19)
	line(213,241,1175)
	if book_tab==0:guide_content()
	elif book_tab==1:mission_content()
	elif book_tab==2:history_content()
	elif book_tab==3:codex_content()
	elif book_tab==4:stats_content()
	elif book_tab==5:postal_content()
	elif book_tab==6:far_page()
func guide_content():
	for i in Book.GUIDE.size():
		var row=Rect2(210,253+i*34,289,33)
		var on=add_area("chapter:"+str(i),row)
		if on or i==page_idx:slab(row,PINE if i==page_idx else INSET,6)
		text("%02d"%(i+1),235,row.get_center().y,18,HONEY if i==page_idx else MUTE,-1,LEFT,3)
		text(Book.GUIDE[i][0],288,row.get_center().y,20,IVORY if i==page_idx else INK,-1,LEFT,1)
	draw_line(Vector2(527,266),Vector2(527,756),LINE,1.2,true)
	var topic=Book.GUIDE[page_idx]
	var art_id=["tools0","tools11","sites2","sites5","tools5","magic1","magic13","village3","works1","larder5","works14","wilder15","stock24","tide4","pasture0"][page_idx]
	stamp(art_id,651,336,118)
	text(topic[0],769,316,34,PINE,-1,LEFT,2)
	text("折野长灯  /  生存指南   %02d"%[page_idx+1],772,365,16,MUTE)
	var y=437
	for j in [1,2]:
		var para_text=topic[j]
		if not cfg.keys.is_empty():para_text=app.convert_guide(para_text)
		y=para(para_text,607,y,715,22,INK,37)+29
	var h=742
	if page_idx>0:button("chapter:"+str(page_idx-1),"上一页",Rect2(607,h-24,155,48),2,true,18)
	if page_idx<Book.GUIDE.size()-1:button("chapter:"+str(page_idx+1),"下一页",Rect2(1168,h-24,155,48),0,true,18)
	center("%d / %d"%[page_idx+1,Book.GUIDE.size()],963,h,17,MUTE,3)
func mission_content():
	stamp("village3",381,448,303)
	center("河湾长灯塔",379,633,26,PINE,2)
	center("灯芯  %d / 4"%game.s.bosses.size(),379,683,19,RED,1)
	if game.s.bosses.size()==4 and not game.s.won:
		button("hint:nav_exit" if game.s.level else "hint:nav_tower","标记洞口" if game.s.level else "标记长灯塔",Rect2(274,721,209,50))
	else:button("map","查看地图",Rect2(274,721,209,50))
	para(LORE[0] if not game.s.won else "塔顶又亮起了光。翻过这页手记，去山谷里找到更多四季留下的故事。",600,293,730,21,INK,34)
	for i in 4:
		var y=436+70*i
		var done=game.s.bosses.has(Book.BOSS[i])
		stamp("magic"+str(i),628,y,53)
		text(Book.GOALS[i]+"  ·  "+game.book.title(Book.BOSS[i]),683,y-10,20,PINE,-1,LEFT,1)
		if done:
			text("已取回",996,y-10,18,TEAL)
			text("灯芯已归位" if game.s.won else "已放入行囊",684,y+15,16,TEAL)
			continue
		var awake=not game.shrine_guardian(i).is_empty()
		var cross_layer=(game.s.level==1)!=(i==3)
		var label="标记洞口" if cross_layer else ("追踪位置" if awake else "标记神龛")
		button("shrine_pin:"+str(i),label,Rect2(1211,y-21,145,43),0,true,16)
		text("守护者已苏醒" if awake else HINTS[i],985,y-10,17,RED if awake else MUTE,215)
		var note="标记守护者当前位置" if awake else game.offering_text(i)
		text(note,684,y+15,16,TEAL if awake or game.season_open(i) else RED)
	line(602,689,735)
	var tip=LORE[2]
	if game.s.won:tip="长灯已亮。还可以在塔下接取远行来信，或带三枚星晶去挑战踏云赤龙。"
	elif game.s.bosses.size()==4:tip="四枚灯芯都在行囊中。回到河湾北岸，靠近长灯塔，选择「点亮长灯」。"
	else:tip+="  跨越地表与地下时先标记洞口，穿过后再标记神龛。"
	para(tip,601,726,724,17,MUTE,27)
func history_content():
	var y=287
	var entries=game.s.journal
	var first=page_idx*9
	for i in range(first,mini(first+9,entries.size())):
		text("第 %d 天"%entries[i][0],241,y,18,RED,-1,LEFT,1)
		text(entries[i][1],395,y,20,INK)
		line(242,y+26,1098,Color("d0ad78"))
		y+=49
	if first>0:button("page:"+str(page_idx-1),"上一页",Rect2(247,746,152,46),2,true,18)
	if first+9<entries.size():button("page:"+str(page_idx+1),"下一页",Rect2(1192,746,152,46),0,true,18)
	center("行走 %d 米    采集 %d 次    击败 %d 只"%[game.s.stats.distance,game.s.stats.harvest,game.s.stats.kills],800,767,17,MUTE)
func codex_content():
	var all=game.book.items.keys()
	var n=0
	for i in range(page_idx*32,mini(page_idx*32+32,all.size())):
		var id=all[i]
		var it=game.book.items[id]
		var p=Vector2(276+(n%8)*149,313+floori(n/8.)*113)
		n+=1
		var seen=game.s.records.has(id)
		var on=add_area("info:"+id,Rect2(p.x-64,p.y-44,128,100),it.label+"\n"+it.note)
		stamp(it.icon,p.x,p.y,73 if on else 63,Color.WHITE if seen else Color(.67,.60,.5,.61))
		center(it.label,p.x,p.y+47,17,RED if on else (INK if seen else MUTE),1)
	if page_idx>0:button("page:"+str(page_idx-1),"上一页",Rect2(247,740,150,48),2,true,18)
	if (page_idx+1)*32<all.size():button("page:"+str(page_idx+1),"下一页",Rect2(1192,740,150,48),0,true,18)
	center("已找到 %d / %d   ·   悬停查看用途"%[game.s.records.size(),all.size()],800,766,17,MUTE)
func stats_content():
	var n=0
	for key in game.book.achievements:
		var a=game.book.achievements[key]
		var x=237+(n%4)*291
		var y=303+floori(n/4.0)*99
		var done=game.s.done.has(key)
		stamp(a[2],x+21,y,62,Color.WHITE if done else Color(.7,.66,.5,.52))
		text(a[0],x+68,y-17,20,INK if done else MUTE,-1,LEFT,1)
		text(("第 %d 天"%game.s.done[key]) if done else a[1],x+68,y+20,15,TEAL if done else MUTE)
		n+=1
	center("本次旅途已获得 %d 枚印记"%game.s.done.size(),800,767,17,PINE,1)


var post_select:=0
func current_letter():
	var mem=game.s.mail
	if mem.active>=0:
		post_select=mem.active
		return
	for i in Book.Almanac.MAIL.size():
		if not mem.done.has(i):
			post_select=i
			return
func postal_content():
	var mem=game.s.mail
	var people=Book.Almanac.FOLK
	var letters=Book.Almanac.MAIL
	for i in letters.size():
		var row=Rect2(207,265+i*43,372,39)
		var it=letters[i]
		var on=add_area("letter_for:"+str(i),row)
		var selected_letter=post_select==i
		if on or selected_letter:slab(row,PINE if selected_letter else INSET,5)
		text("%02d"%(i+1),224,row.get_center().y,15,HONEY if selected_letter else MUTE,-1,LEFT,3)
		text(it[2],274,row.get_center().y,18,IVORY if selected_letter else INK,-1,LEFT,1)
		var status="送达" if mem.done.has(i) else ("在途" if mem.active==i else "待取")
		text(status,478,row.get_center().y,16,HONEY if selected_letter else (TEAL if mem.done.has(i) else (RED if mem.active==i else MUTE)),76,RIGHT)
	draw_line(Vector2(603,267),Vector2(603,776),LINE,1.4,true)
	var it=letters[post_select]
	var sent=mem.done.has(post_select)
	var carrying=mem.active==post_select
	var rec=people[it[1]]
	var writer=people[it[0]]
	stamp("folk"+str(it[1]),702,335,129)
	text(it[2],791,300,30,PINE,-1,LEFT,2)
	text(writer[0]+"  寄给  "+rec[0]+"    ·    "+Book.Almanac.RESIDENCE[it[1]],791,353,19,MUTE)
	para(it[3],664,436,675,21,INK,34,2)
	line(664,553,682)
	if sent:
		text("第 %d 天送达    ·    %s 的回话"%[mem.done[post_select],rec[0]],664,590,17,TEAL,-1,LEFT,1)
		para(it[4],664,634,671,19,MUTE,30)
	else:
		text("谢礼   "+game.book.material_text(it[5])+"   ·   交情 +1",664,596,18,TEAL,-1,LEFT,1)
		var help="在驿馆、摊位或信筒取信。信件不占行囊，每次只带一封。"
		if carrying:help="找到"+rec[0]+"，交谈时选择「递上来信」。可在驿馆或信筒将信退回。"
		elif mem.active>=0:help="正在送另一封信。可以先送达，或在驿馆、摊位与信筒退回。"
		para(help,664,640,666,18,MUTE,28)
	text("已送达   %d / 12"%mem.done.size(),664,738,19,PINE,-1,LEFT,1)
	if sent:
		para("邮路已通  ·  白天在地表行走加快 12%" if game.courier() else "送完十二封信，可获得永久的日间赶路加成。",873,731,466,17,RED,26)
	elif carrying:
		button("mail_return","退信",Rect2(950,709,150,54),2,game.post_near(),18)
		button("mail_track","标记收件人",Rect2(1113,709,218,54),0,true,18,"magic13")
	else:
		var available=game.post_near() and mem.active<0
		var label="领取并标记住处" if available else ("已有信件在途" if mem.active>=0 else "靠近驿馆或信筒领取")
		button("take_mail:"+str(post_select),label,Rect2(1037,709,295,54),1,available,18,"stock23")
