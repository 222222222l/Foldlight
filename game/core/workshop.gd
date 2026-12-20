extends "res://core/community.gd"

const FIRES=["fire","hearth"]
const CONTAINERS=["chest","fridge","grave"]
const TRADERS=["inn","stall"]
const LIGHTS=["fire","hearth","lamp","inn","hut","tower","homehut","beaconhouse","boathouse","shipbell","buoy"]
var active_site := 0
var built_from_kit := false
var place_angle := 0

func heat_source(o:Dictionary) -> bool:
	if o.k in FIRES: return o.get("fuel",0)>0
	if o.k=="tower":return s.won or o.has("watch")
	return o.k in ["inn","hut","lamp","homehut","beaconhouse","boathouse","shipbell","buoy"]

func near_station(id:String) -> bool:
	if id=="" or (id=="bench" and s.hero==10):return true
	for o in around(s.pos,4.6):
		if id=="fire":
			if o.k in FIRES and o.fuel>0:return true
		elif o.k==id:return true
	return false

func bag_can_trade(cost:Dictionary,items:Dictionary) -> bool:
	if not affords(cost):return false
	var test=s.bag.duplicate(true)
	for id in cost:
		var remain=cost[id]
		for i in size_bag():
			if remain==0:break
			if test[i].get("id","")!=id: continue
			var num=mini(remain,test[i].n)
			test[i].n-=num
			remain-=num
			if test[i].n<=0:test[i]={}
	for id in items:
		if _pack(test,new_item(id,items[id]),size_bag())<items[id]:return false
	return true

func repeatable(id:String)->bool:
	return book.recipes.has(id) and not book.recipes[id].build and book.items[id].stack>1

func order_cost(id:String,times:=1)->Dictionary:
	var costs=book.recipes[id].cost
	if times==1:return costs
	var amounts={}
	for ing in costs:amounts[ing]=costs[ing]*times
	return amounts

func reason(id:String,times:=1) -> String:
	if not book.recipes.has(id):return "没有这张配方"
	if times<1 or times>10 or (times>1 and not repeatable(id)):return "数量不合适"
	var p=book.recipes[id]
	if not near_station(p.station):
		return "靠近燃烧的火堆" if p.station=="fire" else "靠近"+Book.STATIONS[p.station]
	var costs=order_cost(id,times)
	if not affords(costs):return "材料不足"
	if not p.build and not bag_can_trade(costs,{id:p.qty*times}):return "背包已满"
	return ""

func track_recipe(id:String,times:=1)->bool:
	if id!="" and not book.recipes.has(id):return false
	s.tracked=id
	s.tracked_count=clampi(times,1,10) if repeatable(id) else 1
	return true

func tracked_recipe()->String:
	var id=s.get("tracked","")
	return id if book.recipes.has(id) else ""

func craft(id:String,times:=1) -> bool:
	var why=reason(id,times)
	if why!="":
		say(why,"warn",true)
		sound.emit("deny")
		return false
	var plan=book.recipes[id]
	if plan.build:
		placement=id
		place_angle=0
		built_from_kit=false
		sound.emit("tap")
		return true
	spend(order_cost(id,times))
	var qty=plan.qty*times
	give(id,qty)
	var rec=book.items[id]
	say("制成  "+rec.label+(" ×%d"%qty if qty>1 else ""),"loot",true)
	if rec.slot!="" and equip_id(rec.slot)=="" and s.autoequip:
		equip(find_item(id),true)
		if rec.slot=="light" and (night() or s.level==1):s.light=true
	if id=="stew":mark("feast")
	finish_craft(id,times)
	sound.emit("cook" if plan.cat==4 else "craft")
	return true

func finish_craft(id:String,times:=1):
	if tracked_recipe()==id:
		var remaining=s.get("tracked_count",1)-times
		track_recipe(id if remaining>0 else "",remaining)
	s.stats.craft+=times
	s.recipe_book[id]=true
	mark("craft")

func place_reason(p:Vector2) -> String:
	if placement=="":return ""
	if maxf(absf(p.x),absf(p.y))>boundary()-1.45:return "超出地界"
	var r=book.places[placement].r
	if p.distance_to(s.pos)>5.4:return "离你太远"
	if p.distance_to(s.pos)<r+0.48:return "离你太近"
	if wet_land(p)<r+0.25 or bridge_near(p)!=1000:return "河道上无法安放"
	if s.level and placement in ["sprout","farm","tent"]:return "这里见不到阳光"
	for o in around(p,r+2.35):
		if (o.r<=0.0 and dormant(o)) or o.k=="drop":continue
		var limit=r+maxf(o.r,0.14)+0.18
		if o.k in Almanac.WALLS and placement in Almanac.WALLS:limit=0.92
		if o.p.distance_to(p)<limit:return "此处已有东西"
	if built_from_kit:
		if not has("cone" if placement=="sprout" else "trapkit"):return "物品已用完"
	else:
		var fail=reason(placement)
		if fail!="":return fail
	return ""

func cancel_place():
	placement=""
	built_from_kit=false

func put_down(p:Vector2) -> bool:
	if placement=="":return false
	var why=place_reason(p)
	if why!="":
		say(why,"warn")
		sound.emit("deny")
		return false
	var id=placement
	if built_from_kit:
		if not spend({"cone" if id=="sprout" else "trapkit":1}):return false
	elif not spend(book.recipes[id].cost):return false
	# A harvested clump is invisible. Clear its roots only after construction
	# succeeds, so it cannot grow through a floor or hide under a container.
	var radius=book.places[id].r+0.32
	for root in around(p,radius):
		if root.r<=0 and dormant(root) and root.p.distance_to(p)<radius:erase_fixed(root)
	var o=add_fixed(id,p,{"built":true,"hp":100,"turn":place_angle,"finish":0.0,"work":"","uses":12,"burn":0.0})
	if id in FIRES:
		o.fuel=fire_max(id)*0.73
		if s.level==0:s.home=p
		mark("camp")
		sound.emit("ignite")
	if id in CONTAINERS:o.bin=empty_bin(16)
	if id=="sprout":o.finish=s.time+day_len*1.4
	if id=="trap":reset_trap(o)
	if id in ["farm","rack"]:o.finish=0.0
	if id=="tent" and s.level==0:s.home=o.p
	s.stats.build+=1
	if not built_from_kit:finish_craft(id)
	sound.emit("build")
	say("已安放  "+book.title(id),"loot",true)
	flash.emit("build",p,"")
	cancel_place()
	return true

func reset_trap(o:Dictionary):
	o.work="catch"
	o.finish=s.time+day_len*(0.19 if s.hero==5 else 0.36)
	o.rev+=1

func fire_max(id:String) -> float: return day_len*(1.05 if id=="hearth" else 0.58)

func season_open(i:int)->bool:
	if not s.get("seasonal",true):return true
	return day()>posmod(Book.FESTIVAL[i]-s.first,4)*season_len

func awakening_cost(i:int)->Dictionary:
	return {} if season_open(i) else Book.TRIBUTE[i]

func offering_text(i:int)->String:
	if season_open(i):return "已开放，无需供礼"
	return Book.SEASONS[Book.FESTIVAL[i]]+"开启，或献 "+book.material_text(Book.TRIBUTE[i])

func site_status(o:Dictionary)->String:
	if o.is_empty():return ""
	if o.get("burn",0.0)>0:return "正在起火  ·  点击灭火"
	if o.k in FIRES:
		if o.fuel<=0:return "已熄灭  ·  加入燃料重新点燃"
		return "燃烧剩余  "+time_text(o.fuel)+"   ·   "+str(ceili(o.fuel/fire_max(o.k)*100))+"%"
	if o.k in ["trap","farm","rack","sprout"] and o.finish>0:
		return "可以收取" if o.finish<=s.time else "还需  "+time_text(o.finish-s.time)
	if o.k=="spike":return "剩余触发次数  "+str(o.uses)
	if o.k=="shrine":return [offering_text(o.boss),"守护者已经苏醒","灯芯已取回"][o.state]
	if o.k=="wall":return "牢固程度  "+str(o.hp)+"%"
	if o.k=="tower":return "灯火长明" if s.won else "已寻回  %d / 4  枚灯芯"%s.bosses.size()
	if o.k=="sign":
		if region(o.p)==3:return "向北回到河湾，西南方有日珀神龛。"
		if region(o.p)==2:return "向南回到河湾，西北方有霜花神龛。"
		return "北 · 河湾驿馆及雪岭    南 · 流金沙原\n西 · 雾杉林    西南 · 墨晶洞窟"
	return book.places.get(o.k,{}).get("note","")

func site_options(o:Dictionary)->Array:
	var a=[]
	match o.k:
		"fire","hearth":
			a.append(["log","添木材","木材 ×1  ·  剩余 %d"%count("log")])
			a.append(["twig","添树枝","树枝 ×2  ·  剩余 %d"%count("twig")])
			a.append(["coal","加木炭","木炭 ×1  ·  剩余 %d"%count("coal")])
			a.append(["c4","烤制食物","打开食物配方"])
			a.append(["char","烧炭","木材 ×1 → 木炭 ×2"])
			if s.level==0:a.append(["home","设为归处","归乡符和复归的落点"])
		"farm":
			if o.finish<=0: a.append(["seed","播下种子","菜籽 ×1  ·  剩余 %d"%count("seed")])
			elif o.finish>s.time:a.append(["feed","施肥","腐肥 ×1  ·  剩余 %d"%count("rot")])
			else: a.append(["collect","收获","采下蔬菜，保留种子"])
		"rack":
			if o.finish<=0:a.append_array([["meat","晾晒生肉","生肉 ×1"],["fish","晾晒鲜鱼","鲜鱼 ×1"]])
			elif o.finish<=s.time: a.append(["collect","收起肉干","得到一份耐放的干粮"])
		"trap":
			if o.finish<=s.time:a.append(["collect","收取猎物","之后自动重设"])
		"bench","loom","forge","pot","altar":a.append(["c"+str({"bench":1,"loom":3,"forge":2,"pot":4,"altar":5}[o.k]),"打开手作","查看在此可以制作的物品"])
		"shrine":
			if o.state==0:
				a.append(["summon","唤醒"+book.title(Book.BOSS[o.boss]) if season_open(o.boss) else "献礼唤醒"+book.title(Book.BOSS[o.boss]),"准备战斗" if season_open(o.boss) else "将消耗  "+book.material_text(Book.TRIBUTE[o.boss])])
				if not season_open(o.boss):a.append(["ritual","翻阅长灯来信","神龛位置、季节与供礼"])
			if o.state==1:a.append(["track","追踪守护者","在地图标记它的位置"])
		"tower":a.append(["victory","点亮长灯","四枚灯芯齐聚时可点亮"] if not s.won else ["ending","重读回信","来自山谷另一端"])
		"stall","inn":
			a.append(["market","买卖","用铜星交易"])
			a.append(["job","村民委托","接取与交付"])
			if o.k=="inn":a.append(["sleep","住一晚","铜星 ×3  ·  恢复身心"])
		"tent":
			a.append(["sleep","休息","消耗饱腹，醒来时已是清晨"])
			a.append(["home","设为归处","归乡符和复归的落点"])
		"well":a.append(["drink","喝一捧井水","缓解暑气，恢复心神"])
		"wall":a.append(["repair","加固","木材 ×1  ·  还原耐久"])
		"gate","exit":a.append(["layer","前往地表" if s.level else "进入墨晶洞窟","两地时间同步流逝"])
		"warp":a.append(["warp","穿过折页门","消耗 12 心神"])
		"nest":a.append(["clear","封闭狼穴","需要一把镐"])
		"sign":a.append(["map","摊开地图","查看已探索区域和主要地标"])
	if o.get("burn",0)>0:a.push_front(["quench","扑灭火焰","停止蔓延"])
	if o.built and o.k!="sprout":a.append(["remove","拆除","需要木槌  ·  返还部分材料"])
	return a

func manage(id:int,key:String) -> bool:
	var o=world.objects.get(id,{})
	if o.is_empty() or s.pos.distance_to(o.p)>4.8:return false
	if key.begins_with("c") and key.length()==2 and key[1].is_valid_int():
		panel.emit("craft",key[1].to_int())
		return true
	match key:
		"map","market","job","ending":
			panel.emit(key,id)
			return true
		"log","twig","coal":
			if not o.k in FIRES or o.fuel>=fire_max(o.k)-1:return refuse("火势正旺，稍后再添。")
			var need=2 if key=="twig" else 1
			if not spend({key:need}):return refuse("需要 %s ×%d"%[book.title(key),need])
			o.fuel=minf(fire_max(o.k),o.fuel+day_len*{"log":0.26,"twig":0.14,"coal":0.37}[key])
			o.rev+=1
			sound.emit("ignite")
		"char":
			return craft("coal")
		"home":
			if s.level:return refuse("只能在地表安家。")
			s.home=o.p
			say("已在地图标出归处。","loot")
		"seed":
			if o.k!="farm" or o.finish>0:return false
			if not spend({"seed":1}):return refuse("先找一些菜籽。")
			o.finish=s.time+day_len*(0.53 if s.hero==2 else 0.88)*(1.8 if season()==1 else 1.0)
			o.work="veg"
			o.rev+=1
		"feed":
			if o.k!="farm" or o.finish<=s.time:return false
			if not spend({"rot":1}):return refuse("腐烂的食物可以施肥。")
			o.finish=maxf(s.time,o.finish-day_len*0.4)
		"meat","fish":
			if o.k!="rack" or o.finish>0:return false
			if not spend({key:1}):return refuse("缺少"+book.title(key))
			o.finish=s.time+day_len*0.62
			o.work=key
			o.rev+=1
		"collect":
			if o.finish<=0 or o.finish>s.time:return false
			o.finish=0.0
			o.work=""
			o.rev+=1
			match o.k:
				"farm":
					give_set({"veg":5 if s.hero==2 else 3,"seed":2})
					mark("garden")
				"trap":
					give_set({"meat":1,"hide":1})
					reset_trap(o)
				"rack":give_set({"jerky":1})
			sound.emit("harvest")
		"repair":
			if o.hp>=100:return refuse("栅栏完好。")
			if not spend({"log":1}):return refuse("需要一份木材。")
			o.hp=100
		"quench":
			o.burn=0.0
			o.rev+=1
			sound.emit("splash")
			say("火焰已扑灭。","loot")
		"drink":
			if o.ready>s.time:return refuse("井水还在回流。")
			o.ready=s.time+25.0
			s.mind=minf(hero[4],s.mind+12)
			s.temp=minf(22,s.temp)
			s.chill=35.0
			sound.emit("splash")
			say("清凉的井水。  心神 +12","loot")
		"layer":
			if not s.level:
				s.return=o.p+Vector2(0.0,1.8)
				step_layer(1,Vector2.ZERO)
				mark("cave")
			else:step_layer(0,s.return)
			sound.emit("magic")
			s.dark=0.0
			panel.emit("",0)
			save_point.emit("layer")
		"warp":
			if s.mind<12:return refuse("至少需要 12 心神。")
			s.mind-=12
			s.pos=nearest_free(o.to)
			if world.mobs.has(s.pet):world.mobs[s.pet].p=nearest_free(s.pos+Vector2.RIGHT)
			explore()
			changed_world.emit()
			panel.emit("",0)
			sound.emit("magic")
		"sleep":return sleep_until_morning(o.k=="inn")
		"remove":return dismantle(o)
		"clear":
			var tool=tool_id("pick")
			if tool=="":return refuse("需要石镐或精工镐。")
			wear_tool(tool,3)
			erase_fixed(o)
			give_set({"stone":3,"hide":1,"coin":2})
			panel.emit("",0)
		"ritual":
			panel.emit("mission",0)
			return true
		"summon":
			if o.k!="shrine" or o.state!=0:return false
			var gift=awakening_cost(o.boss)
			if not spend(gift):return refuse("需要 "+book.material_text(gift)+"，也可以等到"+Book.SEASONS[Book.FESTIVAL[o.boss]]+"。")
			var creature=Book.BOSS[o.boss]
			o.state=1
			o.rev+=1
			var m=spawn_mob(creature,guardian_entry(o),{"shrine":id,"rage":8.0})
			o.mob_id=m.id
			m.timer=0.6
			journal("唤醒了"+book.title(creature)+"。")
			panel.emit("",0)
			sound.emit("howl")
			flash.emit("wave",o.p,"")
			save_point.emit("boss")
		"track":
			var m=obj(o.get("mob_id",-1))
			if m.is_empty():return false
			s.pins[s.level]=m.p
			panel.emit("map",0)
		"victory":
			if s.won or o.k!="tower":return false
			for part in Book.RELICS:
				if not has(part):return refuse("还缺少"+book.title(part)+"。")
			for part in Book.RELICS: spend({part:1})
			s.won=true
			o.rev+=1
			mark("end")
			journal("我点亮了长灯塔。远处有一盏灯，在回答我。")
			sound.emit("ending")
			panel.emit("ending",id)
			save_point.emit("won")
		_:return false
	sound.emit("tap")
	return true

func guardian_entry(shrine:Dictionary)->Vector2:
	# Choose a visible flank even when the player has rotated the camera.
	var candidate=shrine.p
	var best=-INF
	for j in 16:
		var dir=Vector2.from_angle(j*TAU/16.0)
		var p=shrine.p+dir*4.24
		if not walkable(p,.47):continue
		var delta=(p-s.pos).rotated(s.angle)
		var lateral=(p-shrine.p).rotated(s.angle)
		var score=absf(delta.x)*.6+absf(lateral.x)*.86-absf(delta.y)*.42
		if absf(delta.x)<2.6 or absf(lateral.x)<2.45:score-=4.8
		if not _line_open(p,s.pos):score-=1.45
		for o in around(p,3.0):
			if o.h>1.4 and (o.p-p).rotated(s.angle).y>0:score-=.85
		if score>best:
			best=score
			candidate=p
	return nearest_free(candidate,.45)

func sleep_until_morning(_inn:bool)->bool:return false

func refuse(why:String)->bool:
	say(why,"warn",true)
	sound.emit("deny")
	return false

func dismantle(o:Dictionary) -> bool:
	if not o.built or not book.recipes.has(o.k):return false
	if tool_id("hammer")=="":return refuse("先准备一把木槌。")
	if o.has("bin"):
		for v in o.bin:
			if not v.is_empty():return refuse("请先取出所有物品。")
	wear_tool("hammer")
	var refund={}
	for k in book.recipes[o.k].cost:
		var n=floori(book.recipes[o.k].cost[k]*0.55)
		if n>0:refund[k]=n
	give_set(refund,o.p)
	if s.home==o.p and not s.level:s.home=NO_POINT
	erase_fixed(o)
	flash.emit("chop",o.p,"")
	sound.emit("break")
	panel.emit("",0)
	return true


func trade_cost(i:int) -> int:
	var n=int(book.trades[i][2])
	if s.hero==9:
		if n<0:return n-1
		return maxi(1,floori(n*0.8))
	return n

func trade(i:int) -> bool:
	if not at_market():return false
	var it=book.trades[i]
	var n=trade_cost(i)
	var what={it[0]:it[1]}
	var money={"coin":absi(n)}
	var cost=what if n<0 else money
	var reward=money if n<0 else what
	if not affords(cost):return refuse("缺少  "+book.material_text(cost))
	if not bag_can_trade(cost,reward):return refuse("背包满了，先腾出空间。")
	spend(cost)
	give_set(reward)
	sound.emit("coin")
	return true

func at_market()->bool:
	return not closest_kind(TRADERS,s.pos,4.6,false).is_empty() or nearby_resident(8)

func do_job(i:int) -> bool:
	if not at_market() and not nearby_resident() and closest_kind(["postbox"],s.pos,4.6,false).is_empty():return false
	var j=book.jobs[i]
	match s.jobs.get(i,0):
		0:
			s.jobs[i]=1
			say("接下了委托  "+j[0],"loot")
			journal("接受了「"+j[0]+"」。")
		1:
			if not affords(j[3]):return refuse("还没有收齐所需物品。")
			if not bag_can_trade(j[3],j[4]):return refuse("先腾出背包格子再来交付。")
			spend(j[3])
			give_set(j[4])
			s.jobs[i]=2
			var friend=bond(i)
			friend.count=mini(Almanac.COST_GIFT,friend.count+2)
			journal("交付了「"+j[0]+"」。")
			mark("job")
			sound.emit("coin")
			save_point.emit("job")
		_:return false
	return true

func transfer(id:int,from_bag:bool,i:int,one:=false,quiet:=false)->bool:
	var o=world.objects.get(id,{})
	if o.is_empty() or not o.has("bin") or o.p.distance_to(s.pos)>4.5:return false
	var from=s.bag if from_bag else o.bin
	var to=o.bin if from_bag else s.bag
	if i<0 or i>=from.size() or from[i].is_empty():return false
	if from_bag and o.k=="grave":return false
	if book.items[from[i].id].get("key",false):return refuse("灯芯随身携带，无法存放。")
	var got=_pack(to,from[i],to.size() if from_bag else size_bag(),1 if one else -1)
	if got==0:
		if not quiet:refuse("没有可用的空格。")
		return false
	take_at(from,i,got)
	if not quiet:sound.emit("tap")
	if o.k=="grave" and not o.bin.any(func(it):return not it.is_empty()):
		erase_fixed(o)
		if s.grave==o.p and s.level==s.grave_level:s.grave=NO_POINT
		panel.emit("",0)
		say("行囊里的物品都取回来了。","loot")
	return true

func store_matching(id:int)->int:
	var container=world.objects.get(id,{})
	if container.get("k") not in ["chest","fridge"] or not container.has("bin") or container.p.distance_to(s.pos)>4.5:return 0
	var present={}
	for original in container.bin:
		if not original.is_empty():present[original.id]=true
	var transferred=0
	for i in size_bag():
		var it=s.bag[i]
		if it.is_empty() or not present.has(it.id):continue
		var spec=book.items[it.id]
		if spec.get("key",false) or spec.slot!="" or spec.wear>0:continue
		var count_before=it.n
		if transfer(id,true,i,false,true):transferred+=count_before-s.bag[i].get("n",0)
	if transferred==0:
		refuse("没有可存入的同类物品，或箱子已满。")
	else:
		say("已存入 %d 份同类物品。"%transferred,"loot",true)
		sound.emit("tap")
	return transferred

func take_all(id:int):
	var o=obj(id)
	if not o.has("bin"):return
	for i in o.bin.size():
		if not o.bin[i].is_empty():transfer(id,false,i,false,true)
	if o.bin.any(func(it):return not it.is_empty()):say("背包满了。其余物品仍在原处。","warn")
	sound.emit("tap")

func discard(i:int,all:=false) -> bool:
	if i<0 or i>=size_bag() or s.bag[i].is_empty():return false
	if book.items[s.bag[i].id].get("key",false):return refuse("灯芯不能丢弃。")
	var loot=take_at(s.bag,i,s.bag[i].n if all else 1)
	drop_loot(loot,s.pos+s.face*0.48)
	sound.emit("tap")
	return true

func use_item(i:int) -> bool:
	if i<0 or i>=size_bag() or s.bag[i].is_empty():return false
	var it=s.bag[i]
	var id=it.id
	var rec=book.items[id]
	if rec.slot!="":return equip(i)
	if id in ["cone","trapkit"]:
		built_from_kit=true
		placement="sprout" if id=="cone" else "trap"
		place_angle=0
		panel.emit("",0)
		return true
	if id=="sap":
		if refill():return true
		return refuse("装备一盏缺油的手灯再用。")
	if id=="letter":
		return refuse("驿馆正在收集散落的旧信。")
	if id in ["blink","ward","frost","spark"]:
		take_at(s.bag,i,1)
		cast_charm(id)
		panel.emit("",0)
		return true
	if rec.feed==0 and rec.hp==0 and rec.mind==0:
		return refuse("这件材料不能直接使用。")
	if id=="salve" and s.hp>=hero[2]:return refuse("体力已满。")
	if id=="tonic" and s.mind>=hero[4]:return refuse("心神已满。")
	var stale=rec.life>0 and it.fresh<rec.life*day_len*0.25
	var quality=0.65 if stale else 1.0
	var meal=rec.feed>0
	var food_gain=roundi(rec.feed*(1.35 if s.hero==4 else 1.0)*quality)
	var heal=(rec.hp+(5 if s.hero==4 and meal else 0))*(2.0 if id=="salve" and s.hero==6 else 1.0)
	var comfort=rec.mind if not stale else mini(0,rec.mind)-4
	s.food=clampf(s.food+food_gain,0.0,hero[3])
	s.hp=clampf(s.hp+heal,0.0,hero[2])
	s.mind=clampf(s.mind+comfort,0.0,hero[4])
	if meal:s.stats.food+=1
	if id in ["ice","cactus"]:s.chill=48.0
	if id in ["soup","stew","bisque","chowder","porridge"]:s.warm=65.0
	if id=="sorbet":s.chill=108.0
	take_at(s.bag,i,1)
	sound.emit("eat" if meal else "heal")
	flash.emit("heal",s.pos,"")
	say(("吃下了" if meal else "使用了")+rec.label+"   "+benefit(id,stale),"loot",true)
	if s.hp<=0:s.cause=rec.label
	return true

func benefit(id:String,stale:=false) -> String:
	if not book.items.has(id):return ""
	var rec=book.items[id]
	var extra=[]
	var fed=roundi(rec.feed*(1.35 if s.hero==4 else 1.0)*(0.65 if stale else 1.0))
	var heal=(rec.hp+(5 if s.hero==4 and rec.feed>0 else 0))*(2 if id=="salve" and s.hero==6 else 1)
	var comfort=rec.mind if not stale else mini(0,rec.mind)-4
	if fed:extra.append("饱腹%+d"%fed)
	if heal:extra.append("体力%+d"%heal)
	if comfort:extra.append("心神%+d"%comfort)
	if rec.dmg:extra.append("伤害 %d"%rec.dmg)
	if rec.armor:extra.append("减伤 %d%%"%roundi(rec.armor*100))
	return "  ".join(extra)

func cast_charm(id:String):
	match id:
		"blink":
			step_layer(0,LANDING if s.home==NO_POINT else s.home+Vector2(0,1.15))
		"ward":
			s.glow=120.0
			s.mind=minf(hero[4],s.mind+25)
		"frost","spark":
			if id=="frost":s.chill=80
			else:s.warm=60
			for m in world.mobs.values():
				if m.p.distance_to(s.pos)>6.5 or m.tame or (book.mobs[m.k].aggro==0 and m.rage<=0):continue
				if id=="frost":m.slow=7.5
				else:hit_mob(m,94.0,s.pos)
	flash.emit(id,s.pos,"")
	sound.emit("magic")

func hit_mob(_m:Dictionary,_n:float,_src:Vector2):pass

func shrine_guardian(i:int)->Dictionary:
	if i<0 or i>=SHRINES.size() or (s.level==1)!=(i==3):return {}
	if s.bosses.has(Book.BOSS[i]):return {}
	var shrine=closest_kind(["shrine"],SHRINES[i],.5,false)
	if shrine.get("state",0)!=1:return {}
	var mob=world.mobs.get(shrine.get("mob_id",-1),{})
	return mob if mob.get("k","")==Book.BOSS[i] else {}

func shrine_label(i:int)->String:
	var where=Book.GOALS[i]+"神龛"
	if s.bosses.has(Book.BOSS[i]):return where+"  ·  已取回"
	if not shrine_guardian(i).is_empty():return where+"  ·  已苏醒"
	if not season_open(i):return where+"  ·  可献礼"
	return where+"  ·  已开放"

func shrine_route(i:int)->Vector2:
	# Offer a reachable site on this map. Never silently change a pin on another layer.
	if i<0 or i>=SHRINES.size():return NO_POINT
	if s.level and i<3:return CAVE_EXIT
	if not s.level and i==3:
		return CAVE_NORTH if s.pos.distance_squared_to(CAVE_NORTH)<s.pos.distance_squared_to(CAVE_MOUTH) else CAVE_MOUTH
	return shrine_guardian(i).get("p",SHRINES[i])

func cave_goal()->Array:
	if s.won:return ["重游墨晶洞窟","采集星晶，点此标出洞口","village5","nav_exit"]
	if s.bosses.has(Book.BOSS[3]):
		if s.bosses.size()==4:return ["四枚灯芯已齐","先出洞，再去北岸的长灯塔","village5","nav_exit"]
		return ["已取回夜羽灯芯","点此标出洞口，返回地表","village5","nav_exit"]
	if not shrine_guardian(3).is_empty():
		return ["噬夜墨羽已苏醒","避开红圈，点此标记它的位置","magic3","nav_raven"]
	if not season_open(3):
		var at=Book.SEASONS[Book.FESTIVAL[3]]
		var gift=Book.TRIBUTE[3]
		var ready="供礼已备齐，可提前唤醒" if affords(gift) else "可献 "+book.material_text(gift)
		return ["夜羽神龛  ·  "+at+"开启",ready,"magic3","nav_raven"]
	return ["夜羽神龛已开放","携灯向东北走，点此标记神龛","magic3","nav_raven"]

func next_goal() -> Array:
	if s.level:return cave_goal()
	if s.won and not s.done.has("dragon"):
		if s.red_dragon:return ["踏云赤龙","在长灯塔或地面星盘追踪它","wilder15",""]
		return ["长灯余章","带三枚星晶到长灯塔，挑战赤龙","wilder15","nav_tower"]
	if s.won:return ["山谷长明","继续旅行，或去驿馆交付委托","magic8",""]
	if s.bosses.size()==4:return ["带灯芯回家","点此标记北岸的长灯塔","village3","nav_tower"]
	if not s.done.has("gather"):return ["沿河拾取材料","空格拾取落枝、燧石和干草","stock0",""]
	if not s.records.has("axe") and not s.records.has("log") and not s.done.has("camp"):
		return ["做一把石斧","C 手作  ·  树枝 %d/2  燧石 %d/1"%[mini(count("twig"),2),mini(count("flint"),1)],"tools0","axe"]
	if not s.done.has("camp"):
		if not has("log") and not has("axe") and tool_id("axe")=="":
			return ["准备砍树","C 制作石斧，靠近树后按空格","tools0","axe"]
		return ["岸边的第一簇火","C 营地  ·  木材 %d/2  干草 %d/2"%[mini(count("log"),2),mini(count("grass"),2)],"sites0","fire"]
	if not s.recipe_book.has("bench") and s.level==0 and s.bosses.is_empty():
		if tool_id("pick")=="" and count("stone")<3:return ["采矿准备","制作石镐，寻找露出金色的岩石","tools1","pick"]
		return ["搭一张木工台","金粒 %d/1  木材 %d/4  石块 %d/3"%[mini(count("gold"),1),mini(count("log"),4),mini(count("stone"),3)],"sites2","bench"]
	return ["四方长灯   %d / 4"%s.bosses.size(),"M 查看地图   ·   J 查看季节与供礼","magic12",""]
