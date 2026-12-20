extends "res://core/actions.gd"

var dangers:Array=[]
var boss_close:=0
var stalker_time:=0.0
var ecology:=0.0
var trap_clock:=0.0

func hit_mob(m:Dictionary,n:float,src:Vector2):
	if not world.mobs.has(m.id) or m.tame or m.k in Almanac.PEACEFUL or sheltered(m):return
	m.hp-=n
	m.hit=0.16
	m.rage=8.5
	var shove=src.direction_to(m.p)
	m.p=slide(m.p,shove*(0.08 if m.boss else 0.24),0.17,m.k in Almanac.FLY,true)
	if book.mobs[m.k].dmg==0:
		m.mode="flee"
		m.timer=2.1
		m.face=shove
	flash.emit("hit",m.p,str(ceili(n)))
	sound.emit("hurt_mob")
	if m.hp>0:return
	wildlife_return(m)
	world.mobs.erase(m.id)
	world_rev+=1
	s.stats.kills+=1
	var loot=book.mobs[m.k].loot.duplicate()
	if m.k=="dragon":
		s.red_dragon=0
		s.last_dragon=day()
		mark("dragon")
		journal("赤龙的鳞片化作了金色的风。")
		say("长灯余章  ·  踏云赤龙已离去","region",true)
		flash.emit("win",m.p,"踏云赤龙")
		sound.emit("ending")
		boss_close=0
	elif m.boss:
		var i=Book.BOSS.find(m.k)
		var part=Book.RELICS[i]
		s.bosses[m.k]=true
		# Key items always take priority. A full pack sends an ordinary stack to the ground.
		if _capacity(s.bag,part,size_bag())==0:
			for k in range(size_bag()-1,-1,-1):
				if not book.items[s.bag[k].id].get("key",false):
					discard(k,true)
					break
		give(part,1)
		loot.erase(part)
		var o=obj(m.get("shrine",-1))
		if not o.is_empty():
			o.state=2
			o.rev+=1
		journal("击败"+book.title(m.k)+"，获得"+book.title(part)+"。")
		mark("guardian")
		flash.emit("win",m.p,book.title(part))
		say("取回了 "+book.title(part)+"  ·  %d / 4"%s.bosses.size(),"region",true)
		sound.emit("achieve")
		boss_close=0
	if book.mobs[m.k].dmg>0:mark("fight")
	flash.emit("vanish",m.p,"")
	give_set(loot,m.p)
	if target_id==m.id:cancel_travel()
	if m.boss:save_point.emit("boss_clear")

func injure(harm:float,why:String,src:=NO_POINT,physical:=false):
	if s.ended or s.hp<=0.0 or (physical and (immune>0.0 or s.cooldowns.get("mirage",0.)>s.time)):return
	var armor=equip_id("body")
	if physical and armor!="":
		harm*=1.0-book.items[armor].armor
		damage_gear("body",1.0)
	harm*=[0.5,1.0,1.35][s.mode]
	s.hp=maxf(0,s.hp-harm)
	if s.hp<=0.0:s.cause=why
	if physical:
		if following_marker:
			cancel_travel()
			say("遇袭，已停止赶路。","warn",true)
		immune=0.52
		hurt=0.32
		flash.emit("pain",s.pos,"−"+str(ceili(harm)))
		sound.emit("pain")
		if src!=NO_POINT:
			for i in 3:
				s.pos=slide(s.pos,src.direction_to(s.pos)*0.12)
		if not fishing.is_empty():
			stop_fishing()
			say("钓线松了。等风浪过去，重新抛线。","warn")
	elif hurt<=0.0:
		hurt=0.13

func shots_step(dt:float):
	for i in range(projectiles.size()-1,-1,-1):
		var shot=projectiles[i]
		shot.elapsed+=dt
		var to_player=shot.target==0
		var m=obj(shot.target)
		if not to_player and not m.is_empty():shot.goal=m.p
		var f=minf(1.0,shot.elapsed/shot.total)
		shot.p=shot.start.lerp(shot.goal,f)
		if f<1.0:continue
		projectiles.remove_at(i)
		if to_player:
			flash.emit("chop",shot.p,"")
			if s.pos.distance_to(shot.p)<1.25:injure(shot.dmg,"墨羽的影箭",shot.start,true)
		elif not m.is_empty() and world.mobs.has(m.id):
			if shot.get("snare",0.)>0:m.slow=maxf(shot.snare,m.slow)
			if shot.kind=="star":
				m.slow=2.1
				flash.emit("frost",shot.p,"")
			hit_mob(m,shot.dmg,shot.start)
	for i in range(dangers.size()-1,-1,-1):
		var hazard=dangers[i]
		hazard.timer-=dt
		if hazard.timer>0:continue
		dangers.remove_at(i)
		if hazard.has("owner") and not world.mobs.has(hazard.owner):continue
		flash.emit(hazard.fx,hazard.p,"")
		if s.pos.distance_to(hazard.p)<hazard.r:injure(hazard.dmg,hazard.reason,hazard.p,true)
		sound.emit("impact")

func threat(p:Vector2,radius:float,delay:float,n:float,reason:String,fx:String,owner:=-1):
	var a={"p":p,"r":radius,"timer":delay,"duration":delay,"dmg":n,"reason":reason,"fx":fx}
	if owner>0:a.owner=owner
	dangers.append(a)

func special_attack(m:Dictionary):
	var dir=m.p.direction_to(s.pos)
	var reason=book.title(m.k)
	match m.k:
		"stag":
			for j in range(1,6):threat(m.p+dir*j*1.38,1.22,0.48+0.12*j,25,reason,"leaf",m.id)
		"bear":
			threat(m.p,4.1,0.95,35,reason,"frost",m.id)
			for j in 5:threat(m.p+Vector2.from_angle(1.25664*j)*5.4,1.28,1.47,25,reason,"frost",m.id)
		"scorpion":
			for j in 3:threat(s.pos+dir.orthogonal()*(j-1)*1.87,1.45,0.77+0.21*j,20,reason,"spark",m.id)
		"dragon":
			var at=s.pos
			for j in 9:
				var aim=at+dir.rotated(TAU*j/9.0)*(2.85 if j%2==0 else 4.12)
				threat(aim,1.58,.79+.12*(j%3),31,reason,"spark",m.id)
			threat(at,1.86,1.46,42,reason,"spark",m.id)
			if m.step%2==1:
				for i in range(-1,2):
					threat(m.p+dir.rotated(i*.48)*2.21,1.31,1.94,24,reason,"leaf",m.id)
		"raven":
			for j in range(-2,3):
				var target=m.p+dir.rotated(j*0.34)*maxf(3.4,m.p.distance_to(s.pos))
				projectiles.append({"p":m.p,"start":m.p,"goal":target,"target":0,"dmg":23,"kind":"shadow","total":0.85,"elapsed":0.0})
				threat(target,1.05,1.37,12,reason,"shade",m.id)
			if m.step%3==0:
				spawn_mob("bat",m.p+Vector2.LEFT,{"rage":8.5,"summoned":true})
	sound.emit("roar")
	m.step+=1
	m.mode="rest"
	m.timer=1.0
	m.cd=1.62
	m.special=rng.randf_range(5.2,7.4)

func beast_launch(m:Dictionary):
	var spec=book.mobs[m.k]
	var radius=spec.reach
	if s.pos.distance_to(m.lock)<radius*0.66+0.43 and s.pos.distance_to(m.p)<radius+0.9:
		injure(spec.dmg,book.title(m.k),m.p,true)
		if m.k=="shade" and dodge<=0:s.mind=maxf(s.mind-8,0)
	flash.emit("swipe",m.lock,"")
	if m.k in ["wolf","boar","fox","stag"]:
		m.p=slide(m.p,m.p.direction_to(m.lock)*minf(m.p.distance_to(m.lock),0.63),0.25,false,true)
	m.cd=1.35 if m.boss else 1.55
	m.timer=0.48 if m.boss else 0.67
	m.mode="rest"

func pet_action(m:Dictionary,speed:float,dt:float)->Vector2:
	if m.p.distance_to(s.pos)>15.5:
		m.p=nearest_free(s.pos+Vector2(-1,1))
	var foe={}
	var best=6.5
	for other in world.mobs.values():
		if not dangerous(other) or other.p.distance_to(s.pos)>7.0:continue
		var dist=m.p.distance_to(other.p)
		if dist<best:
			best=dist
			foe=other
	if not foe.is_empty():
		if best<1.75 and m.cd<=0:
			m.cd=1.25
			hit_mob(foe,14.0,m.p)
			m.hp-=minf(6,book.mobs[foe.k].dmg*0.22)
			if m.hp<=0:
				m.hp=book.mobs.dog.hp*0.35
				m.tame=false
				s.pet=0
				m.mode="flee"
				m.timer=4.0
				m.face=m.p.direction_to(s.pos).orthogonal()
				say("栗子受伤逃走了。可以再次喂食。","warn")
			return Vector2.ZERO
		if best>=1.7:return m.p.direction_to(foe.p)*speed
	if m.p.distance_to(s.pos)>1.8:return m.p.direction_to(s.pos)*speed*1.52
	m.hp=minf(book.mobs.dog.hp,m.hp+dt*0.7)
	return Vector2.ZERO

func animal_step(m:Dictionary,dt:float):
	if m.has("barn") or (m.has("footprint") and s.get("leading",-1)==m.id):
		stock_step(m,dt)
		return
	var d=m.p.distance_to(s.pos)
	if d>24.0 and not m.tame and not m.get("hound",false):return
	var k=m.k
	var spec=book.mobs[k]
	var fly=k in Almanac.FLY or k=="duck"
	m.cd-=dt
	m.timer-=dt
	m.hit=maxf(0,m.hit-dt)
	m.rage=maxf(0,m.rage-dt)
	m.slow=maxf(0,m.slow-dt)
	var speed=spec.speed*(0.33 if m.slow>0 else 1.0)
	var dir=Vector2.ZERO
	m.move=Vector2.ZERO
	var angry=dangerous(m) and (d<spec.aggro+float(night())*1.5 or m.rage>0.0 or m.get("hound",false))
	if m.boss:
		if d<19.5:boss_close=m.id
		m.special=m.get("special",2.8)-dt
		if m.hp<spec.hp*0.5:speed*=1.22
	if k=="folk":
		resident_walk(m,dt,d)
		return
	if m.mode=="wind":
		if m.timer<=0:beast_launch(m)
		return
	if m.mode=="rest" and m.timer>0:return
	if m.tame:
		dir=pet_action(m,speed,dt)
	elif m.mode=="flee" and m.timer>0:
		dir=m.face*speed
	elif (k in ["rabbit","deer"] and d<3.3) or (k=="hen" and d<0.94):
		dir=s.pos.direction_to(m.p)*speed
		m.mode="flee"
		m.timer=0.72
	elif angry:
		if m.boss and m.special<=0 and d<10.0:
			special_attack(m)
			return
		if d<=spec.reach and m.cd<=0:
			m.mode="wind"
			m.timer=0.77 if m.boss else 0.51
			m.lock=s.pos
			m.face=m.p.direction_to(s.pos)
			if d<4.0:sound.emit("growl")
			return
		m.mode="chase"
		m.rage=maxf(2.4,m.rage)
		if d>spec.reach*0.79:
			dir=m.p.direction_to(s.pos)*speed
			if not fly and not s.level and not at_sea() and signf(m.p.y-river(m.p.x))!=signf(s.pos.y-river(s.pos.x)) and d>2.2:
				var bx=0.0
				for b in world.bridges:
					if absf(m.p.x-b)<absf(m.p.x-bx):bx=b
				var wp=Vector2(bx,river(bx))
				if m.p.distance_to(wp)<1.5:wp.y+=1.9*signf(s.pos.y-river(s.pos.x))
				dir=m.p.direction_to(wp)*speed
	elif m.p.distance_to(m.home)>(8.0 if m.boss else 5.1):
		dir=m.p.direction_to(m.home)*speed*0.58
		m.mode="return"
	else:
		if m.timer<=0 or m.mode in ["chase","return","rest"]:
			if m.mode=="roam" or rng.randf()<0.38:
				m.mode="idle"
				m.timer=rng.randf_range(1.0,4.1)
			else:
				m.mode="roam"
				m.timer=rng.randf_range(0.65,2.0)
				m.face=Vector2.from_angle(rng.randf_range(-PI,PI))
		if m.mode=="roam":
			dir=m.face*speed*(0.23 if k!="bee" else 0.53)
			if k=="duck" and wet_land(m.home)<0 and wet_land(m.p+dir*dt)>-0.13:
				dir=m.p.direction_to(m.home)*speed*0.4
	if dir.length_squared()>0.001:
		m.face=dir.normalized()
		var before=m.p
		m.p=slide(m.p,dir*dt,0.23 if not m.boss else 0.36,fly,true)
		m.move=(m.p-before)/maxf(dt,0.001)
		if m.p==before and m.mode=="roam":m.timer=0
		if m.p==before and angry and not fly:
			var fence=closest_kind(Almanac.WALLS,m.p,1.3)
			if not fence.is_empty() and m.cd<=0 and not fence.get("open",false):
				fence.hp-=spec.dmg
				m.cd=1.2
				flash.emit("chop",fence.p,"")
				if fence.hp<=0:
					erase_fixed(fence)
					sound.emit("break")
	if dangerous(m) and not fly and m.cool<=s.time:
		var spike=closest_kind(["spike"],m.p,0.96)
		if not spike.is_empty():
			spike.uses-=1
			m.cool=s.time+1.1
			hit_mob(m,25,spike.p)
			if spike.uses<=0:erase_fixed(spike)

func beasts(dt:float):
	shots_step(dt)
	ai_elapsed+=dt
	if ai_elapsed<0.033:return
	boss_close=0
	var elapsed=ai_elapsed
	ai_elapsed=0.0
	for m in world.mobs.values():
		if world.mobs.has(m.id):animal_step(m,elapsed)


func resident_walk(m:Dictionary,dt:float,d:float):
	if d<=2.25:
		m.face=m.p.direction_to(s.pos)
		return
	var rest=night() and m.folk!=11
	var follow=m.p.distance_to(m.home)>(.4 if rest else 1.67)
	if follow:
		m.mode="return"
		m.face=m.p.direction_to(m.home)
	elif rest:
		m.mode="idle"
		return
	elif m.timer<0 or m.mode=="return":
		if m.mode in ["return","roam"]:
			m.mode="idle"
			m.timer=4.5+sin(m.v+s.time)
		else:
			m.face=Vector2.from_angle(m.v*.67+s.time*.61)
			m.mode="roam"
			m.timer=1.69+.39*sin(m.v)
	if m.mode not in ["roam","return"]:return
	var before=m.p
	m.p=slide(m.p,m.face*dt*.72,.24,false,true)
	m.move=(m.p-before)/maxf(dt,.001)
	if m.move.length_squared()<.01:m.timer=0
