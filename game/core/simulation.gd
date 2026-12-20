extends "res://core/talents.gd"
## Public simulation interface. UI and renderers are consumers; the model owns the clock and rewards.
var ambient_clock:=0.0
var decay_clock:=0.0
var autosave_clock:=0.0
var warning_clock:=0.0
var shadow_cd:=0.0
var autosave_enabled:=true
var tick_limit:=false

func setup(person:int,num:int,mode:=1,pace:=1,length:=1,first:=0,rich:=1,raids:=true,seasonal:=true):
	init_world(person,num,mode,pace,length,first,rich,raids)
	s.seasonal=seasonal
	restart_frame()
	inspect_air()

func load_state(model:Dictionary):
	restore(model)
	restart_frame()
	merge_ground()
	inspect_air()

func restart_frame():
	reset_transients()
	dangers=[]
	boss_close=0
	ambient_clock=0
	decay_clock=0
	autosave_clock=0
	warning_clock=0
	shadow_cd=10
	immune=1.5
	seen_c=map_tile(s.pos)
	if not changed_world.is_connected(_on_layer_swap):
		changed_world.connect(_on_layer_swap)

func _on_layer_swap():
	reset_transients()
	dangers.clear()
	boss_close=0
	immune=1.5
	shadow_cd=10
	inspect_air()

func tick(dt:float,axis:=Vector2.ZERO,hold:=false,attack:=false):
	if s.ended or ui_lock:return
	if traveling() and s.voyage.outcome!=0:
		panel.emit("report",0)
		return
	dt=minf(0.08,dt)
	if s.hp<=0:
		fall()
		return
	tick_counter+=1
	player_step(dt,axis,hold,attack)
	if ui_lock:return
	beasts(dt)
	advance(dt)
	if s.hp<=0:fall()
	elif traveling():voyage_clock()

func advance(dt:float):
	var prev=day()
	var before=hour()
	s.time+=dt
	if day()!=prev:on_dawn()
	if before<dusk_at() and hour()>=dusk_at():
		say("黄昏到了，记得备好火种。","region")
		sound.emit("dusk")
	if before<night_at() and night():
		if not s.light and equip_id("light")!="" and s.gear.light.dur>0 and not near_fire and s.autoequip:
			s.light=true
			sound.emit("ignite")
			say("夜色已深，点起了"+book.title(equip_id("light"))+"。","loot")
		sound.emit("night")
	if s.time>=s.weather_until:roll_weather()
	if s.raids and s.level==0 and s.time>=s.raid_at-18:
		if s.raid==0:
			s.raid=1
			say("远处传来狼嚎。狼群将从林子里冲出来！","warn",true)
			sound.emit("howl")
		if s.time>=s.raid_at:call_pack()
	if s.light:damage_gear("light",dt)
	s.chill=maxf(s.chill-dt,0)
	s.warm=maxf(s.warm-dt,0)
	s.glow=maxf(s.glow-dt,0)
	air_elapsed+=dt
	decay_clock+=dt
	ambient_clock+=dt
	warning_clock-=dt
	autosave_clock+=dt
	if air_elapsed>=0.14:
		inspect_air()
		survive(air_elapsed)
		air_elapsed=0
	if decay_clock>=1:
		manage_sites(decay_clock)
		decay_clock=0
	if ambient_clock>=7:
		ambience()
		ambient_clock=0
	if autosave_clock>85 and autosave_enabled and s.hp>0:
		autosave_clock=0
		save_point.emit("interval")

func inspect_air():
	near_fire=false
	s.light=lamp_lit()
	lit=(not s.level and not night()) or s.light or s.glow>0
	shelter=false
	var shaded=false
	for o in around(s.pos,7.8):
		var d=s.pos.distance_to(o.p)
		if o.k in ["inn","hut","tent","stall","shadecloth","homehut"] and d<3.75:shelter=true
		if o.k=="shadecloth" and d<3.75:shaded=true
		if not o.k in LIGHTS or not heat_source(o):continue
		var radius=7.5 if o.k in ["hearth","tower"] else 5.25
		if d<=radius:lit=true
		if d<=3.75 and o.k in ["fire","hearth","inn","hut","homehut"]:near_fire=true
	air_temp=11.0 if s.level else [18.5,-4.0,15.5,36.0][season()]+[0,-2,-15,14,1,-2,0,3][region(s.pos)]
	if not s.level:
		air_temp+=cos((hour()-0.34)*TAU)*5.5
		air_temp+=[0,-3,-4,-5,5,-1][s.weather]
	if near_fire:air_temp=maxf(23.0,air_temp+8)
	if shelter:air_temp=lerpf(air_temp,19,0.42)
	if shaded:air_temp=minf(25,air_temp)

func survive(dt:float):
	var difficulty=[0.63,1.0,1.22][s.mode]
	var rate=65.0*(1.2 if s.hero==1 else 1.0)*difficulty
	if motion.length()>0.2:rate*=1.13
	if s.temp<4 or s.temp>37:rate*=1.25
	s.food=maxf(0.0,s.food-rate*dt/day_len)
	var rain=s.weather in [1,3] and not s.level and not shelter
	if rain:
		s.wet=minf(100.0,s.wet+dt*(0.88 if s.weather==1 else 1.55)*(0.5 if s.hero==7 else 1.0)*(0.06 if equip_id("body")=="raincoat" else 1.0))
	else:s.wet=maxf(0,s.wet-dt*(3.3 if near_fire else (1.1 if air_temp>30 else 0.35)))
	var target=air_temp-s.wet*0.11
	var protection=(18 if s.hero==8 else 0)+(24 if equip_id("body")=="coat" else 0)+(18 if s.warm>0 else 0)
	var cooling=(18 if s.hero==9 else 0)+(19 if equip_id("body")=="hat" else 0)+(22 if s.chill>0 else 0)
	if target<18:target=minf(18,target+protection)
	if target>23:target=maxf(23,target-cooling)
	var speed=1.5 if near_fire and s.temp<15 else 0.64
	if s.hero==8 and target>35:speed*=1.4
	s.temp=move_toward(s.temp,target,dt*speed)
	var mood=0.0
	var unlit=(night() or s.level==1) and not lit
	if s.level:mood-=0.048 if s.hero==3 else 0.096
	if unlit:
		if s.dark==0.0:
			say("黑暗正在靠近，按 R 点灯或回到火光里。","warn",true)
			sound.emit("whisper")
		s.dark+=dt
		mood-=0.9
	else:
		s.dark=0.0
		if near_fire:mood+=0.145
		elif night():mood-=0.065
		elif not s.level and s.weather==0:mood+=0.032
	if s.wet>50:mood-=0.115
	if s.food<=0:mood-=0.16
	if mood<0:mood*=difficulty
	s.mind=clampf(s.mind+mood*dt,0,hero[4])
	feeling=""
	if s.food<=0:
		injure(1.08*dt,"饥饿")
		feeling="饥饿"
	elif s.food>hero[3]*0.75 and lit and s.temp>3 and s.temp<38:s.hp=minf(hero[2],s.hp+0.046*dt)
	if s.temp<0.0 or s.temp>40:
		feeling="严寒" if s.temp<0 else "酷暑"
		injure(dt*(0.72+absf(s.temp-clampf(s.temp,0,40))*0.046),feeling)
	if unlit:
		feeling="黑暗"
		if s.dark>(12.0 if s.hero==11 else 6.0):
			injure(4.5*dt,"无灯的黑夜")
	if s.mind<hero[4]*0.24:
		shadow_cd-=dt
		if shadow_cd<=0:
			if closest_shade()>15:
				spawn_mob("shade",nearest_free(s.pos+Vector2.from_angle(rng.randf()*TAU)*7.8),{"rage":15.0,"illusion":true})
				say("心神太低，墨影从纸背钻了出来。","warn")
				sound.emit("whisper")
			shadow_cd=27.0
	else:shadow_cd=9
	if warning_clock<=0:
		if s.temp<3:say("太冷了，去火边烤一会儿，或穿上羊绒大衣。","warn")
		elif s.temp>38:say("小心中暑，用冰块和仙果降温。","warn")
		elif s.food<20:say("饥肠辘辘，按 B 找点吃的。","warn")
		elif lamp_lit() and s.gear.light.dur<16:say("灯火将熄，准备新的光源。","warn")
		warning_clock=13.0

func closest_shade()->float:
	var nearest=100.0
	for m in world.mobs.values():
		if m.k=="shade":nearest=minf(nearest,m.p.distance_to(s.pos))
	return nearest

func roll_weather():
	if s.weather!=0 and rng.randf()<0.65:s.weather=0
	else:
		s.weather=choose([[0,0,1,1,5,3],[0,2,2,2,5],[1,1,0,3,1,5],[0,0,4,4,3]][season()])
	s.weather_until=s.time+day_len*rng.randf_range(0.23,0.58)
	s.storm=s.time+rng.randf_range(12,24)
	if not s.level:say(Book.WEATHER[s.weather]+"  ·  "+Book.SEASONS[season()],"weather")

func call_pack():
	var n=mini(6,1+int(day()/4.0)+s.mode)
	var origin=Vector2.from_angle(rng.randf_range(-PI,PI))
	for i in n:
		var p=nearest_free(s.pos+origin.rotated(0.38*(i-n*0.5))*rng.randf_range(10,14))
		spawn_mob("wolf",p,{"hound":true,"rage":20.0})
	s.raid_at=s.time+day_len*rng.randf_range(2.3,3.6)
	s.raid=0
	sound.emit("howl")
	say("林狼来袭  ·  %d 只"%n,"warn",true)
	journal("狼群追到了营地。")

func manage_sites(dt:float):
	if age_bin(s.bag,dt*(0.6 if s.hero==4 else 1.0)*(1.23 if season()==3 else 1.0))>0:
		say("背包里的食材变质或冰块融化了。","warn")
	for level_id in 2:
		var area=s.levels[level_id]
		var rain=(s.weather in [1,3]) and level_id==0
		for id in area.managed.keys():
			var o=area.objects.get(id,{})
			if o.is_empty():continue
			if o.k in FIRES and o.fuel>0:
				o.fuel=maxf(0,o.fuel-dt*(1.6 if rain and o.k=="fire" else 1.0))
				if o.fuel<=0:
					o.rev+=1
					if s.level==level_id and o.p.distance_to(s.pos)<9:say("火堆熄灭了。","warn")
			if o.has("bin"):age_bin(o.bin,dt*(0.25 if o.k=="fridge" else 1.0))
			if o.k=="drop":
				var it=o.item
				if book.items[it.id].life>0:
					it.fresh-=dt
					if it.fresh<=0:
						o.item=new_item("rot",it.n)
						o.rev+=1
			if o.k=="farm" and o.finish>s.time and rain:o.finish=maxf(s.time,o.finish-dt*0.5)
			if o.k=="barrel" and rain:o.stored=minf(6.0,o.stored+dt/(11.0 if s.weather==3 else 18.0))
			if o.k=="sprout" and o.finish<=s.time:
				o.k="fir" if region(o.p) in [1,2] else "tree"
				o.r=0.35
				o.h=3.6
				o.built=false
				o.rev+=1
				area.managed.erase(id)
			if o.k in ["web","nest"] and s.level==level_id and o.get("next",0)>0 and o.next<=s.time:
				var exists=false
				for m in area.mobs.values():
					if m.get("den",-1)==o.id:
						exists=true
						break
				if not exists and o.p.distance_to(s.pos)>5:spawn_mob("wolf" if o.k=="nest" else "spider",nearest_free(o.p+Vector2.RIGHT),{"den":id})
				o.next=s.time+day_len*1.6
			if o.get("burn",0)>0:
				o.burn=maxf(0.0,o.burn-dt)
				if o.burn<=0:
					o.hp=maxi(1,o.hp-45)
					o.rev+=1
					if o.hp<=1 and not o.has("bin") and s.level==level_id:
						erase_fixed(o)
						drop_loot(new_item("coal",2),o.p)
				elif s.level==level_id:
					if o.p.distance_to(s.pos)<1.6:injure(dt*4,"营地失火")
					if rng.randf()<0.052 and o.burn<8:
						for a in around(o.p,2.2):
							if a.built and a.k in ["wall","farm","tent","bench"] and a.burn<=0:
								a.burn=11
								a.rev+=1
								break
	if s.level==0 and s.weather==3 and s.time>s.storm:
		s.storm=s.time+rng.randf_range(15,30)
		var p=s.pos+_random_point(5.0)
		var pole=closest_kind(["rodpole"],p,12.0)
		if not pole.is_empty():
			p=pole.p
			pole.stored=mini(8,pole.stored+1)
			say("避雷针吸收了雷电，凝成一枚星晶。","loot")
		else:threat(p,1.6,1.0,25,"雷击","spark")
		sound.emit("thunder")
		flash.emit("thunder",p,"")
		var o=closest_kind(["wall","farm","tent","bench","rack"],p,2.5) if pole.is_empty() else {}
		if not o.is_empty() and o.built:
			o.burn=14.0
			o.rev+=1
			say("闪电引燃了营地，点击着火的设施灭火。","warn")
	if not walkable(s.pos,PLAYER_R-0.04):s.pos=nearest_free(s.pos)

func ambience():
	if s.level:return
	if s.weather in [1,3]:sound.emit("rain")
	elif night():sound.emit("owl" if rng.randf()<0.44 else "wind")
	elif at_sea() or absf(s.pos.y-river(s.pos.x))<3.8:sound.emit("stream")
	elif rng.randf()<0.6:sound.emit("bird")
	if near_fire:sound.emit("crackle")

func on_dawn(resting:=false):
	s.calendar_day=day()
	merge_ground()
	pasture_morning()
	restore_habitats()
	mark("morning")
	if day()>4*season_len:mark("year")
	if season_day()==1:
		mark("winter")
		journal(Book.SEASONS[season()]+"到了。")
		if s.get("seasonal",true):
			var which=Book.FESTIVAL.find(season())
			if day()<=season_len*4 and not s.bosses.has(Book.BOSS[which]):
				var news=Book.GOALS[which]+"神龛已随"+Book.SEASONS[season()]+"开启，无需供礼。"
				say(news,"loot")
				journal(news)
		s.weather=0
		s.weather_until=s.time+0.24*day_len
		changed_world.emit()
	if not resting:
		say("第 %d 天  ·  %s"%( [day(),Book.SEASONS[season()]] ),"region",true)
		sound.emit("dawn")
	for m in world.mobs.values():
		if m.get("illusion",false) and s.mind>hero[4]*0.22:world.mobs.erase(m.id)
		elif m.get("hound",false) and m.p.distance_to(s.pos)>20:world.mobs.erase(m.id)
	if not s.level:
		for o in world.objects.values():
			if o.k=="stump" and s.time-o.get("born",s.time)>day_len*4 and o.p.distance_to(s.pos)>3:
				o.k=o.old
				o.r=0.35
				o.h=book.flora[o.k].h
				o.rev+=1
	world_rev+=1
	if not resting and autosave_enabled and s.hp>0:save_point.emit("dawn")

func sleep_until_morning(inn:bool)->bool:
	if traveling():return refuse("远行有约，不能在这里过夜。")
	if s.level:return refuse("地下无法安睡。")
	if hour()<0.46:return refuse("太阳还很高，过了正午再休息。")
	if s.food<36:return refuse("先吃点东西，至少需要 36 饱腹。")
	for m in world.mobs.values():
		if dangerous(m) and m.p.distance_to(s.pos)<7:return refuse("附近有野兽，先脱离危险。")
	if inn and not spend({"coin":3}):return refuse("住宿需要 3 枚铜星。")
	var skip=(1.055-hour())*day_len
	if s.raids and s.time+skip>=s.raid_at:s.raid_at=s.time+skip+20
	s.time+=skip
	s.light=false
	s.food-=32
	s.hp=minf(hero[2],s.hp+(58 if inn else 44))
	s.mind=minf(hero[4],s.mind+54)
	s.dark=0
	s.temp=19
	s.wet=0
	s.chill=maxf(0,s.chill-skip)
	s.warm=maxf(0,s.warm-skip)
	s.glow=maxf(0,s.glow-skip)
	s.stats.sleep+=1
	manage_sites(skip)
	on_dawn(true)
	s.weather_until=s.time+day_len*0.18
	panel.emit("",0)
	flash.emit("dawn",s.pos,"")
	sound.emit("dawn")
	say("一夜安眠  ·  第 %d 天"%day(),"region",true)
	save_point.emit("sleep")
	return true

func fall():
	if s.ended:return
	if traveling() and equip_id("charm")!="amulet":
		verdict(-1,"你因"+s.cause+"倒下了，留在家中的一切都安好。")
		return
	s.stats.death+=1
	journal("在"+book.REGIONS[region(s.pos)]+"因"+s.cause+"倒下。")
	reset_transients()
	dangers.clear()
	if equip_id("charm")=="amulet":
		s.gear.charm={}
		s.hp=hero[2]*0.72
		s.food=maxf(s.food,65)
		s.mind=maxf(s.mind,65)
		s.temp=18
		s.dark=0
		s.glow=55
		immune=6
		flash.emit("win",s.pos,"归心符")
		say("归心符碎了。你又听见了风。","region")
		sound.emit("magic")
		save_point.emit("revive")
		return
	sound.emit("death")
	if s.mode==2:
		s.ended=true
		s.hp=0.0
		save_point.emit("end")
		panel.emit("death",0)
		return
	if s.mode==1:
		var grave=empty_bin(32)
		var has_items=false
		for i in size_bag():
			var stack=s.bag[i]
			if stack.is_empty() or book.items[stack.id].get("key",false):continue
			has_items=true
			grave[i]=stack
			s.bag[i]={}
		if has_items:
			var o=add_fixed("grave",s.pos,{"bin":grave,"r":0.0})
			s.grave=o.p
			s.grave_level=s.level
	step_layer(0,LANDING if s.home==NO_POINT else s.home+Vector2.DOWN*1.26)
	s.hp=hero[2]*(0.68 if s.mode==1 else 1.0)
	s.food=hero[3]*0.68
	s.mind=hero[4]*0.65
	s.dark=0
	s.temp=18
	s.wet=0
	s.glow=45.0
	s.light=false
	immune=8.0
	save_point.emit("death")
	panel.emit("death",0)
