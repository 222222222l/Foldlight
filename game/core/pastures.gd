extends "res://core/settlement.gd"
## The animals in the barn are the same individuals that followed the player.
## Stock IDs belong to the surface, even while the traveler explores the cave.
const HERD_LIMIT=6
const NURSERY_SCALE=[.62,.60,.64,.66]
const SOUND_BY_KIND=["sheep","sheep","cluck","cluck"]

func place_reason(p:Vector2)->String:
	if s.level and placement in Almanac.RANCH:return "请在地面上建造牧场。"
	return super.place_reason(p)

func put_down(p:Vector2)->bool:
	if not super.put_down(p):return false
	var site=obj(s.uid)
	if site.k=="barn":
		site.merge({"stock":[],"feed":0,"goods":{},"streak":{},"last_fed":-1,"groomed":-1,"last_round":day(),"total_born":0})
	return true

func flock_mates(o:Dictionary)->Array:
	var result=[]
	var animals=s.levels[0].mobs
	for id in o.get("stock",[]):
		var m=animals.get(id,{})
		if m.get("barn",-1)==o.id:result.append(m)
	return result

func supply_limit(barn:Dictionary)->int:
	for id in s.levels[0].managed:
		var o=s.levels[0].objects.get(id,{})
		if o.get("k","")=="manger" and o.p.distance_squared_to(barn.p)<=36:return 36
	return 12

func guided_animal()->Dictionary:
	return s.levels[0].mobs.get(s.get("leading",-1),{})

func sheltered(m:Dictionary)->bool:
	return m.has("barn") or s.get("leading",-1)==m.id

func bell_at(m:Dictionary)->bool:
	return not s.level and m.k in Almanac.STOCK and not m.has("lost") and equip_id("hand")=="bell" and s.get("voyage",{}).is_empty()

func let_go(m:Dictionary):
	s.leading=-1
	m.erase("footprint")
	m.home=m.p
	m.move=Vector2.ZERO
	m.mode="idle"
	m.timer=2.0

func pasture_action(m:Dictionary)->bool:
	if m.has("barn"):
		var barn=obj(m.barn)
		if barn.is_empty() or s.pos.distance_to(barn.p)>4.8:return refuse_herd()
		panel.emit("herd",m.barn)
		return true
	if m.k not in Almanac.STOCK:return false
	if s.get("leading",-1)==m.id:
		let_go(m)
		say(book.title(m.k)+"停下脚步，回到了草地。","loot")
		return true
	if not bell_at(m):return false
	if not guided_animal().is_empty():refuse("已经有一只动物跟着你。先把它领回牧棚吧。")
	elif m.rage>0:refuse("它还在生气，等一会儿再摇铃。")
	elif not spend({"fodder":1}):refuse("需要一份草料，用两束干草和一份菜籽手作。")
	else:
		s.leading=m.id
		m.footprint=[s.pos]
		m.mode="idle"
		m.timer=0
		m.rage=0
		wear_tool("bell")
		sound.emit("coin")
		sound.emit(SOUND_BY_KIND[Almanac.STOCK.find(m.k)])
		flash.emit("heal",m.p,"")
		say(book.title(m.k)+"跟着你了。到牧棚入栏，点它可以放归。","loot",true)
	return true

func refuse_herd()->bool:
	refuse("走近红顶牧棚，再打开牧场簿。")
	return true

func next_goal()->Array:
	var a=guided_animal()
	if not a.is_empty() and s.level==0:
		return ["牧铃   ·   "+book.title(a.k),"带到红顶牧棚入栏，点它可放归","pasture8","barn"]
	return super.next_goal()

func site_status(o:Dictionary)->String:
	if o.get("burn",0)>0:return super.site_status(o)
	if o.k=="barn":
		return "动物  %d / %d     草料  %d / %d"%[o.stock.size(),HERD_LIMIT,o.feed,supply_limit(o)]
	if o.k in ["manger","churn","creamery"]:return book.places[o.k].note
	return super.site_status(o)

func site_options(o:Dictionary)->Array:
	var extra=[]
	match o.k:
		"barn":
			var a=guided_animal()
			if not a.is_empty():extra.append(["board","让"+book.title(a.k)+"入栏","等动物走到牧棚旁，再安顿它。"])
			extra.append(["herd","打开牧场簿","查看动物、喂食、梳毛、收取出产"])
			extra.append(["c7","置办牧具","在手作页查看牧铃、草料和奶制品"])
		"churn","creamery","manger":
			extra.append(["c7","牧场手作","查看牧场配方"])
		"loom":extra.append(["knit","织毛线","毛线团 ×1   →   细布 ×2"])
	extra.append_array(super.site_options(o))
	return extra

func manage(id:int,key:String)->bool:
	var o=world.objects.get(id,{})
	if o.is_empty() or o.p.distance_to(s.pos)>4.8:return false
	if o.k=="loom" and key=="knit":
		if not spend({"yarn":1}):return refuse("需要毛线团，替牧棚里的羊梳毛试试。")
		give_set({"cloth":2})
		sound.emit("craft")
		return true
	if o.k!="barn" or key not in ["herd","board","supply","groom","produce","withdraw"]:return super.manage(id,key)
	match key:
		"board":
			var a=guided_animal()
			if a.is_empty() or a.has("barn") or a.k not in Almanac.STOCK:return false
			if a.p.distance_to(o.p)>6.75:return refuse("伙伴还在赶路，走近牧棚等它跟上。")
			if o.stock.size()>=HERD_LIMIT:return refuse("牧棚已经住满了。")
			let_go(a)
			adopt(o,a)
			say(a.nickname+"喜欢这里的干草。","loot",true)
			sound.emit(SOUND_BY_KIND[Almanac.STOCK.find(a.k)])
			panel.emit("herd",id)
		"herd":panel.emit("herd",id)
		"supply":
			var n=mini(count("fodder"),supply_limit(o)-o.feed)
			if o.feed>=supply_limit(o):return refuse("储草已满。旁边放置长食槽可多存草料。")
			if n<=0 or not spend({"fodder":n}):return refuse("请先在手作的牧场页制作草料。")
			o.feed+=n
			say("补进了 %d 份草料。"%n,"loot",true)
		"withdraw":
			if o.feed<=0:return refuse("牧棚里没有存草。")
			give_set({"fodder":o.feed},o.p)
			o.feed=0
		"groom":
			if o.stock.is_empty():return refuse("这里还没有动物。")
			if o.groomed==day():return refuse("今天已经梳理过了。")
			if tool_id("brush")=="":return refuse("需要一把木梳。")
			wear_tool("brush")
			o.groomed=day()
			s.mind=minf(hero[4],s.mind+10)
			say("动物们很开心。明早喂饱后会增产。","loot",true)
		"produce":
			if o.goods.is_empty():return refuse("还没有出产。每天清晨需要足够的草料。")
			give_set(o.goods,o.p)
			o.goods.clear()
	sound.emit("tap")
	o.rev+=1
	world_rev+=1
	return true


func release_animal(id:int,which:int)->bool:
	var o=world.objects.get(id,{})
	var m=world.mobs.get(which,{})
	if o.get("k","")!="barn" or s.pos.distance_to(o.p)>4.8 or m.get("barn",0)!=id:return false
	if m.get("young",0)>0:return refuse("等它长大后再放归。")
	o.stock.erase(m.id)
	m.erase("barn")
	m.erase("nickname")
	m.erase("young")
	m.erase("resting_spot")
	m.ready=s.time+day_len
	m.home=m.p
	m.mode="idle"
	m.timer=1.
	m.rage=0
	o.streak[m.k]=0
	say(book.title(m.k)+"回到了草地上。","loot",true)
	return true

func dismantle(o:Dictionary)->bool:
	if o.k=="barn" and (not o.stock.is_empty() or not o.goods.is_empty() or o.feed>0):
		return refuse("请先放归所有成畜，取出草料和出产。")
	return super.dismantle(o)

func adopt(o:Dictionary,m:Dictionary,baby:=false):
	var index=Almanac.STOCK.find(m.k)
	var kin=flock_mates(o)
	var name_offset=posmod(o.id+m.id,Almanac.FARM_NAMES.size())
	var name=Almanac.FARM_NAMES[name_offset]
	for i in Almanac.FARM_NAMES.size():
		name=Almanac.FARM_NAMES[(name_offset+i)%Almanac.FARM_NAMES.size()]
		if kin.all(func(a):return a.nickname!=name):break
	var site=0
	for n in HERD_LIMIT:
		if kin.all(func(other):return other.resting_spot!=n):
			site=n
			break
	o.stock.append(m.id)
	m.nickname=name
	m.resting_spot=site
	m.barn=o.id
	m.young=2 if baby else 0
	m.h=book.mobs[m.k].h*(NURSERY_SCALE[index] if baby else 1.)
	m.home=o.p+Vector2.from_angle(PI*(.07+.86*float(site)/5.)+float(o.turn)*PI*.25)*(2.45+.68*(site%2))
	m.rage=0
	m.timer=0
	m.hit=0
	m.move=Vector2.ZERO
	m.rev+=1
	world_rev+=1

func pasture_morning():
	var area=s.levels[0]
	for id in area.managed.keys():
		var o=area.objects.get(id,{})
		if o.get("k","")!="barn" or o.get("last_round",0)>=day():continue
		o.last_round=day()
		var members=flock_mates(o)
		if members.is_empty():continue
		if o.feed<members.size():
			o.streak.clear()
			if not s.level:say("牧棚草料不足，今日停产。","warn")
			continue
		o.feed-=members.size()
		o.last_fed=day()
		var adults={}
		var combed=o.groomed==day()-1
		for m in members:
			if m.young>0:
				m.young-=1
				if m.young==0:
					m.h=book.mobs[m.k].h
					m.rev+=1
					journal("牧棚里的"+m.nickname+"长大了。")
					world_rev+=1
				continue
			var product=Almanac.PRODUCE[Almanac.STOCK.find(m.k)]
			o.goods[product]=mini(24,o.goods.get(product,0)+(2 if combed else 1))
			adults[m.k]=adults.get(m.k,0)+1
		if combed and adults.has("sheep"):o.goods.yarn=mini(24,o.goods.get("yarn",0)+1)
		for animal in Almanac.STOCK:
			if season()==1 or adults.get(animal,0)<2 or o.stock.size()>=HERD_LIMIT:
				o.streak[animal]=0
				continue
			o.streak[animal]=o.streak.get(animal,0)+1
			if o.streak[animal]<2:continue
			o.streak[animal]=0
			var child=spawn_mob(animal,o.p+Vector2.DOWN*1.67,{},area)
			adopt(o,child,true)
			o.total_born+=1
			var report="牧棚添了一只"+Almanac.CALVES[Almanac.STOCK.find(animal)]+"，叫"+child.nickname+"。"
			journal(report)
			if s.level==0:say(report,"loot",true)
		o.rev+=1


func stock_step(m:Dictionary,dt:float):
	m.move=Vector2.ZERO
	m.hit=maxf(0,m.hit-dt)
	m.rage=0
	var old=m.p
	if m.has("barn"):
		var shed=world.objects.get(m.barn,{})
		if shed.is_empty():
			m.erase("barn")
			m.erase("nickname")
			m.erase("young")
			m.h=book.mobs[m.k].h
			m.home=m.p
			world_rev+=1
			return
		if m.p.distance_squared_to(s.pos)>625:return
		m.timer-=dt
		if m.timer<=0:
			m.timer=2.5+1.45*sin(m.v+s.time)
			m.graze=m.home+Vector2.from_angle(m.v*1.65+s.time)*(.2 if night() else .86)
		var goal=m.get("graze",m.home)
		# Keep the larger cutouts from merging with one another when the herd gathers.
		var push=Vector2.ZERO
		for other_id in shed.stock:
			if other_id==m.id:continue
			var other=world.mobs.get(other_id,{})
			if other.is_empty():continue
			var space=.71*(m.h+other.h)
			var gap=m.p.distance_to(other.p)
			if gap<space:
				var away=other.p.direction_to(m.p) if gap>.001 else Vector2.from_angle(m.resting_spot*1.04)
				push+=away*(space-gap)
		var from_hero=m.p.distance_to(s.pos)
		if from_hero<m.h*.65+.55:
			push+=s.pos.direction_to(m.p)*(m.h*.65+.55-from_hero)*1.55
		if push.length()>.12:goal=m.p+push+(.14*(goal-m.p)).limit_length(.22)
		if m.p.distance_to(goal)>.17:
			var step=m.p.direction_to(goal)*(1.32 if m.p.distance_to(goal)>1.6 else .52)
			m.p=slide(m.p,step*dt,.18,false,true)
			if m.p==old:m.timer=0
		elif m.p.distance_to(s.pos)<1.75:m.face=m.p.direction_to(s.pos)
	else:
		if m.p.distance_to(s.pos)>16.:
			let_go(m)
			say(book.title(m.k)+"没有跟上，停在了原处。","warn")
			return
		if m.footprint.is_empty() or m.footprint[-1].distance_to(s.pos)>.26:m.footprint.append(s.pos)
		# Trace the route taken by the player rather than cutting across the river.
		if m.footprint.size()<=4 and m.p.distance_to(s.pos)<1.28:return
		var left=dt*(4.+minf(m.footprint.size()*.17,4.))
		while left>0. and not m.footprint.is_empty():
			var next=m.footprint[0]
			var dist=m.p.distance_to(next)
			m.p=m.p.move_toward(next,left)
			left-=dist
			if m.p.distance_to(next)<.001:m.footprint.pop_front()
			else:break
	m.move=(m.p-old)/maxf(.001,dt)
	if m.move.length_squared()>.01:m.face=m.move.normalized()

# A harvested population recovers away from the player, in its original habitat.
# This is a replacement budget, not an unbounded stream of random spawns.
func wildlife_return(m:Dictionary):
	if m.boss or sheltered(m) or m.has("den") or m.has("siege") or m.has("lost"):return
	if m.get("hound",false) or m.get("illusion",false) or m.k=="shade" or not s.get("voyage",{}).is_empty():return
	if not world.has("migration"):world.migration=[]
	if world.migration.size()>=256:return
	world.migration.append({"kind":m.k,"p":m.home,"after":day()+2+m.id%3})

func restore_habitats():
	if not world.has("migration") or world.migration.is_empty():return
	var copy=world.migration
	world.migration=[]
	var restored=0
	var season_limit=4 if season()==1 else 8
	for record in copy:
		var p=record.p
		var kind=record.kind
		if day()<record.after or restored>=season_limit or p.distance_squared_to(s.pos)<196:
			world.migration.append(record)
			continue
		var air=kind in Almanac.FLY or kind=="duck"
		var at=p if air else nearest_free(p,.32)
		if at.distance_to(p)>4.5 or at.distance_to(s.pos)<12 or (book.mobs[kind].aggro>0 and not closest_kind(["fire","hearth","barn","homehut","tent","inn"],at,8.).is_empty()):
			world.migration.append(record)
			continue
		spawn_mob(kind,at)
		restored+=1
