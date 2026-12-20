extends "res://core/workshop.gd"
## Expanded base building, flexible cooking, seasonal produce and the optional epilogue.

func place_reason(p:Vector2)->String:
	if s.level and placement in Almanac.OUTSIDE:return "需要地面上的光照和空气。"
	return super.place_reason(p)

func put_down(p:Vector2)->bool:
	if not super.put_down(p):return false
	var o=obj(s.uid)
	match o.k:
		"masonry":o.hp=270
		"door":
			o.hp=145
			o.open=false
		"apiary":
			o.work="honey"
			o.finish=s.time+pollination(o)
		"barrel","rodpole":o.stored=0
		"homehut":
			s.home=p
			mark("home")
		"fountain":o.charge_at=0.0
	return true

func pollination(o:Dictionary)->float:
	var count_flower=0
	for other in around(o.p,6.0):
		if other.k in ["blossom","appletree","flower"] and other.ready<=s.time:count_flower+=1
	return day_len*maxf(.32,1.12-.16*count_flower)*(1.8 if season()==1 else 1.0)
func wall_capacity(k:String)->int:
	return {"masonry":270,"door":145}.get(k,100)
func is_producing(o:Dictionary)->bool:
	return o.get("finish",0.0)>0 and o.k in ["mill","apiary","coop","aviary","farm","glass","rack","trap"]
func produce_ready(o:Dictionary)->bool:
	if o.k in ["barrel","rodpole"]:return o.get("stored",0)>=1.0
	return is_producing(o) and o.finish<=s.time
func site_status(o:Dictionary)->String:
	if o.get("burn",0)>0:return super.site_status(o)
	if o.k in Almanac.WALLS:return ("已开启" if o.get("open",false) else "耐久")+"  ·  %d / %d"%[o.hp,wall_capacity(o.k)]
	if o.k=="barrel":return "雨水  %d / 6 壶  ·  雨天自动蓄水"%floori(o.stored)
	if o.k=="rodpole":return "吸收落雷  ·  已凝成 %d 枚星晶"%int(o.stored)
	if o.k=="fountain" and o.charge_at>s.time:return "泉水恢复  "+time_text(o.charge_at-s.time)
	if is_producing(o):
		var title=book.title(o.work)
		if o.k in ["trap","rack"]:return super.site_status(o)
		if o.k=="apiary":title="蜂蜜"
		return title+"   ·   "+("可以收取" if produce_ready(o) else "还需 "+time_text(o.finish-s.time))
	if o.k=="pot":return "自由组合四份食材，也可按配方烹调。"
	return super.site_status(o)

func site_options(o:Dictionary)->Array:
	var choices=super.site_options(o)
	var newer=[]
	match o.k:
		"pot":newer.append(["kitchen","自由烹饪","添加四份食材，试做新料理"])
		"farm","glass":
			if o.finish<=0:
				if o.k=="glass":newer.append(["seed","播种胡萝卜","菜籽 ×1"])
				newer.append(["plantcorn","播种玉米","菜籽 ×1  ·  可磨谷粉"])
				newer.append(["plantpumpkin","播种南瓜","菜籽 ×1  ·  可熬浓汤"])
			elif o.finish>s.time:
				if o.k=="glass":newer.append(["feed","施肥","腐肥 ×1"])
				newer.append(["irrigate","浇灌","一壶水 ×1  ·  加快生长"])
			elif o.k=="glass":newer.append(["collect","收成","温室增产两份"])
		"mill","coop","aviary","apiary":
			if produce_ready(o):newer.append(["production","收取"+book.title(o.work),"作业已完成"])
			elif o.finish<=0:
				if o.k=="mill":newer.append(["workshop","研磨谷粉","玉米 ×1  →  谷粉 ×3"])
				if o.k=="coop":newer.append(["workshop","喂鸡","菜籽 ×2  →  鸡蛋 ×3、青羽 ×1"])
				if o.k=="aviary":newer.append(["workshop","喂鸟","菜籽 ×1  →  青羽 ×3、松果 ×1"])
		"barrel":
			if produce_ready(o):newer.append(["production","取水","收取积攒的雨水"])
			newer.append(["melt","融冰蓄水","冰块 ×1  →  两壶水"])
		"rodpole":
			if produce_ready(o):newer.append(["production","取下星晶","从避雷针收集能量"])
		"whetstone":
			var tool=equip_id("hand")
			newer.append(["sharpen","修理"+book.title(tool) if tool!="" else "修理手中装备","燧石 ×2  ·  恢复一半耐久"])
		"door","masonry":
			if o.k=="door":newer.append(["toggle","关上营门" if o.open else "打开营门","留意门前有没有同伴"])
			newer.append(["fix","加固","石块 ×1" if o.k=="masonry" else "木材 ×1"])
		"fountain":newer.append(["calm","汲取月光","星晶 ×1  ·  心神 +55，照明两分钟"])
		"homehut":
			newer.append(["sleep","回家睡一觉","消耗饱腹，恢复体力和心神"])
			newer.append(["home","设为归处","倒下或使用归乡符时回到这里"])
		"postbox":newer.append(["job","查看新信","接取与交付村民委托"])
		"altar","tower":
			if s.won and not s.level:
				if s.red_dragon!=0 and world.mobs.has(s.red_dragon):
					newer.append(["dragon_track","追踪踏云赤龙","在地图上标记它的位置"])
				else:newer.append(["dragon","挑战踏云赤龙","通关后挑战  ·  需要星晶 ×3"])
	if o.k in ["postbox","inn","stall"]:newer.append(["mail","捎一封信","投递簿  ·  已送达 %d / 12"%s.mail.done.size()])
	newer.append_array(choices)
	return newer

func manage(id:int,key:String)->bool:
	var o=world.objects.get(id,{})
	if o.is_empty() or o.p.distance_to(s.pos)>4.8:return false
	if not site_options(o).any(func(a):return a[0]==key):return false
	match key:
		"mail":
			panel.emit("mail",id)
			return true
		"kitchen":
			panel.emit("kitchen",id)
			return true
		"seed","plantpumpkin","plantcorn":
			if o.finish>0 or not o.k in Almanac.GARDENS:return false
			if not spend({"seed":1}):return refuse("种植需要菜籽。挖萝卜或摘玉米试试。")
			o.work={"seed":"veg","plantpumpkin":"pumpkin","plantcorn":"corn"}[key]
			var length=day_len*(.53 if s.hero==2 else .88)
			if o.k=="glass":length*=.58
			elif season()==1:length*=1.8
			if o.work=="pumpkin":length*=1.12
			o.finish=s.time+length
			say("播下了"+book.title(o.work)+"。","loot")
		"feed","irrigate":
			if o.finish<=s.time:return false
			var input="rot" if key=="feed" else "water"
			if not spend({input:1}):return refuse("需要"+book.title(input)+"。")
			o.finish=maxf(s.time,o.finish-day_len*(.4 if key=="feed" else .3))
			sound.emit("splash" if input=="water" else "dig")
		"collect":
			if o.k not in Almanac.GARDENS:return super.manage(id,key)
			if not produce_ready(o) or o.work not in Almanac.CROP:return false
			var n=5 if s.hero==2 else 3
			if o.k=="glass":n+=2
			if not closest_kind(["scarecrow"],o.p,6.05).is_empty():n+=2
			give_set({o.work:n,"seed":2})
			o.finish=0.0
			o.work=""
			mark("garden")
			sound.emit("harvest")
		"workshop":
			if o.finish>0:return false
			var material="corn" if o.k=="mill" else "seed"
			var n=2 if o.k=="coop" else 1
			if not spend({material:n}):return refuse("需要"+book.title(material)+" ×"+str(n))
			o.work={"mill":"flour","coop":"egg","aviary":"feather"}[o.k]
			o.finish=s.time+day_len*{"mill":.11,"coop":.36,"aviary":.26}[o.k]
		"production":
			if not produce_ready(o):return false
			match o.k:
				"barrel","rodpole":
					var n=floori(o.stored)
					give_set({"water" if o.k=="barrel" else "shard":n})
					o.stored-=n
				"apiary":
					give_set({"honey":3,"sap":1})
					o.finish=s.time+pollination(o)
				"mill","coop","aviary":
					give_set({"mill":{"flour":3},"coop":{"egg":3,"feather":1},"aviary":{"feather":3,"cone":1}}[o.k])
					o.finish=0.0
					o.work=""
			sound.emit("harvest")
		"melt":
			if o.stored>=6:return refuse("桶已经满了。")
			if not spend({"ice":1}):return refuse("需要冰块 ×1。")
			o.stored=minf(6,o.stored+2)
			sound.emit("splash")
		"sharpen":
			var item=s.gear.hand
			if item.is_empty():return refuse("先装备工具或武器。")
			var full=book.items[item.id].wear
			if item.dur>=full:return refuse("已经很锋利了。")
			if not spend({"flint":2}):return refuse("需要燧石 ×2。")
			item.dur=mini(full,item.dur+ceili(full*.5))
			sound.emit("mine")
			say(book.title(item.id)+"  ·  耐久 %d / %d"%[item.dur,full],"loot")
		"toggle":
			if o.open:
				if s.pos.distance_to(o.p)<.93:return refuse("先离开门口。")
				for m in world.mobs.values():
					if m.p.distance_to(o.p)<.85 and not m.k in Almanac.FLY:return refuse("门口有生物经过。")
			o.open=not o.open
			o.r=0.0 if o.open else book.places.door.r
			panel.emit("",0)
		"fix":
			if o.hp>=wall_capacity(o.k):return refuse("墙体完好。")
			var mat="stone" if o.k=="masonry" else "log"
			if not spend({mat:1}):return refuse("需要一份"+book.title(mat)+"。")
			o.hp=wall_capacity(o.k)
		"calm":
			if s.time<o.charge_at:return refuse("等泉水恢复再来。")
			if not spend({"shard":1}):return refuse("需要星晶 ×1。")
			o.charge_at=s.time+day_len
			s.mind=minf(hero[4],s.mind+55)
			s.glow=maxf(120,s.glow)
			flash.emit("heal",s.pos,"")
			sound.emit("magic")
		"dragon_track":
			s.pins[0]=world.mobs[s.red_dragon].p
			panel.emit("map",0)
		"dragon":
			if day()==s.last_dragon:return refuse("今日赤龙已离去，明天再挑战。")
			if not spend({"shard":3}):return refuse("需要星晶 ×3。")
			var beast=spawn_mob("dragon",nearest_free(o.p+Vector2(3.5,5.7)),{"rage":9.0,"boss":true,"special":2.7})
			s.red_dragon=beast.id
			journal("我循着风声，唤来了踏云赤龙。")
			panel.emit("",0)
			sound.emit("roar")
			save_point.emit("epilogue")
		_:return super.manage(id,key)
	o.rev+=1
	world_rev+=1
	sound.emit("tap")
	return true


func ingredients(chosen:Array)->Dictionary:
	var req={}
	for k in chosen:
		if k not in Almanac.FOODSTUFF:return {}
		req[k]=req.get(k,0)+1
	return req
func recipe_for(chosen:Array)->String:
	if chosen.size()!=4:return ""
	var use=ingredients(chosen)
	if use.is_empty():return ""
	for dish in Almanac.DISHES:
		var ok=true
		for k in dish[1]:
			if use.get(k,0)<dish[1][k]:
				ok=false
				break
		if ok:return dish[0]
	return "sludge"
func pot_cook(id:int,chosen:Array)->bool:
	var pot=obj(id)
	if pot.get("k","")!="pot" or pot.p.distance_to(s.pos)>4.6:return refuse("需要靠近炖锅。")
	var item=recipe_for(chosen)
	if item=="":return refuse("请选满四份食材。")
	var cost=ingredients(chosen)
	if not affords(cost):return refuse("食材不够。")
	var qty=2 if item in ["jam","omelet","roast","skewer","trout"] else 1
	if not bag_can_trade(cost,{item:qty}):return refuse("请先给料理腾出位置。")
	spend(cost)
	give_set({item:qty})
	if item!="sludge":
		var first=not s.dishes.has(item)
		s.dishes[item]=chosen.duplicate()
		if first:journal("在锅里试出了"+book.title(item)+"的做法。")
		if s.dishes.size()>=8:mark("table")
		if item=="stew":mark("feast")
	else:say("火候不对，煮糊啦。","warn")
	s.stats.craft+=1
	sound.emit("cook")
	flash.emit("pickup",pot.p,book.items[item].icon)
	return true
