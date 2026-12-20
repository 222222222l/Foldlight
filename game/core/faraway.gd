extends "res://core/mariner.gd"
## Each letter stores an untouched valley inside a self-contained trip.
## Departures are one level deep. Every borrowed stack stays in its own world.
const LETTERS=[
	["雾林三盏火","巡林员的来信","雾吞掉了林中的岔路，最后一队送信人还没有到家。请把三处路炉点亮，让他们认得回去的路。","每处路炉需要木材 ×2、干草 ×1。沿路采集，点击路炉就能添柴。地图上有三处位置。","远处亮起三颗橙色的星。马蹄声沿着林间小路，一声声近了。","sites1",0,5,300,{"goldaxe":1,"sap":4},Vector2(-34,12)],
	["雪线上的铃声","牧羊人的来信","昨夜篱门松了，三只小羊顺着风走丢了。铃声断断续续，似乎还在雪岭上。","找到三只小羊，左键靠近让它跟随。可一次领回多只。沿自己的脚印走回铺着干草的小屋，靠近小屋等它们入栏。","屋后传来三声铃响。炉上的羊乳温了，脚印也渐渐盖上新雪。","animals0",1,2,330,{"coat":1,"wool":8},Vector2(3,-48)],
	["春雨家宴","炊事员的来信","春雨冲断了商路，孩子们还在等今天的晚饭。炖锅、菜地和一筐食材都留在小院里。","播种玉米与南瓜，浇水催熟。点炖锅自由烹饪，再把三样菜送到餐摊。每道菜都需要四份食材。","长桌上的碗慢慢见底。有人把最后一勺果酱涂在面包上，留给了你。","larder8",2,1,360,{"pie":2,"milk":3,"seed":6},Vector2(26,22)],
	["最后一更","守夜人的来信","今晚我得去接迷路的船。请替我守住这盏灯，在天亮前，别让兽群把它撞倒。","守住塔灯，击退四波来袭。靠近敌人可引走它们。点击塔灯可以用两根木材修理。留意预警方向和塔灯耐久。","最后一只船靠了岸。晨雾还没有散，码头上已经有人向你挥手。","village3",1,0,147,{"mail":1,"shard":4,"amulet":1},Vector2(-12,23)],
	["潮汐邮路","守灯人的来信","群岛上的三位朋友很久没寄信了。你能驾驶一艘折纸帆船，去看看他们，再把回信带到灯塔吗？","西边落帆坞交 4 木材和 1 草绳，北边白贝渔舍交 2 鲜鱼，东边珊瑚湾击退墨潮王。各取一封回信，回到出发的灯塔交信。","守灯人把三封回信仔细晾在窗台上。循着折痕，明天会有人记得这条航线。","tide4",2,0,480,{"goldpick":1,"gear":3,"soup":2},HARBOR]
]
const SOUP_MENU=["chowder","bisque","jam"]
const WAVE_TIMES=[8,37,70,103]
const WAVE_TYPES=[["wolf","wolf"],["spider","bat","spider","wolf"],["boar","wolf","boar"],["golem","wolf","wolf"]]
const WIND_NAMES=["东北","西","南","西北"]
const WIND_ANGLES=[-.7854,3.14159,1.571,-2.356]
const EWE_NAMES=["白糖","松糕","糯米"]
const BRAZIERS=["西林路炉","北坡路炉","杉湾路炉"]

func traveling()->bool:return not s.get("voyage",{}).is_empty()
func at_lighthouse()->bool:
	return not traveling() and not s.level and not closest_kind(["tower"],s.pos,4.8,false).is_empty()
func remaining_time()->float:
	if not traveling():return 0.
	return maxf(0.,s.voyage.due-s.time)
func provide(key:String):
	if equip_id(book.items[key].slot)==key:return
	if not has(key):give(key)
	equip(find_item(key),true)
func prepare_place(key:String,p:Vector2,attrs:Dictionary={})->Dictionary:
	for o in around(p,1.68):
		if not o.has("mission"):erase_fixed(o)
	var data={"mission":true,"hp":100,"turn":0,"finish":0.0,"work":"","uses":12,"burn":0.0}
	data.merge(attrs,true)
	return add_fixed(key,p,data)

func depart(chapter:int)->bool:
	if chapter<0 or chapter>=LETTERS.size() or not at_lighthouse() or s.hp<=0 or s.ended:return false
	var previous=s
	var page=LETTERS[chapter]
	previous.rng=rng.state
	var base=page[10]
	var number=posmod(previous.seed*7+chapter*103939+4516,999999999)+1
	popups=false
	init_world(previous.hero,number,previous.mode,2,2,page[6],2,false)
	s.autoequip=previous.autoequip
	s.journeys=previous.journeys.duplicate(true)
	s.time=day_len*(.632 if chapter==3 else .08)
	s.weather=page[7]
	s.weather_until=day_len*2
	s.angle=0
	s.pos=base
	s.home=base
	s.levels[1]={"objects":{},"mobs":{},"seen":{},"landmarks":[],"managed":{},"roads":[],"fog":{},"bridges":[]}
	# Keep resources and wilderness topology but remove the normal campaign.
	for o in world.objects.values():
		if book.places.has(o.k) and o.k!="fishspot" or (o.p.distance_to(base)<(17.5 if chapter==3 else 5.4)):erase_fixed(o)
	for m in world.mobs.values():
		if m.k in ["folk","sheep"] or chapter==3 or m.p.distance_to(base)<10. or (chapter==1 and dangerous(m) and m.p.distance_to(base)<36.):world.mobs.erase(m.id)
	s.voyage={"chapter":chapter,"valley":previous,"start":s.time,"due":s.time+float(page[8]),"base":base,"targets":[],"delivered":{},"outcome":0,"msg":"","siren":-1,"wave":0,"tower":0,"last_minute":false}
	give_set({"bread":2,"salve":3,"sap":2},NO_POINT,true)
	provide("lantern")
	s.light=chapter==3
	match chapter:
		0:make_woodland(base)
		1:make_glacier(base)
		2:make_supper(base)
		3:make_watch(base)
		4:make_islands()
	world.seen.clear()
	s.regions.clear()
	s.journal.clear()
	journal(page[0]+"  ·  "+page[1])
	s.pos=nearest_free(base+Vector2.DOWN*1.75)
	explore()
	pick_voyage_pin()
	s.rng=rng.state
	popups=true
	changed_world.emit()
	panel.emit("",0)
	sound.emit("page")
	say(page[0]+"  ·  "+time_text(remaining_time()),"region",true)
	save_point.emit("depart")
	return true

func make_woodland(base:Vector2):
	give("grass",1)
	if tool_id("axe")=="":give("axe")
	var i=0
	for at in [Vector2(-53,15),Vector2(-34,-16),Vector2(-19,23)]:
		var fire=prepare_place("hearth",at,{"beacon":i,"nickname":BRAZIERS[i],"fuel":0.0})
		s.voyage.targets.append(fire.id)
		i+=1
	prepare_place("fir",base+Vector2(-3.5,-.2))
	prepare_place("grass",base+Vector2(3.1,1.7))
	prepare_place("grass",base+Vector2(-2.7,3.4))
	prepare_place("tree",base+Vector2(3.6,-2.8))
	prepare_place("sign",base,{"nickname":"巡林告示牌","board":true})

func make_glacier(base:Vector2):
	provide("coat")
	give_set({"stew":2,"log":4,"grass":6})
	var pen=prepare_place("homehut",base,{"nickname":"风雪羊舍","board":true})
	s.voyage.tower=pen.id
	for x in [-4.0,4.0]:
		prepare_place("lamp",base+Vector2(x,1.3))
		for j in 4:add_fixed("wall",base+Vector2(x,-2.5+.98*j),{"hp":100,"mission":true})
	var i=0
	for pos in [Vector2(-17,-42),Vector2(7,-63),Vector2(26,-46)]:
		var p=nearest_free(pos)
		for o in around(p,1.72):erase_fixed(o)
		var sheep=spawn_mob("sheep",p,{"lost":i,"joined":false,"safe":false,"trail":[],"nickname":EWE_NAMES[i],"h":1.21})
		s.voyage.targets.append(sheep.id)
		i+=1

func make_supper(base:Vector2):
	provide("raincoat")
	give_set({"seed":4,"water":4,"milk":2,"honey":1,"berry":2,"herb":6,"apple":1,"rot":2})
	var stall=prepare_place("stall",base,{"nickname":"春雨餐摊","table":true})
	s.voyage.tower=stall.id
	s.voyage.targets.append(stall.id)
	var pot=prepare_place("pot",base+Vector2(-2.65,1.37))
	s.voyage.targets.append(pot.id)
	for pos in [Vector2(2.52,.35),Vector2(4.72,.35),Vector2(3.6,2.86)]:
		var garden=prepare_place("farm",base+pos,{"built":true,"quick":true,"nickname":"春雨菜地"})
		s.voyage.targets.append(garden.id)
	prepare_place("barrel",base+Vector2(1.54,-2.66),{"built":true,"stored":4.})
	prepare_place("apiary",base+Vector2(-2.91,-2.35),{"work":"honey","finish":s.time+22.})
	prepare_place("berry",base+Vector2(-4.68,-.39))
	prepare_place("grass",base+Vector2(-3.14,3.7))
	spawn_mob("cow",base+Vector2(-4.2,2.55))
	prepare_place("fire",base+Vector2(.12,3.85),{"fuel":295.0,"built":true})

func make_watch(base:Vector2):
	provide("sword")
	provide("armor")
	s.glow=155
	give_set({"log":10,"flint":8,"twig":8,"grass":5,"salve":2,"stew":2})
	var core=prepare_place("tower",base,{"nickname":"渡口塔灯","watch":true,"hp":260})
	s.voyage.tower=core.id
	s.voyage.targets.append(core.id)
	prepare_place("hearth",base+Vector2(-3.51,.17),{"fuel":325.0})
	prepare_place("bench",base+Vector2(3.52,.17))

func guide_targets()->Array:
	if not traveling():return []
	var info=s.voyage
	var targets=[]
	for id in info.targets:
		var o=obj(id)
		if o.is_empty():continue
		var name=display_name(o)
		if info.delivered.has(id):name+=" · 完成"
		elif o.get("joined",false):name+=" · 跟随"
		targets.append([name,o.p,appearance(o)])
	if info.chapter==1:targets.push_front(["风雪羊舍",info.base,"works13"])
	if info.chapter==4:
		targets.append(["回潮灯塔",HARBOR,"tide0"])
		if not info.defeated:targets.append(["墨潮王",BAY,"tide14"])
		targets.append(["近海鱼群",TIDE_FISH[4],"food4"])
	return targets
func pick_voyage_pin():
	var info=s.voyage
	var p=info.base
	var dist=INF
	if info.chapter<=1 or info.chapter==4:
		for id in info.targets:
			var target=obj(id)
			if target.is_empty() or info.delivered.has(id) or target.get("joined",false):continue
			var d=target.p.distance_squared_to(s.pos)
			if d<dist:
				dist=d
				p=target.p
				if info.chapter==4:break
	elif info.chapter==3:
		for m in world.mobs.values():
			if not m.has("siege"):continue
			var d=m.p.distance_squared_to(info.base)
			if d<dist:
				dist=d
				p=m.p
	s.pins[0]=p

func next_goal()->Array:
	if not traveling():return super.next_goal()
	var trip=s.voyage
	var page=LETTERS[trip.chapter]
	var remaining=time_text(remaining_time())
	var header=page[0]+"   "+remaining
	var text=""
	match trip.chapter:
		0:text="点亮 %d / 3   ·   每处 2 木材 1 干草"%trip.delivered.size()
		1:text="归栏 %d / 3   ·   跟随中 %d 只"%[trip.delivered.size(),following()]
		2:text="已上菜 %d / 3   ·   点此查看菜单"%trip.delivered.size()
		3:text="第 %d / 4 波   ·   塔灯 %d"%[trip.wave,obj(trip.tower).hp]
		4:text="回信 %d / 3    ·    %s"%[trip.delivered.size(),"回到回潮灯塔" if trip.delivered.size()==3 else "点此查看委托"]
	return [header,text,page[5],"far"]

func site_status(o:Dictionary)->String:
	if traveling():
		if at_sea() and o.k in HARBORS:
			if o.k=="beaconhouse":return "带回了 %d / 3 封信"%s.voyage.delivered.size()
			if s.voyage.delivered.has(o.id):return "回信已在行囊里。"
			return book.places[o.k].note
		if o.has("beacon"):return "路灯已亮，信使就知道往哪走了。" if o.fuel>0 else "天色将暗，请添一把柴。"
		if o.has("board"):return LETTERS[s.voyage.chapter][0]
		if o.has("watch"):return "塔灯耐久   %d / 260"%o.hp
		if o.has("table"):return "家宴上菜   %d / 3"%s.voyage.delivered.size()
	return super.site_status(o)
func site_options(o:Dictionary)->Array:
	var a=[]
	if not traveling():
		a=super.site_options(o)
		if o.k=="tower":a.append(["far","远山来信","五次独立远行   ·   已完成 %d / %d"%[s.journeys.size(),LETTERS.size()]])
		return a
	if at_sea() and o.k in HARBORS:return ocean_options(o)
	if o.has("beacon"):
		if o.fuel<=0:a.append(["kindle","点燃路炉","木材 ×2，干草 ×1"])
	elif o.has("watch"):a.append(["reinforce","修复塔灯","木材 ×2   ·   耐久 +65"])
	elif o.has("table"):
		for k in SOUP_MENU:
			if not s.voyage.delivered.has(k):a.append(["serve_"+k,"端上"+book.title(k),"行囊里有 %d 份"%count(k)])
	elif not o.has("board"):
		a=super.site_options(o)
		a=a.filter(func(row):return row[0] not in ["job","mail","sleep","home","dragon","market"] and not (o.has("mission") and row[0]=="remove"))
		return a
	a.append(["far","查看来信","任务、路标与返回山谷"])
	return a

func manage(id:int,key:String)->bool:
	var o=world.objects.get(id,{})
	if o.is_empty() or s.pos.distance_to(o.p)>4.8:return false
	if key=="far" and site_options(o).any(func(row):return row[0]=="far"):
		panel.emit("far",id)
		return true
	if not traveling():return super.manage(id,key)
	if not site_options(o).any(func(row):return row[0]==key):return false
	var info=s.voyage
	if at_sea() and o.k in HARBORS:
		if not sea_action(o,key):return false
		panel.emit("",0)
		world_rev+=1
		if info.get("landed",false):verdict(1,"")
		else:
			pick_voyage_pin()
			save_point.emit("objective")
		return true
	if key=="kindle":
		if not spend({"log":2,"grass":1}):return refuse("还需要木材 ×2、干草 ×1。")
		o.fuel=fire_max("hearth")
		info.delivered[id]=true
		o.rev+=1
		flash.emit("build",o.p,"")
		sound.emit("ignite")
		say(o.nickname+"亮了。","loot")
		pick_voyage_pin()
	elif key=="reinforce":
		if o.hp>=260:return refuse("塔灯完好无损。")
		if not spend({"log":2}):return refuse("需要两份木材。")
		o.hp=mini(260,o.hp+65)
		flash.emit("build",o.p,"")
		sound.emit("build")
	elif key.begins_with("serve_"):
		var dish=key.trim_prefix("serve_")
		if not spend({dish:1}):return refuse("带一份"+book.title(dish)+"来。")
		info.delivered[dish]=true
		sound.emit("cook")
		say(book.title(dish)+"已经上桌。","loot")
	else:
		if not super.manage(id,key):return false
		if o.has("quick") and key in ["seed","plantcorn","plantpumpkin"]:
			o.finish=s.time+maxf(15.,(o.finish-s.time)*.24)
		return true
	panel.emit("",0)
	world_rev+=1
	if info.delivered.size()==3:verdict(1,"")
	else:save_point.emit("objective")
	return true

func following()->int:
	var total=0
	for id in s.voyage.targets:
		var sheep=obj(id)
		if sheep.get("joined",false) and not sheep.safe:total+=1
	return total
func friendly_word(o:Dictionary)->String:
	if o.has("lost"):
		if o.safe:return "已归栏"
		return "跟随中" if o.joined else "唤它同行"
	return super.friendly_word(o)
func tend(m:Dictionary):
	if m.k in ["gull","seal"]:
		if m.ready>s.time:return
		m.ready=s.time+day_len*.25
		s.mind=minf(hero[4],s.mind+5)
		flash.emit("heal",m.p,"")
		say("看着"+book.title(m.k)+"，静静听海。心神 +5","loot")
		return
	if not m.has("lost"):return super.tend(m)
	if m.safe or m.joined:
		say(m.nickname+("在暖和的羊舍里休息。" if m.safe else "正沿着你的脚印走。"))
		return
	m.joined=true
	m.trail=[s.pos]
	sound.emit("sheep")
	flash.emit("heal",m.p,"")
	say(m.nickname+"跟上来了。","loot")
	pick_voyage_pin()
	save_point.emit("rescue")
func hit_mob(m:Dictionary,n:float,src:Vector2):
	if m.has("lost"):
		if not m.joined:tend(m)
		return
	super.hit_mob(m,n,src)
	if m.k=="kraken" and at_sea() and not world.mobs.has(m.id) and not s.voyage.defeated:
		s.voyage.defeated=true
		boss_close=0
		s.pins[0]=PASSAGES[2][2]
		sound.emit("achieve")
		say("墨潮退去  ·  去珊瑚湾取信","region",true)
		save_point.emit("tide_guard")

func animal_step(m:Dictionary,dt:float):
	if m.k=="kraken" and at_sea():
		ocean_boss(m,dt)
		return
	if m.has("lost") and traveling():
		flock_step(m,dt)
		return
	if m.has("siege") and traveling():
		assail(m,dt)
		return
	super.animal_step(m,dt)

func flock_step(m:Dictionary,dt:float):
	m.move=Vector2.ZERO
	if m.safe:return
	if not m.joined:
		if m.p.distance_squared_to(s.pos)<64:m.face=m.p.direction_to(s.pos)
		return
	var info=s.voyage
	if m.p.distance_to(info.base)<3.92 and s.pos.distance_to(info.base)<4.6:
		m.safe=true
		m.trail.clear()
		info.delivered[m.id]=true
		flash.emit("heal",m.p,"")
		say(m.nickname+"回到羊舍了。","loot",true)
		sound.emit("sheep")
		pick_voyage_pin()
		return
	if m.trail.is_empty() or m.trail[-1].distance_to(s.pos)>.315:m.trail.append(s.pos)
	var n=4+2*m.lost
	if s.pos.distance_to(info.base)>4.6 and m.trail.size()<=n and m.p.distance_to(s.pos)<1.35+.72*m.lost:return
	var p=m.p
	var left=dt*(4.1+minf(m.trail.size()*.17,4.3))
	while left>0 and not m.trail.is_empty():
		var q=m.trail[0]
		var dist=p.distance_to(q)
		p=p.move_toward(q,left)
		left-=dist
		if dist<.001 or p.distance_to(q)<.001:m.trail.pop_front()
		else:break
	m.move=(p-m.p)/dt
	if m.move.length_squared()>.01:m.face=m.move.normalized()
	m.p=p

func summon_wave(i:int):
	var origin=s.voyage.base
	var wave=WAVE_TYPES[i]
	for j in wave.size():
		var a=WIND_ANGLES[i]+.30*(j-(wave.size()-1)*.5)
		var p=nearest_free(origin+Vector2.from_angle(a)*(12.+.5*j),.35)
		spawn_mob(wave[j],p,{"siege":true,"cd":0.0,"rage":0.0,"assault":false})
	s.voyage.wave=i+1
	sound.emit("howl")
	say("第 %d 波来袭  ·  %s方"%[i+1,WIND_NAMES[i]],"region",true)
	pick_voyage_pin()
	save_point.emit("wave")

func assail(m:Dictionary,dt:float):
	var info=s.voyage
	var tower=obj(info.tower)
	if tower.is_empty():return
	if m.assault:
		m.timer-=dt
		m.hit=maxf(0,m.hit-dt)
		if m.timer<=0:
			m.assault=false
			m.mode="chase"
			m.cd=1.65
			tower.hp=maxi(0,tower.hp-book.mobs[m.k].dmg)
			sound.emit("impact")
			flash.emit("chop",tower.p,"")
		return
	if m.p.distance_to(s.pos)<3.5 or (m.rage>0 and m.p.distance_to(s.pos)<6.1) or m.mode=="wind":
		super.animal_step(m,dt)
		return
	var spec=book.mobs[m.k]
	m.slow=maxf(0,m.slow-dt)
	m.hit=maxf(0,m.hit-dt)
	m.rage=maxf(0,m.rage-dt)
	m.cd-=dt
	m.move=Vector2.ZERO
	m.face=m.p.direction_to(tower.p)
	m.mode="chase"
	if m.p.distance_to(tower.p)<2.58:
		if m.cd<=0:
			m.mode="wind"
			m.lock=tower.p
			m.assault=true
			m.timer=.76
		return
	var speed=spec.speed*(.38 if m.slow>0 else 1.)
	var fly=m.k in Almanac.FLY
	var before=m.p
	m.p=slide(m.p,m.face*dt*speed,.23,fly,true)
	m.move=(m.p-before)/dt
	if fly:return
	var wall=closest_kind(Almanac.WALLS,m.p,1.12)
	if not wall.is_empty() and wall.built and not wall.get("open",false) and m.cd<=0:
		wall.hp-=spec.dmg
		m.cd=1.25
		flash.emit("chop",wall.p,"")
		if wall.hp<=0:erase_fixed(wall)
	if m.cool<=s.time:
		var spike=closest_kind(["spike"],m.p,.96)
		if not spike.is_empty():
			m.cool=s.time+1.1
			spike.uses-=1
			hit_mob(m,25,spike.p)
			if spike.uses<=0:erase_fixed(spike)

func voyage_clock():
	var trip=s.voyage
	if trip.outcome!=0:return
	var elapsed=s.time-trip.start
	if trip.chapter==3:
		if obj(trip.tower).hp<=0:
			verdict(-1,"兽群撞倒了塔灯。下次可以提前用木材修补。")
			return
		if trip.wave<WAVE_TYPES.size():
			var i=trip.wave
			if elapsed>=WAVE_TIMES[i]-6 and trip.siren<i:
				trip.siren=i
				sound.emit("howl")
				say("留意"+WIND_NAMES[i]+"方，兽群正在靠近。","warn",true)
			if elapsed>=WAVE_TIMES[i]:summon_wave(i)
		else:
			var clear=true
			for m in world.mobs.values():
				if m.has("siege"):
					clear=false
					break
			if clear:
				verdict(1,"")
				return
		if tick_counter%30==0:pick_voyage_pin()
	elif trip.chapter==4:
		tide_step()
	elif trip.delivered.size()>=3:
		verdict(1,"")
		return
	if remaining_time()<30. and not trip.last_minute:
		trip.last_minute=true
		say("远行还剩半分钟！","warn",true)
		sound.emit("dusk")
	if remaining_time()<=0:verdict(-1,"约好的时间到了。你可以回到长灯塔，再读一次来信。")

func verdict(result:int,reason:String):
	if not traveling() or s.voyage.outcome!=0:return
	var trip=s.voyage
	trip.outcome=result
	trip.msg=reason if result<0 else LETTERS[trip.chapter][4]
	trip.spent=maxf(0.,s.time-trip.start)
	cancel_travel()
	cancel_place()
	sound.emit("ending" if result>0 else "death")
	panel.emit("report",trip.chapter)
	save_point.emit("report")
func return_valley()->bool:
	if not traveling():return false
	var trip=s.voyage
	var i=trip.chapter
	var success=trip.outcome==1
	var page=LETTERS[i]
	var old=trip.valley
	var first=not old.journeys.has(i)
	restore(old)
	changed_world.emit()
	panel.emit("",0)
	if success:
		var best=s.journeys.get(i,{"time":INF,"wins":0})
		best.wins+=1
		best.time=minf(best.time,trip.spent)
		s.journeys[i]=best
		journal("完成远山来信「"+page[0]+"」，用时 "+time_text(trip.spent)+"。")
		if first:give_set(page[9],s.pos)
		say("平安归来  ·  "+page[0],"region",true)
		sound.emit("achieve")
	else:
		say("回到蜜枫河谷。原来的物资都在。","info",true)
		sound.emit("page")
	save_point.emit("homecoming")
	return true
