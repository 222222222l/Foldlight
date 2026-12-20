extends SceneTree
## A new-save usability route, for all 12 travelers in all four starting seasons.
## Actions go through the simulation. No grants, stat edits, teleports or clock skips.
const Game=preload("res://core/simulation.gd")
const Storage=preload("res://core/saves.gd")
const DT=.075
var g
var writes=Storage.new("user://checks/first_night/")
var errors=0
var checks=0
var passes=0
var total_ticks=0
var seed_number=0
var first_camp=0.
var last_camp=0.
var trials=[]
var started=0.

func _init():
	for season in 4:
		for person in 12:
			g=Game.new()
			seed_number=2026+(season*12+person)*619
			g.setup(person,seed_number,1,1,1,season)
			started=g.s.time
			if route(person,season):
				passes+=1
			else:
				print("FAILED ROUTE ",seed_number," ",g.hero[0]," at ",g.s.pos," ",g.message_log.slice(0,3))
	var record=FileAccess.open("res://../work/first-night.json",FileAccess.WRITE)
	record.store_string(JSON.stringify({"passes":passes,"failed":errors,"ticks":total_ticks,"checks":checks,"samples":trials},"\t"))
	record.close()
	print("FIRST NIGHT routes=",passes," checks=",checks," ticks=",total_ticks," fire seconds=",snappedf(first_camp,.1),"..",snappedf(last_camp,.1)," errors=",errors)
	quit(int(errors>0))

func test(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		errors+=1
		print("CHECK FAILED | ",seed_number," ",label)
	return ok

func tick_one():
	total_ticks+=1
	g.tick(DT)

func approach(o:Dictionary):
	g.interact("use",o.id)
	for j in 460:
		if g.target_id==0:break
		tick_one()

func gather(k:String,around:Vector2)->bool:
	var target=g.closest_kind([k],around,3.8)
	if not test(not target.is_empty(),"find "+k):return false
	var n=g.s.stats.harvest
	approach(target)
	return test(g.s.stats.harvest>n,"harvest "+k)

func route(hero:int,season:int)->bool:
	if not test(g.day()==1 and g.season()==season,"start date"):return false
	if not gather("sticks",Vector2(-1.62,.18)):return false
	if not gather("flint",Vector2(1.47,.06)):return false
	if not test(g.craft("axe"),"craft axe"):return false
	if not gather("grass",Vector2(2.67,1.99)):return false
	if not gather("tree",Vector2(4.45,-1.04)):return false
	if not test(g.craft("fire"),"prepare fire"):return false
	var built=false
	for i in 24:
		var p=g.s.pos+Vector2.from_angle(PI*.5+TAU*i/24.)*2.25
		if g.place_reason(p)=="":
			built=g.put_down(p)
			if built:break
	if not test(built and g.s.done.has("camp"),"place fire"):return false
	var fire_time=g.s.time-started
	if first_camp<=0. or fire_time<first_camp:first_camp=fire_time
	last_camp=maxf(last_camp,fire_time)
	if not test(g.set_talent(hero%2) and g.talent_perk(hero%2),"choose perk"):return false
	if not test(writes.save(1,g,true),"camp save"):return false
	var restored=Game.new()
	restored.load_state(writes.load_slot(1))
	g=restored
	if not test(g.s.hero==hero and g.s.seed==seed_number and g.talent_perk(hero%2) and g.s.done.has("camp"),"camp recovery"):return false
	var inn=g.closest_kind(["inn"],Vector2(-4,-11),2.)
	if not test(not inn.is_empty(),"find village inn"):return false
	approach(inn)
	if not test(g.s.pos.distance_to(inn.p)<=g.reach(inn)+.14 and g.s.pos.y< -7.3,"arrival on far bank"):return false
	var before=g.count("coin")
	if not test(not g.manage(inn.id,"sleep") and g.count("coin")==before,"no early fee"):return false
	for j in 2300:
		if g.hour()>=.48:break
		tick_one()
	if not test(g.hour()>=.48 and g.day()==1,"wait for beds"):return false
	if not test(g.manage(inn.id,"sleep"),"rent a room"):return false
	if not test(g.count("coin")==before-3 and g.s.stats.sleep==1,"fee charged once"):return false
	if not test(g.day()==2 and g.s.hp>0. and g.s.stats.death==0 and g.s.stats.build>=1,"day two"):return false
	var row={"seed":seed_number,"hero":g.hero[0],"season":g.book.SEASONS[season],"seconds_to_fire":snappedf(fire_time,.01),"day":g.day(),"hp":snappedf(g.s.hp,.1),"food":snappedf(g.s.food,.1),"deaths":g.s.stats.death}
	print("ONBOARDING ",JSON.stringify(row))
	trials.append(row)
	return true
