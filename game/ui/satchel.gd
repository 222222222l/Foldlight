extends "res://ui/title.gd"
var order_size:=1
var order_id:=""
var floor_open:=false
var floor_page:=0

func order_reset(id:String=""):
	order_id=id
	order_size=game.s.get("tracked_count",1) if id!="" and game.tracked_recipe()==id else 1

func which_item()->Dictionary:
	if bag_index<0:
		var pos=-bag_index-1
		return game.s.gear[Book.HOLDS[pos]] if pos<Book.HOLDS.size() else {}
	return game.s.bag[bag_index] if bag_index<game.size_bag() else {}
func describe(it:Dictionary)->String:
	if it.is_empty():return ""
	var spec=game.book.items[it.id]
	var detail=game.benefit(it.id,it.fresh<spec.life*game.day_len*0.25)
	var label=spec.label
	if it.n>1:label+=" ×"+str(it.n)
	if spec.wear>0:label+="   "+str(ceili(it.dur))+"/"+str(spec.wear)
	if spec.life>0:label+="   新鲜度 %d%%"%clampi(ceili(it.fresh/(spec.life*game.day_len)*100),0,100)
	if detail!="":label+="\n"+detail
	return label+"\n"+spec.note

func item_cell(r:Rect2,it:Dictionary,key:String,choice:=false,number:="",lock:=false,icon:="",mini:=false):
	var on=add_area(key,r,describe(it)) if not lock else false
	var base=Color("dfc293") if not mini else Color("e4c595")
	if lock:base=Color("c8ae84")
	if on or choice:base=Color("ffdf92")
	var edge=RED if choice else (BRASS if on else Color("ab804d"))
	var m=r.get_center()
	slab(r,base,7,edge,3 if choice else 1)
	if not lock:slab(r.grow(-3),Color.TRANSPARENT,5,Color("ffe5ad96"),1)
	if not lock and not it.is_empty():
		var spec=game.book.items[it.id]
		var size=r.size.y*0.75 if r.size.y<82 else r.size.y*0.72
		stamp(spec.icon,m.x,m.y-1,size,Color(1.0,1.0,1.0,0.38 if dragging and pressed==key else 1.0))
		if it.n>1:text(it.n,r.position.x+3,r.end.y-15,17,IVORY,r.size.x-11,RIGHT,1,5)
		if spec.wear>0 or spec.life>0:
			var ratio=it.dur/float(spec.wear) if spec.wear>0 else it.fresh/(spec.life*game.day_len)
			progress_bar(Rect2(r.position.x+6,r.end.y-7,r.size.x-12,4.8),ratio,Color("67b964") if ratio>0.25 else Color("e75d3b"))
	elif lock:
		draw_arc(m+Vector2(0,-3),6,PI,TAU,20,Color("957047"),2.0,true)
		slab(Rect2(m.x-9,m.y-3,18,14),Color("a98454"),3)
	elif icon!="":
		stamp(icon,m.x,m.y,r.size.y*.58,Color(0.6,0.52,0.38,.40))
	elif number!="":
		center(number,m.x,m.y,18,Color("855d36a2"),3)
	else:diamond(m.x,m.y,3,Color("c09d68"))
	if number!="" and not it.is_empty():chip(number,r.position.x+10,r.position.y+9,18,18,IVORY,Color("553423"),12)

func gear_bar(x:float,y:float,d:float,step:float):
	for i in Book.HOLDS.size():
		var k=Book.HOLDS[i]
		var a=x+step*i
		var it=game.s.gear[k]
		item_cell(Rect2(a,y,d,d),it,"equip:"+str(i),bag_index==-1-i,"",false,["tools0","tools16","tools12","tools11","tools22"][i])
		center(Book.SLOTS[i],a+d*0.5,y+d+19,16,MUTE,1)

func bag_grid(x:float,y:float,side:float,spacing:float,key:String="item"):
	for i in 32:
		var a=x+i%8*spacing
		var b=y+floori(i/8.0)*spacing
		var lock=i>=game.size_bag()
		item_cell(Rect2(a,b,side,side),game.s.bag[i],key+":"+str(i),key=="item" and bag_index==i,str((i+1)%10) if i<10 else "",lock)

func item_desc(it:Dictionary,x:float,y:float,w:float):
	if it.is_empty():return
	var data=game.book.items[it.id]
	var d=game.benefit(it.id,it.fresh<data.life*game.day_len*.25)
	center(data.label,x+w*.5,y,28,INK,2)
	if d!="":center(d,x+w*.5,y+42,18,RED,1)
	elif data.slot!="":center(Book.SLOTS[Book.HOLDS.find(data.slot)]+"装备",x+w*.5,y+42,18,PINE,1)
	else:center("随身物品  ·  "+str(it.n)+" 份",x+w*.5,y+42,17,MUTE)
	para(data.note,x,y+90,w,19,MUTE,30,0,CENTER)
	if data.life>0 or data.wear>0:
		var measure_y=y+171
		var ratio=it.dur/float(data.wear) if data.wear>0 else it.fresh/(data.life*game.day_len)
		var title="耐久" if data.wear>0 else "新鲜度"
		if data.slot=="light":title="照明"
		var count=("%d / %d"%[ceili(it.dur),data.wear]) if data.wear>0 else ("%d%%"%ceili(ratio*100))
		if data.slot=="light":count=game.time_text(it.dur) if it.dur>0 else "已耗尽"
		text(title,x,measure_y,16,MUTE)
		text(count,x,measure_y,16,MUTE,w,RIGHT,1)
		progress_bar(Rect2(x,measure_y+20,w,9),ratio,TEAL if ratio>0.25 else RED,Color("cba672"))

func use_label(id:String)->String:
	var spec=game.book.items[id]
	if spec.slot!="":return "装备"
	if id in ["salve","tonic","blink","ward","spark","frost"]:return "使用"
	if id=="sap":return "给手灯添油"
	if spec.feed!=0:return "食用"
	if id=="cone":return "种下"
	if id=="trapkit":return "放置"
	if id=="letter":return "读信"
	return "查找用途"

func draw_bag():
	warm_fade()
	var s=game.s
	var r=Rect2(141,60,1318,778)
	topbar(r,"随身行囊","拖动整理物品，Shift 拖动拆分，右键直接使用","tools12")
	var x=184
	text("穿戴",x,180,21,PINE,-1,LEFT,1)
	line(x+68,180,645)
	gear_bar(190,212,83,146.0)
	var n=0
	for it in s.bag: n+=int(not it.is_empty())
	text("物品     %d / %d"%[n,game.size_bag()],x,367,20,PINE,-1,LEFT,1)
	var found=game.nearby_drops()
	var label="物品详情" if floor_open else ("脚边物品  %d"%found.size())
	button("floor",label,Rect2(367,346,188,41),1 if floor_open else 2,floor_open or not found.is_empty(),17,"","打开行囊可以拾取手边的物品。")
	stamp("stock21",601,367,30)
	text(game.count("coin"),627,367,18,MUTE,-1,LEFT,1)
	button("sort","整理",Rect2(770,346,136,41),2,true,18)
	bag_grid(184,406,82,92)
	text("数字 1–0 使用前十格物品",184,798,17,MUTE)
	text("制作更多物品  C",652,798,17,MUTE,254,RIGHT)
	var item=which_item()
	slab(Rect2(951,171,468,626),Color("ebce99"),9,Color("bd8f54"),1)
	if floor_open:
		draw_floor(found)
		return
	var cx=1185
	if item.is_empty():
		stamp("cast"+str(s.hero),cx,356,233)
		center(game.hero[0]+"  ·  "+game.hero[1],cx,519,27,INK,2)
		rule(cx-112,566,224)
		para(game.hero[6],997,620,375,19,MUTE,30,0,CENTER)
		center("点选物品查看说明",cx,746,18,PINE,1)
		return
	dot(Vector2(cx,298),93,Color("f9e7bc"),Color("cba573"),2.0)
	stamp(game.book.items[item.id].icon,cx,298,141)
	item_desc(item,999,425,372)
	if bag_index>=0:
		button("use:"+str(bag_index),use_label(item.id),Rect2(998,654,372,55),1)
		button("drop:"+str(bag_index),"丢一份",Rect2(998,726,178,44),2,not game.book.items[item.id].get("key",false),18)
		button("dropall:"+str(bag_index),"丢一叠",Rect2(1191,726,179,44),2,not game.book.items[item.id].get("key",false),18)
	else:
		button("unequip:"+str(-1-bag_index),"卸下装备",Rect2(998,654,372,55),1)
		if item.id=="lantern":button("oil","松脂添油",Rect2(998,726,179,44),2,game.has("sap"),17)
		if item.id in ["lantern","torch"]:button("light","熄灯" if game.s.light else "点灯",Rect2(1191,726,179,44),2,true,17)

func draw_floor(items:Array):
	var last=maxi(0,(items.size()-1)/16)
	floor_page=clampi(floor_page,0,last)
	text("脚边物品",987,219,25,PINE,-1,LEFT,2)
	text("共 %d 堆"%items.size(),1220,219,17,MUTE,160,RIGHT,1)
	line(986,248,397)
	text("左键收一叠，右键只收一份",988,275,17,MUTE)
	if items.is_empty():
		stamp("tools12",1184,450,123)
		center("手边没有散落的物品了",1184,566,20,PINE,1)
	else:
		for i in 16:
			var index=floor_page*16+i
			if index>=items.size():break
			var drop=items[index]
			item_cell(Rect2(986+(i%4)*102,306+floori(i/4.)*89,91,79),drop.item,"floor_pick:"+str(drop.id))
	if last>0:
		button("floor_prev","上一页",Rect2(986,671,103,40),2,floor_page>0,16)
		center("%d / %d"%[floor_page+1,last+1],1185,690,17,PINE,1)
		button("floor_next","下一页",Rect2(1278,671,103,40),2,floor_page<last,16)
	else:center("装不下的物品会留在原处",1184,689,16,MUTE)
	button("floor_all","全部拾取",Rect2(985,724,397,48),1,not items.is_empty(),19)

func category_list(cat:int)->Array:
	var ids=[]
	for id in game.book.recipes:
		var p=game.book.recipes[id]
		if p.cat!=cat: continue
		if filter_available and game.reason(id)!="":continue
		ids.append(id)
	return ids

func draw_crafting():
	warm_fade(0.53)
	var r=Rect2(134,55,1332,790)
	topbar(r,"野外手作","选择配方，查看材料和设施要求","tools3")
	for i in Book.CATEGORIES.size():
		link("cat:"+str(i),Book.CATEGORIES[i],Rect2(175+i*130,160,122,48),i==category,false,20)
	link("filter","只看可做" if not filter_available else "显示全部",Rect2(1240,161,165,46),filter_available,false,18)
	line(177,222,1245)
	var entries=category_list(category)
	if not entries.has(selection):selection=entries[0] if not entries.is_empty() else ""
	if selection!=order_id:order_reset(selection)
	if entries.is_empty():
		stamp("tools3",801,427,113)
		center("暂时没有能做的配方",800,540,26,MUTE,2)
		button("filter","查看全部",Rect2(688,610,224,53))
		return
	for i in entries.size():
		var id=entries[i]
		var data=game.book.spec(id)
		var rcp=game.book.recipes[id]
		var a=Rect2(176+186*(i%4),247+136*floori(i/4.0),173,122)
		var m=a.get_center()
		var on=add_area("recipe:"+id,a)
		var ready=game.reason(id)==""
		slab(a,Color("fdd18b") if selection==id else (Color("fff1c9") if on or ready else Color("e9cea0")),7,RED if selection==id else (TEAL if ready else Color("c49b64")),3 if id==selection else 1)
		stamp(data.icon,m.x,m.y-16,74 if not on else 79,Color(1,1,1,1.0 if ready else .83))
		if ready:diamond(a.end.x-15,a.position.y+15,5.5,TEAL)
		if game.tracked_recipe()==id:
			var flag=a.position+Vector2(128,0)
			fill_poly([flag,flag+Vector2(18,0),flag+Vector2(18,32),flag+Vector2(9,25),flag+Vector2(0,32)],RED)
			diamond(flag.x+9,flag.y+12,4.5,IVORY)
		if rcp.qty>1:text("×"+str(rcp.qty),a.position.x+12,a.position.y+24,16,RED,-1,LEFT,1)
		center(data.label,m.x,m.y+39,18,INK if ready or selection==id else MUTE,1)
	var data=game.book.spec(selection)
	var rcp=game.book.recipes[selection]
	var why=game.reason(selection,order_size)
	var amount=rcp.qty*order_size
	slab(Rect2(942,247,477,535),Color("efd6a6"),8,LINE,1)
	dot(Vector2(1018,327),52,IVORY,BRASS,1.7)
	stamp(data.icon,1018,327,81)
	text(data.label+(" ×%d"%amount if amount>1 else ""),1095,308,27,INK,-1,LEFT,2)
	text("所需设施   "+Book.STATIONS[rcp.station],1096,350,17,PINE if game.near_station(rcp.station) else RED)
	para(data.note,976,416,405,18,MUTE,27)
	var boost=game.benefit(selection)
	if boost!="":text(boost,976,465,16,RED,-1,LEFT,1)
	line(976,491,409)
	var j=0
	for k in rcp.cost:
		var x=983+j%2*210
		var y=533+floori(j/2.0)*67
		var needed=rcp.cost[k]*order_size
		var enough=game.count(k)>=needed
		stamp(game.book.items[k].icon,x+22,y,43)
		text(game.book.title(k),x+52,y-9,17,INK,-1,LEFT,1)
		text("%d / %d"%[game.count(k),needed],x+53,y+15,16,TEAL if enough else RED)
		add_area("part:"+k,Rect2(x-5,y-28,183,57),game.book.items[k].note+("\n点击跳转到手作配方" if game.book.recipes.has(k) else ""))
		j+=1
	var action="选择位置" if rcp.build else ("制作" if order_size==1 else "制作 ×%d"%amount)
	var tracked=game.tracked_recipe()==selection
	var same=tracked and game.s.get("tracked_count",1)==order_size
	button("track:"+selection,"取消追踪" if same else ("更新追踪" if tracked else "追踪配方"),Rect2(975,650,149,55),0,true,18,"","固定在旅途界面，随采集刷新材料进度。")
	button("make:"+selection,action if why=="" else why,Rect2(1137,650,250,55),1,why=="",20)
	if game.repeatable(selection):
		text("批次",985,742,17,MUTE)
		button("fewer","−",Rect2(1040,722,46,39),0,order_size>1,22)
		center(str(order_size),1124,740,19,PINE,1)
		button("more","+",Rect2(1161,722,46,39),0,order_size<10,22)
		button("most","可做最多",Rect2(1224,722,155,39),0,true,17,"","选择现有材料和空间允许的数量，一次最多十批。")
	else:
		var hint="左键放置  ·  Shift 连建  ·  右键取消  ·  T 转向" if rcp.build else "按 Enter 制作一份"
		center("左键放置  ·  Shift 连建  ·  右键取消  ·  "+app.key_name("turn")+" 转向" if rcp.build else hint,1181,739,16,MUTE)
	text("绿点表示可做一份。点击材料查看配方，右键配方可快速制作。",177,803,16,MUTE)
	if game.tracked_recipe()!="" and not tracked:
		link("revisit:"+game.tracked_recipe(),"返回追踪  ·  "+game.book.title(game.tracked_recipe()),Rect2(934,784,486,43),false,false,17)

func draw_storage():
	warm_fade()
	var o=game.obj(target)
	if o.is_empty():return
	var grave=o.k=="grave"
	var r=Rect2(113,110,1374,680)
	topbar(r,game.display_name(o),"点击移动一叠，右键只移动一份","village8" if grave else game.appearance(o))
	text("随身行囊",160,249,23,PINE,-1,LEFT,2)
	text("遗留的物品" if grave else "存放的物品",831,249,23,PINE,-1,LEFT,2)
	draw_line(Vector2(797,232),Vector2(797,715),LINE,1.4,true)
	bag_grid(161,294,67,76,"out")
	for j in o.bin.size():
		item_cell(Rect2(834+j%8*76,294+floori(j/8.0)*76,67,67),o.bin[j],"in:"+str(j))
	text("背包里的附加格需要装备旅行背包。",161,640,17,MUTE)
	text("冰窖内的食物保鲜时间为平时的 4 倍。" if o.k=="fridge" else ("取回全部遗物后，包裹消失。" if grave else "木箱能容纳 16 叠物品。"),834,640,17,MUTE)
	button("take_all","全部取出",Rect2(1190,694,241,56),1)
	if not grave:button("remove_bin","拆除空箱",Rect2(841,695,196,53),2,true,18)
	button("sort","整理行囊",Rect2(161,695,198,53),2,true,18)
	if not grave:button("store_matching","存入同类",Rect2(380,695,193,53),0,true,18,"","仅存入箱中已有的同类物品。装备、工具和灯芯会留在身上。")


func draw_site():
	var o=game.obj(target)
	if o.is_empty():return
	warm_fade(.4)
	var options=game.site_options(o)
	var h=maxf(452,225+options.size()*74)
	var y=450-h*.5
	var r=Rect2(345,y,910,h)
	topbar(r,game.display_name(o),"",game.appearance(o))
	var c=Vector2(547,y+0.5*h)
	draw_line(Vector2(746,y+119),Vector2(746,y+h-38),LINE,1.3,true)
	var txt=game.site_status(o)
	if o.k in ["fire","hearth"]:
		progress_bar(Rect2(413,y+h*.5+110,275,10),o.fuel/game.fire_max(o.k),RED,Color("c99854"))
	if o.k in ["shrine"]:
		stamp(game.book.mobs[Book.BOSS[o.boss]].icon,c.x,c.y-20,206)
	else:stamp(game.appearance(o),c.x,c.y-19,201)
	para(txt,381,y+h*.5+134,326,18,MUTE,28,0,CENTER)
	var top=y+(h+76-options.size()*74)/2
	for j in options.size():
		var a=options[j]
		var row=Rect2(779,top+74*j,434,63)
		var on=add_area("manage:"+a[0],row)
		var bg=PINE if on else (Color("eac595") if a[0]=="remove" else Color("edd09c"))
		slab(row,bg,6,BRASS if on else LINE,1)
		text(a[1],row.position.x+22,row.position.y+19,19,IVORY if on else (RED if a[0]=="remove" else INK),-1,LEFT,1)
		text(a[2],row.position.x+22,row.position.y+44,16,BEIGE if on else MUTE)
		diamond(row.end.x-23,row.get_center().y,4.2,HONEY if on else BRASS)
	if options.is_empty():center("暂时没有需要做的事。",989,478,20,MUTE)

func draw_market():
	warm_fade()
	var r=Rect2(172,71,1256,758)
	topbar(r,"河湾集市","货币为铜星，按图示数量交换。","village2")
	link("market_tab:0","买入",Rect2(215,181,156,46),village_tab==0)
	link("market_tab:1","卖出",Rect2(385,181,156,46),village_tab==1)
	stamp("stock21",1202,202,40)
	text("持有  "+str(game.count("coin")),1234,203,21,INK,-1,LEFT,1)
	line(216,246,1165)
	for i in 12:
		var index=i+village_tab*12
		var tr=game.book.trades[index]
		var price=game.trade_cost(index)
		var j=tr[0]
		var my=game.count(j)
		var rcp=Rect2(218+391*(i%3),270+122*floori(i/3.),379,111)
		var y=rcp.get_center().y
		var x=rcp.position.x
		slab(rcp,Color("efd2a0"),7,Color("bb9359"),1)
		stamp(game.book.items[j].icon,x+53,y,73)
		text(game.book.title(j)+" ×"+str(tr[1]),x+102,y-22,20,INK,-1,LEFT,1)
		text("现有  "+str(my),x+102,y+19,17,MUTE)
		var ok=game.count("coin")>=price if price>0 else my>=tr[1]
		button("trade:"+str(index),("−" if price>0 else "+")+str(absi(price)),Rect2(x+237,y-25,120,51),0 if price<0 else 1,ok,18,"stock21",game.book.items[j].note)
	text("买入八折，卖出时多得一枚铜星。" if game.s.hero==9 else "在村庄的驿馆或行商处，都可以交换物资。",218,787,17,MUTE)
	button("jobs","查看委托",Rect2(1175,754,202,48),2,true,18)

func draw_jobs():
	warm_fade()
	var r=Rect2(208,89,1184,726)
	topbar(r,"村民委托","同一份委托只能完成一次。","stock23")
	for i in game.book.jobs.size():
		var row=Rect2(246,204+i*69,419,59)
		var d=game.book.jobs[i]
		var s=game.s.jobs.get(i,0)
		var on=add_area("job_pick:"+str(i),row)
		slab(row,PINE if i==subpage else (CREAM if on else INSET),6,BRASS,1)
		text(d[0],row.position.x+22,row.get_center().y,21,IVORY if i==subpage else INK,-1,LEFT,2)
		text(["未接取","可交付" if game.affords(d[3]) else "进行中","已完成"][s],row.end.x-117,row.get_center().y,16,HONEY if i==subpage else (RED if s==1 else MUTE),94,RIGHT,1)
	var d=game.book.jobs[subpage]
	var s=game.s.jobs.get(subpage,0)
	slab(Rect2(703,204,645,541),Color("f3d9a6"),7,LINE,1)
	stamp("folk"+str(subpage),786,287,128)
	text(d[0],871,267,31,INK,-1,LEFT,2)
	text(d[1],872,309,19,MUTE)
	para(Book.Almanac.JOB_REPLY[subpage] if s==2 else d[2],759,374,510,21,INK,34)
	line(756,453,529)
	text("需要",756,504,20,RED,-1,LEFT,1)
	text("回礼",756,572,20,TEAL,-1,LEFT,1)
	for row in 2:
		var j=0
		var contents=d[3+row]
		for key in contents:
			var x=854+j*221
			var y=504+row*68
			stamp(game.book.items[key].icon,x,y,43)
			var label=game.book.title(key)+"  "+(str(game.count(key))+"/" if row==0 else "×")+str(contents[key])
			text(label,x+32,y,17,MUTE)
			j+=1
	button("do_job:"+str(subpage),["接下委托","交付物品","已领取回礼"][s],Rect2(842,642,367,61),1,s==0 or (s==1 and game.affords(d[3])),21)


func draw_talk():
	var m=game.obj(target)
	if m.get("k","")!="folk":return
	var i=m.folk
	var d=Book.Almanac.FOLK[i]
	var b=game.bond(i)
	warm_fade(.50)
	var r=Rect2(215,119,1170,662)
	topbar(r,d[0],d[1]+"   ·   "+Book.REGIONS[game.region(m.p)],"stock23")
	var left_panel=Rect2(252,237,341,496)
	slab(left_panel,Color("efcf94"),11,BRASS,1)
	texture_grain(left_panel)
	dot(Vector2(422,437),146,Color("ffebbeaa"),BRASS,1.6)
	stamp(game.appearance(m),422,438+sin(t*1.58)*2,351)
	rule(300,638,236)
	center("交 情",354,688,19,INK,1)
	for j in Book.Almanac.COST_GIFT:
		stamp("magic9",431+j*39,688,33,Color.WHITE if b.count>j else Color(.65,.48,.31,.34))
	var left=643
	text(d[0]+"的近况",left,267,25,PINE,-1,LEFT,2)
	para(game.resident_text(i),left,319,646,22,INK,35)
	line(left,411,647)
	stamp("magic12",left+19,455,37)
	text("旅途提示",left+49,455,19,TEAL,-1,LEFT,1)
	para(d[6],left,501,653,20,MUTE,32)
	var gift=d[3]
	var enough=b.count>=Book.Almanac.COST_GIFT
	var textline="喜欢  "+game.book.title(gift)+"   ·   现有 %d   ·   每日可送一次"%game.count(gift)
	if enough:textline=("已收到回礼  " if b.paid else "可领取回礼  ")+game.book.material_text(d[4])
	stamp(game.book.items[d[4].keys()[0] if enough else gift].icon,left+24,607,49)
	text(textline,left+65,607,18,RED if enough else MUTE,-1,LEFT,1)
	var action="收下回礼" if enough else "送出"+game.book.title(gift)
	if b.day==game.day() and not enough:action="今日已赠送"
	if b.paid:action="已收下回礼"
	button("present",action,Rect2(left,661,207,58),1,not b.paid and (enough or (game.has(gift) and b.day!=game.day())),19)
	button("visiting_jobs",("查看委托" if i>=8 else d[0]+"的委托"),Rect2(left+221,661,211,58),0,true,19)
	if game.recipient()==i:button("deliver","递上来信",Rect2(left+447,661,203,58),1,true,19,"stock23")
	elif i==8:button("visiting_shop","交换物资",Rect2(left+447,661,203,58),0,true,19)
	else:button("close","告别",Rect2(left+447,661,203,58),2,true,19)


var pot_items:=[]
var pot_index:=0
var pot_last:=""
func pot_add(key:String,remove:=false):
	if remove:
		var idx=pot_items.rfind(key)
		if idx>=0:pot_items.remove_at(idx)
		return
	if pot_items.size()>=4:
		game.say("锅里已经满了，点击食材可以取出。","info")
		return
	if game.count(key)<=pot_items.count(key):
		game.say("没有更多"+game.book.title(key)+"了。","info")
		return
	pot_items.append(key)

func pot_repeat():
	var id=Book.Almanac.DISHES[pot_index][0]
	if not game.s.dishes.has(id):return
	var list=game.s.dishes[id]
	if not game.affords(game.ingredients(list)):
		game.refuse("缺少上次用过的食材。")
		return
	pot_items=list.duplicate()

func do_cook():
	var outcome=game.recipe_for(pot_items)
	if game.pot_cook(target,pot_items):
		pot_items.clear()
		pot_last=outcome
		for i in Book.Almanac.DISHES.size():
			if Book.Almanac.DISHES[i][0]==outcome:pot_index=i

func draw_kitchen():
	warm_fade(.6)
	var rect=Rect2(141,57,1318,786)
	topbar(rect,"锅边小记","左键放入一份，右键或点击锅里的食材取出","sites4")
	var all=Book.Almanac.FOODSTUFF
	var count_used=game.ingredients(pot_items)
	text("行囊里的食材",191,194,23,PINE,-1,LEFT,2)
	for i in all.size():
		var k=all[i]
		var row=Rect2(189+(i%6)*123,232+floori(i/6.)*113,111,103)
		var p=row.get_center()
		var left=game.count(k)-count_used.get(k,0)
		var on=add_area("ingredient:"+k,row,game.book.title(k)+"  ·  "+game.book.items[k].note)
		slab(row,CREAM if on or left>0 else INSET,6,RED if on else BRASS,1)
		stamp(game.book.items[k].icon,p.x,p.y-12,65,Color.WHITE if left>0 else Color(.6,.5,.4,.48))
		center(game.book.title(k),p.x,p.y+33,16,INK if left>0 else MUTE,1)
		if left>0:
			dot(Vector2(row.end.x-14,row.position.y+15),14,PINE)
			center(str(left),row.end.x-14,row.position.y+15,15,IVORY,1)
	line(189,591,725)
	text("四份入锅",190,633,23,PINE,-1,LEFT,2)
	for i in 4:
		var pic=Rect2(189+118*i,673,102,92)
		var active=i<pot_items.size()
		var on=add_area("unpot:"+str(i),pic,game.book.title(pot_items[i]) if active else "从上方选择一份食材")
		slab(pic,CREAM if active else INSET,7,RED if on else BRASS,1.5)
		if active:stamp(game.book.items[pot_items[i]].icon,pic.get_center().x,pic.get_center().y,75)
		else:center(str(i+1),pic.get_center().x,pic.get_center().y,27,BRASS,3)
	button("empty_pot","清空",Rect2(777,609,131,44),2,not pot_items.is_empty(),17)
	button("cook","开始烹饪",Rect2(681,681,227,72),1,pot_items.size()==4,23,"sites4")
	var chosen=game.recipe_for(pot_items)
	var line1="再放入 %d 份食材"%(4-pot_items.size())
	if chosen!="":
		line1="预计制成  "+game.book.title(chosen) if game.s.hero==4 or game.s.dishes.has(chosen) else "还没试过这个搭配。"
	elif pot_last!="":line1="这次做成了  "+game.book.title(pot_last)
	text(line1,191,798,17,TEAL)
	var d=Book.Almanac.DISHES[pot_index]
	var id=d[0]
	var known=game.s.dishes.has(id)
	slab(Rect2(951,179,453,615),Color("f2d5a7"),8,BRASS,1.5)
	center("发现的料理    %d / %d"%[game.s.dishes.size(),Book.Almanac.DISHES.size()],1177,226,19,PINE,1)
	rule(1014,261,327)
	stamp(game.book.items[id].icon,1178,363,150,Color.WHITE if known else Color(.65,.59,.51,.62))
	center(game.book.title(id),1178,476,28,INK,2)
	center(game.benefit(id),1178,519,16,RED,1)
	if known:
		var recipe=game.s.dishes[id]
		for i in 4:stamp(game.book.items[recipe[i]].icon,1050+i*83,586,60)
	else:para("试试"+d[2]+"，再用其他食材补足四份。",995,570,367,18,MUTE,29,0,CENTER)
	button("repeat_pot","放入上次的食材" if known else "等待发现",Rect2(1024,641,307,54),0,known,18)
	button("prev_food","上一种",Rect2(981,718,134,47),2,true,16)
	center("%d / %d"%[pot_index+1,Book.Almanac.DISHES.size()],1178,741,16,INK,1)
	button("next_food","下一种",Rect2(1241,718,134,47),2,true,16)


func draw_herd():
	var o=game.obj(target)
	if o.get("k","")!="barn":return
	var members=game.flock_mates(o)
	var n=members.size()
	var capacity=game.supply_limit(o)
	warm_fade(.47)
	var r=Rect2(139,61,1322,778)
	topbar(r,"牧场簿","红顶牧棚   ·   %d / %d 只    ·    出生过 %d 只幼崽"%[n,game.HERD_LIMIT,o.total_born],"pasture0")
	var enough=o.feed>=n
	for i in game.HERD_LIMIT:
		var a=Rect2(183+i%3*253,192+int(i/3.)*263,238,244)
		var x=a.get_center().x
		var y=a.position.y
		slab(a,Color("fff1cd") if i<n else Color("ecd5aa"),9,LINE,1)
		slab(a.grow(-6),Color.TRANSPARENT,5,Color("d7b77c"),1)
		if i>=n:
			stamp("pasture8",x,y+91,83,Color(1,1,1,.43))
			center("空栏",x,y+161,20,MUTE,2)
			center("手持牧铃领动物回来",x,y+200,15,MUTE)
			continue
		var m=members[i]
		var young=m.get("young",0)>0
		var kind=game.Almanac.STOCK.find(m.k)
		var species=game.Almanac.CALVES[kind] if young else game.book.title(m.k)
		stamp(game.appearance(m),x,y+76,102 if young else 114)
		center(m.nickname+"  ·  "+species,x,y+148,20,PINE,2)
		var status="吃饱 %d 天后长大"%m.young if young else ("明早产"+game.book.title(game.Almanac.PRODUCE[kind]) if enough else "请补足草料")
		center(status,x,y+177,16,TEAL if enough else RED,1)
		if not young:link("release:"+str(m.id),"放归野外",Rect2(x-71,y+191,142,39),false,false,16)
		else:center("正在长大",x,y+211,16,MUTE)
	slab(Rect2(964,192,451,507),Color("f5dfb3"),8,LINE,1)
	stamp("pasture9",1018,245,63)
	text("草料  %d / %d 份"%[o.feed,capacity],1060,231,22,PINE,-1,LEFT,2)
	text("一只一天一份" if n==0 else ("还够全棚吃 %d 天"%int(o.feed/float(n)) if enough else "存草不足，明早将停产"),1060,265,17,MUTE if enough else RED)
	progress_bar(Rect2(1000,298,372,12),minf(1.,float(o.feed)/capacity),TEAL,Color("c99854"))
	button("manage:supply","添草料  ×%d"%maxi(0,mini(game.count("fodder"),capacity-o.feed)),Rect2(995,330,194,49),0,game.has("fodder") and o.feed<capacity,18)
	button("manage:withdraw","取回草料",Rect2(1203,330,176,49),2,o.feed>0,18)
	line(997,404,380)
	text("今日篮子",998,438,23,PINE,-1,LEFT,2)
	text("每种最多存 24 份",1190,438,16,MUTE)
	for i in 5:
		var id=["wool","milk","egg","feather","yarn"][i]
		var amount=o.goods.get(id,0)
		var x=1033+i*76
		stamp(game.book.items[id].icon,x,496,54,Color.WHITE if amount else Color(1,1,1,.47))
		center(str(amount),x,542,18,INK if amount else MUTE,1)
		add_area("info:herd"+id,Rect2(x-32,463,64,96),game.book.title(id))
	button("manage:produce","收取出产",Rect2(996,575,381,51),1,not o.goods.is_empty(),19)
	button("manage:groom","今日已梳毛" if o.groomed==game.day() else "梳理毛发   ·   木梳耐久 −1",Rect2(996,638,381,43),2,n>0 and o.groomed!=game.day() and game.tool_id("brush")!="",17,"pasture10","明早喂饱后，成畜的出产加倍。有羊时还可得到一团毛线。")
	var help="牧棚旁六米内放长食槽能多储草料。给动物梳毛，明早喂饱后增产。"
	if n==0:help="装备牧铃，备好草料。点选一只牛、羊、鸡或鸭，领到牧棚入栏。"
	elif game.season()==1:help="冬季暂停繁育。动物仍会长大、产奶和下蛋，记得留下越冬草料。"
	elif n<game.HERD_LIMIT:help="同种成畜有两只，连续两天把全棚喂饱，就能繁育。梳毛可让次日增产。"
	text(help,184,759,18,MUTE,988)
	button("manage:c7","牧场手作",Rect2(1177,728,230,58),0,true,20)
