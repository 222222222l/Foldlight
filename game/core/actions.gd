extends "res://core/pastures.gd"

const WALK_LIMIT=48.0
var route := PackedVector2Array()
var following_marker:=false
var target_id:=0
var target_order:=""
var aim_point:=NO_POINT
var retry:=0.0
var jam:=0.0
var motion:=Vector2.ZERO
var dodge:=0.0
var dodge_cd:=0.0
var dodge_dir:=Vector2.DOWN
var immune:=0.0
var hurt:=0.0
var walk_cycle:=0.0
var swing:=0.0
var weapon:=""
var working:={}
var fishing:={}
var recover:=0.0
var seek_time:=0.0
var recent_target:=0
var response_lock:=0.0
var place_hint:=""
var ui_lock:=false
var tick_counter:=0
var projectiles:Array=[]
var ai_elapsed:=0.0
var air_elapsed:=0.0
var step_time:=0.0
var seen_c=Vector2i(-999,-999)
var near_fire:=false
var lit:=true
var shelter:=false
var feeling:=""
var air_temp:=18.0
var defeat_time:=0.0

func cancel_travel(hard:=true):
	following_marker=false
	route.clear()
	aim_point=NO_POINT
	target_id=0
	target_order=""
	retry=0
	jam=0
	if hard: working={}

func reset_transients():
	cancel_travel()
	cancel_place()
	active_site=0
	place_angle=0
	place_hint=""
	weapon=""
	step_time=0.0
	tick_counter=0
	walk_cycle=0.0
	dodge_dir=Vector2.DOWN
	defeat_time=0.0
	feeling=""
	shelter=false
	working={}
	fishing={}
	projectiles.clear()
	motion=Vector2.ZERO
	dodge=0
	dodge_cd=0.0
	hurt=0
	immune=0
	recover=0
	swing=0
	seek_time=0
	response_lock=0.0
	ai_elapsed=0
	air_elapsed=0
	recent_target=0
	seen_c=Vector2i(-999,-999)
	ui_lock=false
	near_fire=false
	lit=true

func start_dodge(v:Vector2):
	if dodge_cd>0 or s.ended or not fishing.is_empty():return
	cancel_travel()
	dodge_dir=v.normalized() if v.length_squared()>0.05 else s.face
	dodge=0.19
	dodge_cd=1.1
	immune=maxf(immune,0.23)
	flash.emit("dash",s.pos,"")
	sound.emit("dash")

func attack_reach()->float:
	var w=equip_id("hand")
	if w=="" or book.items[w].dmg<=0:return 1.65
	if w=="bow" and not has("arrow"):return 1.65
	return book.items[w].range

func reach(o:Dictionary,order:="use") -> float:
	if order=="attack":return attack_reach()+minf(0.68,o.h*0.17)
	if o.k=="fishspot":return 3.35
	if book.mobs.has(o.k):return 2.0
	return 1.64+o.get("r",0)

func action_name(o:Dictionary) -> String:
	if o.is_empty():return ""
	var k=o.k
	if k=="drop":return "拾起"
	if k=="crag":return ""
	if book.flora.has(k):
		if o.ready>s.time:return "再生中"
		var tool=book.flora[k].tool
		if tool!="" and tool_id(tool)=="":return "需要"+book.title(tool)
		return {"axe":"砍伐","pick":"开采","hoe":"挖掘","":"采集"}[tool]
	if book.mobs.has(k):
		if k in ["seal","gull"]:return "观赏"
		if o.has("barn"):return "牧场簿"
		if s.get("leading",-1)==o.id:return "放归"
		if bell_at(o):return "摇铃引路"
		if o.tame:return "抚摸"
		if k in Almanac.FRIENDLY:return friendly_word(o)
		return "攻击"
	if k in CONTAINERS:return "打开"
	if k=="fishspot":return "垂钓" if o.ready<=s.time else "鱼群散去"
	if k=="gate" or k=="exit":return "穿行"
	if k in TRADERS:return "拜访"
	if k=="sprout":return "生长中"
	return "查看"

func can_gather(o:Dictionary) -> bool:
	if o.get("fringe",false):return false
	if o.k=="drop":return _capacity(s.bag,o.item.id,size_bag())>0
	if o.ready>s.time or not book.flora.has(o.k):return false
	var tool=book.flora[o.k].tool
	return tool=="" or tool_id(tool)!=""

func nearby(attack:=false,automatic:=false) -> Dictionary:
	var best={}
	var score=1000.0
	if attack:
		for m in world.mobs.values():
			if m.tame or m.k in Almanac.PEACEFUL or not dangerous(m):continue
			var d=m.p.distance_to(s.pos)
			if d>maxf(6,attack_reach()+0.8):continue
			if d<score:
				best=m
				score=d
		return best
	for o in around(s.pos,4.0 if automatic else 2.85):
		if o.get("fringe",false):continue
		if o.k=="crag" or o.k=="sprout" or (book.flora.has(o.k) and o.ready>s.time):continue
		var d=o.p.distance_to(s.pos)-o.r
		var collect=can_gather(o)
		if automatic and not collect:continue
		if not collect and d>1.94:continue
		var cost=d+(0 if collect else 0.48)
		if o.k=="drop":cost-=0.55
		cost-=s.face.dot(s.pos.direction_to(o.p))*0.25
		if cost<score:
			best=o
			score=cost
	if not automatic:
		for m in world.mobs.values():
			if m.k not in Almanac.FRIENDLY:continue
			var d=m.p.distance_to(s.pos)
			if d<=2.1 and d+0.34<score:
				score=d+0.34
				best=m
	return best

func dangerous(m:Dictionary)->bool:
	return not m.tame and not m.k in Almanac.PEACEFUL and (book.mobs[m.k].aggro>0 or m.rage>0.0 or m.boss)

func interact(order:="use",id:=0):
	if s.ended or ui_lock:return
	if not fishing.is_empty():
		reel()
		return
	var o=obj(id) if id>0 else nearby(order=="attack")
	if o.get("fringe",false):return
	if o.is_empty():
		if order=="attack" and recover<=0 and working.is_empty():
			sound.emit("swing")
			flash.emit("swipe",s.pos+s.face*0.76,"")
			swing=0.35
			weapon=equip_id("hand")
			recover=0.45
		elif order!="attack":say("走近树枝、野草或其他物品再试。")
		return
	if o.k=="crag":return
	if book.mobs.has(o.k):
		if order!="attack" and action_name(o)=="攻击":
			if not dangerous(o):
				say(display_name(o)+"正在觅食。右键可以狩猎。")
				return
			order="attack"
		if o.tame or o.k in Almanac.PEACEFUL or sheltered(o):order="use"
	else:order="use"
	if order=="use" and book.flora.has(o.k):
		if o.ready>s.time:
			say(display_name(o)+"还需 "+time_text(o.ready-s.time)+" 再生。")
			return
		if not can_gather(o):
			var tool=book.flora[o.k].tool
			refuse("需要"+book.title(tool)+"，按 C 打开手作。")
			return
	if target_id==o.id and target_order==order and (not working.is_empty() or not route.is_empty()):return
	cancel_travel()
	target_id=o.id
	target_order=order
	retry=0
	if s.pos.distance_to(o.p)>reach(o,order): navigate(o.p,reach(o,order))
	else:_perform(o,order)

func walk_to(p:Vector2):
	if s.ended:return
	if not fishing.is_empty():stop_fishing()
	cancel_travel()
	if not s.level and not at_sea() and wet_land(p)<-0.18 and bridge_near(p)==1000:
		say("河水很深，请从木桥过河。")
		flash.emit("splash",p,"")
		return
	navigate(nearest_free(p),0.0)

func walk_marker()->bool:
	var p=s.pins[s.level]
	if p==NO_POINT or s.ended:return false
	var stop=.24
	for o in around(p,1.7):
		if o.p.distance_to(p)>.72 or o.k in ["drop","crag"]:continue
		stop=maxf(stop,1.16+o.r)
	if s.pos.distance_to(p)<stop+.2:
		return refuse("你已经到达路标附近了。")
	if wet_land(p)<-.08 and bridge_near(p)==1000:
		p=nearest_free(p)
	if not walkable(p) and stop<1.:p=nearest_free(p)
	var path=path_to(s.pos,p,stop)
	if path.is_empty() or path[-1].distance_to(p)>stop+.62:
		path=path_to(s.pos,p,stop,true)
	if path.is_empty() or path[-1].distance_to(p)>stop+.62:
		return refuse("无法走到这里，试试标记旁边的空地。")
	if not fishing.is_empty():stop_fishing()
	cancel_place()
	cancel_travel()
	route=path
	aim_point=path[-1]
	following_marker=true
	return true

func navigate(p:Vector2,dist:float):
	retry=0.42
	if p.distance_to(s.pos)>WALK_LIMIT:
		say("目标还太远，走到 48 米内再试。","warn")
		cancel_travel()
		return
	route=path_to(s.pos,p,maxf(0.0,dist-0.12))
	if route.is_empty():
		say("这里走不过去，试试绕开障碍。","warn")
		cancel_travel()
		return
	aim_point=route[-1]

func _perform(o:Dictionary,order:String):
	if recover>0 or not working.is_empty():return
	s.face=s.pos.direction_to(o.p) if s.pos!=o.p else s.face
	route.clear()
	aim_point=NO_POINT
	if order=="attack":
		var w=equip_id("hand")
		if w!="" and book.items[w].dmg<=0:w=""
		if w=="bow" and not has("arrow"):
			say("木箭已用完，按 C 补充。","warn")
			w=""
		start_work("attack",o.id,0.18 if w!="bow" else 0.24,w)
	elif book.flora.has(o.k):
		var tool=book.flora[o.k].tool
		if o.ready>s.time or (tool!="" and tool_id(tool)==""):
			cancel_travel()
			return
		start_work("gather",o.id,0.28 if tool=="" else 0.34,tool_id(tool) if tool!="" else "")
	elif o.k=="drop":
		collect_drop(o)
		cancel_travel()
	elif o.k=="fishspot":
		catch_fish(o)
		cancel_travel()
	elif book.mobs.has(o.k):
		tend(o)
		cancel_travel()
	elif o.k=="sprout":
		say("树苗正在长大，还需 "+time_text(o.finish-s.time))
		cancel_travel()
	else:
		active_site=o.id
		cancel_travel()
		motion=Vector2.ZERO
		panel.emit("storage" if o.k in CONTAINERS else "site",o.id)

func start_work(verb:String,id:int,duration:float,implement:String):
	working={"verb":verb,"id":id,"time":duration,"duration":duration,"tool":implement}
	recent_target=id
	swing=duration+0.14
	weapon=implement
	if verb=="attack":sound.emit("swing")

const GROUND_REACH=1.64
const PILE_STEP=1.18
const PILE_MAX=9999

func _pile_link_clear(a:Vector2,b:Vector2)->bool:
	if not s.level and not at_sea():
		for i in 6:
			var point=a.lerp(b,i*.2)
			if wet_land(point)<-.05 and bridge_near(point)==1000:return false
	# Items on a garden bed do not require a player-width corridor. Never
	# cross a closed gate, wall, building, tree trunk or natural obstruction.
	for blocker in around((a+b)*.5,2.7):
		if blocker.r<=0.0 or blocker.k in ["farm","glass","spike","trap"] or dormant(blocker):continue
		if blocker.k=="door" and blocker.get("open",false):continue
		var nearest=Geometry2D.get_closest_point_to_segment(blocker.p,a,b) if a!=b else a
		if nearest.distance_squared_to(blocker.p)<blocker.r*blocker.r:return false
	return true

func merge_ground():
	# A pile may hold more than one bag stack. Never combine food, tools,
	# equipment, quest objects, the current target or unlike item states.
	# Anchors don't move, so one pass cannot chain across a row of piles.
	var piles={}
	var merged=0
	for id in world.managed.keys():
		if id==target_id:continue
		var o=world.objects.get(id,{})
		if o.get("k")!="drop" or not o.has("item"):continue
		var it=o.item
		var spec=book.items[it.id]
		if spec.slot!="" or spec.stack<=1 or spec.life>0 or spec.wear>0 or spec.get("key",false):continue
		if not piles.has(it.id):piles[it.id]=[]
		var group=piles[it.id]
		for other in group:
			if other.item.dur!=it.dur or other.item.fresh!=it.fresh or other.item.n>=PILE_MAX:continue
			if o.p.distance_squared_to(other.p)>PILE_STEP*PILE_STEP:continue
			# A wall or a bank can run between very close objects.
			if not _pile_link_clear(o.p,other.p):continue
			var n=mini(it.n,PILE_MAX-other.item.n)
			other.item.n+=n
			other.rev+=1
			it.n-=n
			if it.n<=0:break
		if it.n<=0:
			erase_fixed(o)
			merged+=1
		elif it.n<PILE_MAX:group.append(o)
	return merged

func nearby_drops()->Array:
	var list=[]
	for o in around(s.pos,GROUND_REACH):
		if o.k=="drop" and o.item.n>0:list.append(o)
	list.sort_custom(_ground_order)
	return list

func _ground_order(a:Dictionary,b:Dictionary)->bool:
	var d1=s.pos.distance_squared_to(a.p)
	var d2=s.pos.distance_squared_to(b.p)
	if d1==d2:return a.id<b.id
	return d1<d2

func _take_drop(o:Dictionary,limit:=-1)->int:
	if o.get("k")!="drop" or not world.objects.has(o.id) or o.p.distance_to(s.pos)>GROUND_REACH+.04:return 0
	var got=_pack(s.bag,o.item,size_bag(),limit)
	if got<=0:return 0
	s.records[o.item.id]=true
	o.item.n-=got
	bag_rev+=1
	if o.item.n<=0:erase_fixed(o)
	return got

func pick_from_bag(id:int,one:=false)->bool:
	var o=world.objects.get(id,{})
	if o.get("k")!="drop" or o.p.distance_to(s.pos)>GROUND_REACH:return refuse("物品已不在手边。")
	return collect_drop(o,1 if one else book.items[o.item.id].stack)

func gather_ground()->int:
	var found=nearby_drops()
	if found.is_empty():return 0
	var n=0
	for o in found:n+=_take_drop(o)
	if n<=0:
		refuse("行囊已满，地上的物品未移动。")
		return 0
	mark("gather")
	var left=not nearby_drops().is_empty()
	say("收好 %d 份物品。"%n+("行囊已满，其余物品留在原处。" if left else ""),"warn" if left else "loot",true)
	sound.emit("pickup")
	return n

func collect_drop(o:Dictionary,limit:=-1):
	var what=o.item.id
	var got=_take_drop(o,limit)
	if got<=0:return refuse("行囊没有空位了。")
	say("＋ "+book.title(what)+" ×"+str(got),"loot",true)
	flash.emit("pickup",o.p,book.items[what].icon)
	sound.emit("pickup")
	mark("gather")
	return true

func resolve_work():
	var task=working
	working={}
	var o=obj(task.id)
	if o.is_empty():
		cancel_travel()
		return
	if s.pos.distance_to(o.p)>reach(o,"attack" if task.verb=="attack" else "use")+0.38:
		if task.verb=="attack":recover=0.2
		return
	if task.verb=="attack":
		recover=0.38
		var id=task.tool
		if id=="fangblade":recover=0.24
		if equip_id("hand")!=id:id=""
		if id=="bow" and not spend({"arrow":1}):
			cancel_travel()
			return
		if id in ["bow","staff"]:
			var kind="arrow" if id=="bow" else "star"
			projectiles.append({"p":s.pos,"start":s.pos,"goal":o.p,"elapsed":0.0,"total":maxf(0.1,s.pos.distance_to(o.p)/16.0),"kind":kind,"target":o.id,"dmg":attack_power(id)})
			sound.emit("arrow" if id=="bow" else "magic")
			recover=0.55
		else:
			flash.emit("swipe",s.pos+s.face*0.88,"")
			hit_mob(o,attack_power(id),s.pos)
		if id!="":wear_tool(id)
		if not world.mobs.has(task.id):cancel_travel()
	else:
		harvest(o,task.tool)

func harvest(o:Dictionary,tool:String):
	if not book.flora.has(o.k) or o.ready>s.time or o.get("fringe",false):
		cancel_travel()
		return
	var spec=book.flora[o.k]
	if spec.tool!="" and (tool=="" or (not has(tool) and equip_id("hand")!=tool)):
		cancel_travel()
		return
	var strength=1
	if (spec.tool=="axe" and s.hero==1) or (spec.tool=="pick" and s.hero==3):strength+=1
	if tool in ["goldaxe","goldpick"]:strength*=2
	o.hits+=strength
	if tool!="":wear_tool(tool)
	flash.emit("chop" if spec.tool!="" else "harvest",o.p,"")
	sound.emit({"axe":"chop","pick":"mine","hoe":"dig","":"harvest"}[spec.tool])
	recover=0.14
	if o.hits<spec.hits:
		if spec.tool!="" and tool_id(spec.tool)=="":cancel_travel()
		return
	var drops=spec.drops.duplicate()
	if s.hero==1 and drops.has("log"):drops.log+=1
	if s.hero==3 and spec.tool=="pick":
		var extra={"ore":"gold","crystal":"shard","rock":"stone","ice":"ice"}.get(o.k,"stone")
		drops[extra]=drops.get(extra,0)+1
	if o.k in ["grass","flower"] and (s.hero==2 or rng.randf()<0.38):drops.seed=1
	if o.k=="flower":
		s.mind=minf(hero[4],s.mind+5)
		if s.hero==6:drops.herb+=1
	if o.k in ["tree","palm","blossom"] and rng.randf()<0.42:drops.sap=1
	if o.k=="cactus" and equip_id("body")=="" and equip_id("charm")!="boots":s.hp=maxf(1.0,s.hp-1)
	if o.k=="hive":
		for b in world.mobs.values():
			if b.k=="bee" and b.p.distance_to(o.p)<5.5:b.rage=7.0
	if o.k=="cache": drops[choose(["gear","gold","bread","silk","shard"])]=rng.randi_range(1,3)
	if spec.delay>0 and o.k!="web":
		o.ready=s.time+spec.delay*day_len
		o.hits=0
		o.rev+=1
	else:
		if o.k in ["tree","fir","palm","blossom"]:
			add_fixed("stump",o.p,{"old":o.k,"born":s.time})
		erase_fixed(o)
	give_set(drops,o.p)
	s.stats.harvest+=1
	mark("gather")
	flash.emit("pickup",o.p,book.items[drops.keys()[0]].icon)
	cancel_travel()

func tend(m:Dictionary):
	if pasture_action(m):return
	if m.ready>s.time:
		say("让它休息一下。  "+time_text(m.ready-s.time))
		return
	if m.k not in ["hen","sheep","dog"]:
		nurture(m)
		return
	match m.k:
		"hen":
			m.ready=s.time+day_len*0.8
			give_set({"egg":1})
			sound.emit("cluck")
		"sheep":
			if tool_id("shears")=="":
				refuse("需要剪刀。在木工台附近制作。")
				return
			m.ready=s.time+day_len*1.4
			wear_tool("shears")
			give_set({"wool":3})
			sound.emit("sheep")
		"dog":
			if not m.tame:
				var id=""
				for meat in ["meat","roast","jerky","fish"]:
					if has(meat):
						id=meat
						break
				if id=="":
					refuse("带一份肉或鱼来，它就愿意跟着你。")
					return
				spend({id:1})
				m.tame=true
				s.pet=m.id
				mark("dog")
				say("牧犬「栗子」决定跟着你。","loot")
				journal("和牧犬栗子结伴。")
			else:
				s.mind=minf(hero[4],s.mind+7)
				m.hp=minf(book.mobs.dog.hp,m.hp+28)
				say("栗子摇了摇尾巴。  心神 +7","loot")
			m.ready=s.time+28
			sound.emit("dog")
	flash.emit("heal",m.p,"")

func catch_fish(o:Dictionary):
	if o.ready>s.time:
		say("等鱼群再游回来。")
		return
	if tool_id("rod")=="":
		refuse("带一支钓竿来。按 C 制作。")
		return
	fishing={"id":o.id,"p":o.p,"timer":rng.randf_range(1.5,3.2)*(0.55 if s.hero==7 else 1.0),"bite":false}
	weapon="rod"
	sound.emit("splash")
	flash.emit("splash",o.p,"")
	say("保持安静，等浮漂下沉……")

func stop_fishing():
	fishing={}
	weapon=""

func reel():
	if fishing.is_empty():return
	var o=obj(fishing.id)
	if fishing.bite and not o.is_empty():
		wear_tool("rod")
		o.ready=s.time+day_len*0.21
		give_set({"fish":2 if s.hero==7 else 1})
		s.stats.fish+=1
		mark("fish")
		flash.emit("pickup",o.p,"food4")
		sound.emit("pickup")
	else:
		say("收早了，鱼还没咬钩。")
	stop_fishing()

func attack_power(id:String)->float:
	var n=9 if id=="" else book.items[id].dmg
	return n*(1.30 if s.hero==5 or (s.hero==11 and id=="staff") else 1.0)

func player_step(dt:float,axis:Vector2,hold:bool,fight:bool):
	immune=maxf(immune-dt,0)
	dodge_cd=maxf(dodge_cd-dt,0)
	recover=maxf(recover-dt,0)
	retry-=dt
	hurt=maxf(0,hurt-dt)
	swing=maxf(0,swing-dt)
	seek_time-=dt
	response_lock-=dt
	var dir=axis
	var was=s.pos
	if not fishing.is_empty():
		if axis.length_squared()>0.01:
			stop_fishing()
		else:
			fishing.timer-=dt
			if fishing.timer<=0:
				if fishing.bite:
					say("它挣脱了。")
					stop_fishing()
				else:
					fishing.timer=2.1 if s.hero==7 else 1.5
					fishing.bite=true
					sound.emit("splash")
					flash.emit("splash",fishing.p,"")
			return
	if dodge>0:
		dodge-=dt
		s.pos=slide(s.pos,dodge_dir*dt*12.8)
		s.face=dodge_dir
	elif axis.length_squared()>0.01:
		# Uninterrupted directional input takes priority over the queued path.
		if target_order!="attack" or not fight:
			cancel_travel()
		if fight and recover<=0 and working.is_empty():
			var enemy=nearby(true)
			if not enemy.is_empty() and enemy.p.distance_to(s.pos)<=reach(enemy,"attack"):interact("attack",enemy.id)
	else:
		if not working.is_empty():
			working.time-=dt
			if working.time<=0:resolve_work()
		if seek_time<=0 and working.is_empty() and recover<=0 and target_id==0:
			if fight:
				var e=nearby(true)
				if not e.is_empty():interact("attack",e.id)
			elif hold:
				var tar=nearby(false,true)
				if not tar.is_empty():interact("use",tar.id)
			seek_time=0.13
		if target_id!=0 and working.is_empty():
			var tar=obj(target_id)
			if tar.is_empty():cancel_travel()
			elif tar.p.distance_to(s.pos)<=reach(tar,target_order):
				route.clear()
				aim_point=NO_POINT
				_perform(tar,target_order)
			elif route.is_empty() and tar.p.distance_to(s.pos)>WALK_LIMIT:
				cancel_travel()
			elif retry<=0 and (route.is_empty() or (book.mobs.has(tar.k) and aim_point.distance_to(tar.p)>reach(tar,target_order)+0.15)):
				navigate(tar.p,reach(tar,target_order))
		while not route.is_empty() and route[0].distance_to(s.pos)<0.005:
			route.remove_at(0)
			if route.is_empty():
				aim_point=NO_POINT
				if following_marker:
					following_marker=false
					sound.emit("tap")
					say("已到达路标附近。","loot")
		if not route.is_empty() and working.is_empty():dir=s.pos.direction_to(route[0])
	if not working.is_empty() and axis.length_squared()>0.01 and fight:
		working.time-=dt
		if working.time<=0:resolve_work()
	if dir.length_squared()>0.01 and dodge<=0:
		var speed=4.5*(1.15 if s.hero==0 else 1.0)*(1.25 if equip_id("charm")=="boots" else 1.0)
		if afloat():speed=sea_speed(dir.normalized())
		if s.cooldowns.get("tailwind",0.)>s.time:speed*=1.36
		if road_dist(s.pos)<PATH_W:speed*=1.09
		if courier() and not night() and s.level==0:speed*=1.12
		if s.food<=0 or s.temp<0:speed*=0.83
		var amount=speed*dt
		if not route.is_empty() and axis.length_squared()<0.01:amount=minf(amount,s.pos.distance_to(route[0]))
		s.pos=slide(s.pos,dir.normalized()*amount)
		if working.is_empty():s.face=dir.normalized()
		if was.distance_to(s.pos)<dt*0.45 and not route.is_empty():
			jam+=dt
			if jam>0.33:
				cancel_travel()
				say("前面过不去，换个方向试试。")
		else:jam=0
	motion=(s.pos-was)/maxf(dt,0.0001)
	var moved=was.distance_to(s.pos)
	if moved>0.001:
		walk_cycle+=moved*3.55
		s.stats.distance+=moved
		step_time+=moved
		if step_time>=1.32:
			step_time-=1.32
			if afloat():
				if step_time<.7 and tick_counter%3==0:sound.emit("stream")
			else:sound.emit("woodstep" if bridge_near(s.pos)!=1000 else "step")
		if map_tile(s.pos)!=seen_c:
			seen_c=map_tile(s.pos)
			explore()
