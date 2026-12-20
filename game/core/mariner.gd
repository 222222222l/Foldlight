extends "res://core/wildlife.gd"
## The same foot and marker controller works on shore and at sea. Only the
## player has a folding boat. Terrestrial animals still honor the coastline.
const TIDE_CHAPTER=4
const HARBOR=Vector2(0,20)
const BAY=Vector2(29.4,12.7)
const HARBORS=["shipbell","boathouse","lifering","beaconhouse","buoy","reef"]
const PASSAGES=[
	["落帆坞","shipbell",Vector2(-31,6),"修好船坞","木材 ×4、草绳 ×1",{"log":4,"rope":1}],
	["白贝渔舍","boathouse",Vector2(17,-25),"交给渔民","鲜鱼 ×2",{"fish":2}],
	["珊瑚湾","lifering",Vector2(34,17),"取回信件","击退西北方海面上的墨潮王",{}]
]
const TIDE_FISH=[Vector2(6,9),Vector2(-16,10),Vector2(-24,-3),Vector2(-29,-8),Vector2(9,-15),Vector2(19,-13),Vector2(24,-16),Vector2(5,-24),Vector2(25,20),Vector2(45,11),Vector2(-3,33)]
const SEA_CARGO=[Vector2(-12,15),Vector2(-18,10),Vector2(-21,-10),Vector2(2,-14),Vector2(30,4),Vector2(24,20),Vector2(8,30)]
const SEA_MARKS=[Vector2(-13,11),Vector2(-28,-5),Vector2(15,-12),Vector2(31,7),Vector2(26,24),Vector2(4,33)]
func make_islands():
	world={"at_sea":true,"fringe_checked":true,"objects":{},"mobs":{},"seen":{},"landmarks":[],"managed":{},"roads":[],"fog":{},"bridges":[]}
	s.levels[0]=world
	index.clear()
	var trip=s.voyage
	trip.merge({"hull":100.,"sailing":false,"next_wave":s.time+22.,"defeated":false,"worn":false,"sailed":0.,"last_reef":0.})
	s.time=trip.start
	s.weather=0
	s.weather_until=s.time+108
	s.raid_at=1.e10
	provide_tide_gear()
	var lamp=add_fixed("beaconhouse",HARBOR,{"mission":true})
	trip.tower=lamp.id
	for i in PASSAGES.size():
		var route=PASSAGES[i]
		var house=add_fixed(route[1],route[2],{"mission":true,"route":i,"nickname":route[0]})
		trip.targets.append(house.id)
	var boss=spawn_mob("kraken",BAY,{"delay":1.9,"tide_guard":true,"mode":"idle"})
	trip.guard=boss.id
	for p in [HARBOR+Vector2(-3.6,-1.2),Vector2(-33,4),Vector2(20,-25),Vector2(-23,-33)]:
		add_fixed("hut",p,{"nickname":"晒网小屋","print_icon":"tide1"})
	for a in [HARBOR,Vector2(-31,6),Vector2(17,-25),Vector2(34,17)]:
		add_fixed("lamp",a+Vector2(-1.9,1.67),{"mission":true})
		add_fixed("barrel",a+Vector2(2.7,.5),{"built":true,"mission":true,"hp":100,"work":"","finish":0.,"turn":0,"stored":3.,"burn":0.})
	for p in TIDE_FISH:add_fixed("fishspot",p)
	for p in SEA_CARGO:add_fixed("flotsam",p)
	for p in SEA_MARKS:add_fixed("buoy",p,{"mission":true})
	for p in [Vector2(-27,7.7),Vector2(-34,9.2),Vector2(5.1,17.6),Vector2(-6.,19.),Vector2(-3.1,14.2),Vector2(12.1,-22.)]:
		add_fixed("palm",p,{"print_icon":"tide8"})
	for p in [Vector2(-2.4,23),Vector2(-4.3,22.1),Vector2(3.5,21.3),Vector2(-32.1,8.5),Vector2(-29.,8.),Vector2(13.5,-24.)]:
		add_fixed("grass",p,{"print_icon":"tide9"})
	for p in [Vector2(-8,12),Vector2(10,14),Vector2(-27,-6.1),Vector2(12,-11),Vector2(15,-10),Vector2(27,9),Vector2(28,15.4),Vector2(23,18),Vector2(22,22)]:
		add_fixed("reef",p)
	for isle in ISLANDS:
		var center=Vector2(isle.x,isle.y)
		for i in 72:
			var at=center+_random_point(isle.z+1.6)
			if occupied(at,.83) or tide_shore(at)<.64 or at.distance_to(center)<2.27:continue
			if at.distance_to(BAY)<6.2 or at.distance_to(HARBOR+Vector2.DOWN*1.75)<3.3:continue
			var k=choose(["grass","berry","sticks","sapling","palm","palm","palm","hive","seashell","rock","flower","flint","grass"])
			var o=add_fixed(k,at)
			if k=="palm":o.print_icon="tide8"
			if k=="grass":o.print_icon="tide9"
		for i in 4:
			var at=center+Vector2.from_angle(rng.randf()*TAU)*(isle.z+1.56)
			if at.distance_to(BAY)<6. or occupied(at,1.4):continue
			if i%2==0:
				spawn_mob("seal",at)
			else:spawn_mob("gull",at)
		if center!=HARBOR:
			var p=nearest_free(center+Vector2(2.,-2.8))
			if tide_shore(p)>.4:spawn_mob("crab",p)
	for i in 115:
		var p=_random_point(62.)
		if tide_shore(p)>-1.5 or occupied(p,2.6) or p.distance_to(BAY)<8.:continue
		add_fixed("reef",p)
	s.pos=HARBOR+Vector2.DOWN*1.75
	s.face=Vector2.UP
	s.zoom=1.07

func provide_tide_gear():
	for k in ["rod","axe"]:
		if tool_id(k)=="":give(k)
	if equip_id("hand") not in ["sword","bow","staff","spear"]:
		give("spear")
		equip(find_item("spear"),true)
	give_set({"log":2,"salve":2,"berry":4,"bread":1},NO_POINT,true)
	if s.hero==5:give("arrow",16)

func repair_vessel()->bool:
	if not at_sea() or s.voyage.outcome!=0:return false
	if s.voyage.hull>=99.99:return refuse("纸船完好，暂时不用修理。")
	if not spend({"log":1}):return refuse("需要一份木材。试着打捞漂流箱。")
	s.voyage.hull=minf(100.,s.voyage.hull+42.)
	s.voyage.worn=false
	flash.emit("build",s.pos,"")
	sound.emit("build")
	say("补好了船身，耐久 %d%%。"%ceili(s.voyage.hull),"loot",true)
	return true

func wear_hull(wear:float):
	if not afloat():return
	var trip=s.voyage
	trip.hull=maxf(0.,trip.hull-wear)
	if trip.hull<25. and not trip.worn:
		trip.worn=true
		say("纸船漏水了！用一份木材修理。","warn",true)
		sound.emit("break")

func tide_step():
	var trip=s.voyage
	var sailing=afloat()
	var dt=clampf(s.time-trip.get("sample_time",s.time),0.,.08)
	trip.sample_time=s.time
	if trip.sailing!=sailing:
		trip.sailing=sailing
		sound.emit("splash")
		flash.emit("splash",s.pos,"")
		if not sailing:say("抵达海岸  ·  纸船已收起","loot")
		elif trip.sailed<.2:say("顺风航行更快。收集漂流箱，留些木材修船。","loot",true)
	var distance=s.stats.distance-trip.get("odom",0.)
	trip.odom=s.stats.distance
	if not sailing:return
	if distance>0.:
		trip.sailed+=distance
		wear_hull(distance*(.12 if s.weather in [1,3] else .079))
		if s.time>=trip.last_reef:
			var reef=closest_kind(["reef"],s.pos,1.18)
			if not reef.is_empty():
				trip.last_reef=s.time+3.6
				wear_hull(6.)
				sound.emit("impact")
				flash.emit("splash",reef.p,"")
				say("擦到暗礁，船身受损。","warn")
	if s.time>=trip.next_wave:
		trip.next_wave=s.time+(7.5 if s.weather in [1,3] else 15.)+rng.randf_range(.0,4.)
		var p=s.pos+motion.limit_length(2.)*.64
		if tide_shore(p)<-.45:
			threat(p,2.35,1.77,10.,"涌浪","wave")
			sound.emit("splash")
			say("涌浪  ·  驶出水圈","warn",true)
	if trip.hull<=0.:
		# Drifting is slow but never a movement lock. A pilot can still
		# reach a salvage crate and repair the hull after a wreck.
		s.wet=minf(s.wet+dt*8.,100.)

func sea_action(o:Dictionary,key:String)->bool:
	if key=="fix_sail":return repair_vessel()
	var info=s.voyage
	if key=="landfall":
		if info.delivered.size()!=3:return refuse("还有回信留在岛上。")
		info.landed=true
		return true
	if key!="post_sea" or not o.has("route") or info.delivered.has(o.id):return false
	var entry=PASSAGES[o.route]
	if o.route==2 and not info.defeated:return refuse("墨潮王还在海面上，先击退它。")
	if not entry[5].is_empty() and not spend(entry[5]):return refuse("还需要带来"+entry[4]+"。")
	info.delivered[o.id]=true
	o.rev+=1
	flash.emit("ward",o.p,"")
	sound.emit("page")
	say(entry[0]+"的回信  ·  %d / 3"%info.delivered.size(),"loot",true)
	return true

func ocean_options(o:Dictionary)->Array:
	var extra=[]
	var trip=s.voyage
	if o.k=="beaconhouse":
		extra.append(["landfall","将回信交给守灯人","集齐三封回信后完成远行"])
	if o.has("route") and not trip.delivered.has(o.id):
		var info=PASSAGES[o.route]
		var detail=info[4]
		if o.route==2 and trip.defeated:detail="墨潮王已退，来信就在这里。"
		extra.append(["post_sea",info[3],detail])
	if o.k!="reef" and trip.hull<99.99:extra.append(["fix_sail","修理船身","木材 ×1   ·   耐久 +42"])
	extra.append(["far","查看来信","三处委托、路标与返回山谷"])
	return extra

func ocean_boss(m:Dictionary,dt:float):
	var away=s.pos.distance_to(m.p)
	if away>26.:return
	m.cd=maxf(0.,m.cd-dt)
	m.slow=maxf(0.,m.slow-dt)
	m.hit=maxf(0.,m.hit-dt)
	m.delay-=dt
	m.move=Vector2.ZERO
	if away<14. and s.pos.distance_to(BAY)<19.:
		boss_close=m.id
		m.face=m.p.direction_to(s.pos)
		if m.delay<=0:
			m.step+=1
			m.delay=3.8 if m.hp<165. else 4.8
			var strike=s.pos+motion.limit_length(1.45)*.37
			var tangent=m.face.orthogonal()
			match m.step%3:
				1:
					for i in [-1,0,1]:threat(strike+tangent*2.8*i,1.65,1.75+.16*i,22.,"墨潮拍岸","wave",m.id)
				2:
					for i in 6:
						threat(strike+Vector2.from_angle(i*TAU/6.)*2.96,1.42,1.73,19.,"旋涡","shade",m.id)
					threat(strike,1.8,2.51,22.,"墨潮","wave",m.id)
				0:
					for i in range(1,5):threat(m.p+m.face*float(i)*1.72,1.55,1.06+i*.23,23.,"突浪","wave",m.id)
			sound.emit("growl")
		if m.cd<=0 and away<3.:
			threat(s.pos,1.73,1.17,15.,"卷须","wave",m.id)
			m.cd=2.1
		if away>2.3:m.move=m.face*(2.14 if m.slow<=0 else .72)
	elif m.p.distance_to(BAY)>1.:
		m.move=m.p.direction_to(BAY)*1.66
	if m.move!=Vector2.ZERO:
		var p=m.p+m.move*dt
		if p.distance_to(BAY)<10. and tide_shore(p)<-.06:m.p=p
		else:m.move=Vector2.ZERO

func injure(harm:float,why:String,src:=NO_POINT,physical:=false):
	if physical and afloat() and immune<=0. and s.cooldowns.get("mirage",0.)<=s.time:wear_hull(harm*.57)
	super.injure(harm,why,src,physical)
