extends SceneTree
## Traverse an ordinary seed through to the ending, using gameplay orders only.
## No grants, teleport commands, mob edits, clock skips or direct stat writes.
const Sim=preload("res://core/simulation.gd")
const Storage=preload("res://core/saves.gd")
var g=Sim.new()
var storage=Storage.new("user://checks/expedition/")
var failed:=false
var completed:=0
var ticks:=0
var healing:=0
var seen_shots:=0
var seen_skill:={}
var distance_max:=0.0
var code:=2026
var calendar:=false
var long_run:=false
var lodgings:=0
var repairs:=0
const DT=0.05

func _init():
	if OS.get_cmdline_user_args().size()>0:code=int(OS.get_cmdline_user_args()[0])
	long_run=OS.get_cmdline_user_args().has("hundred")
	calendar=long_run or OS.get_cmdline_user_args().has("year")
	if long_run:storage=Storage.new("user://checks/long_run/")
	g.setup(0,code,1,1,1,0,1,true,calendar)
	print("Starting seed=",code," at ",g.s.pos,"  ",g.hero[0],"  normal, calendar=",calendar)
	camp()
	if not failed:
		if calendar:four_seasons()
		else:journey()
	if long_run and not failed:
		checkpoint_home()
		if not failed:farm_day(101)
		if not failed:
			check(g.day()==101 and g.s.stats.death==0 and g.s.won,"survive one hundred days")
			check(lodgings>20 and repairs>1 and g.s.stats.kills>65,"repeated postgame interactions")
			print("LONG RUN day=",g.day()," stays=",lodgings," repairs=",repairs," alerts=",raids_seen," ticks=",ticks," harvests=",g.s.stats.harvest," deaths=",g.s.stats.death)
	if not failed:
		check(g.s.won and g.s.done.has("end"),"light the tower")
		check(storage.save(1,g),"save the ending")
		var resumed=Sim.new()
		resumed.load_state(storage.load_slot(1))
		resumed.tick(DT)
		check(resumed.s.won and resumed.s.bosses.size()==4 and not resumed.s.ended,"continue after victory")
		print("TRAIL STATS ",g.s.stats," hp=",g.s.hp," food=",g.s.food," day=",g.day()," elapsed=",g.s.time-g.day_len*.055," salves=",healing," special=",seen_skill)
	else:
		print("POSITION ",g.s.pos," HP ",g.s.hp," inventory ",pack()," messages ",g.message_log.slice(0,4))
	print("EXPEDITION seed=",code," checks=",completed," failed=",failed)
	quit(1 if failed else 0)

func pack():
	var result={}
	for it in g.s.bag:
		if not it.is_empty():result[it.id]=it.n
	return result
func check(ok:bool,label:String)->bool:
	if failed:return false
	if not ok:
		failed=true
		push_error("EXPEDITION FAILED | "+label)
		return false
	completed+=1
	return true
func tick(direction:=Vector2.ZERO,attack:=false,delta:=DT):
	if failed:return
	g.tick(delta,direction,false,attack)
	ticks+=1
	if g.s.stats.death>0 or g.s.ended or ticks>(480000 if long_run else (150000 if calendar else 15000)):
		check(false,"stay alive "+g.s.cause+"  ticks "+str(ticks))
		return
	if g.s.hp<g.hero[2]-32 and g.has("salve"):
		g.use_item(g.find_item("salve"))
		healing+=1
	if g.s.food<g.hero[3]-38:
		for food in ["berry","bread","veg","roast","cake","honey"]:
			if g.has(food):
				g.use_item(g.find_item(food))
				break
	if g.s.light and (g.near_fire or (not g.s.level and not g.night())):g.toggle_light()
	if not g.s.light and (g.s.level or g.night()) and not g.near_fire and g.equip_id("light")!="":g.toggle_light()
	if g.equip_id("light")=="lantern" and g.s.gear.light.dur<96 and g.has("sap"):g.refill()
	if not g.dangers.is_empty():seen_skill[g.dangers[0].reason]=true
	if not g.projectiles.is_empty():seen_shots+=1

func harvest(kind:String):
	if failed:return
	var item=g.closest_kind([kind],g.s.pos,28.0)
	if not check(not item.is_empty(),"nearby "+kind):return
	var count_before=g.s.stats.harvest
	g.interact("use",item.id)
	var depart=g.s.pos
	var planned=g.route.duplicate()
	var last_waypoints=planned
	for i in 460:
		if g.jam>.1:last_waypoints=g.route.duplicate()
		tick()
		if failed or g.target_id==0:break
	if g.s.stats.harvest<=count_before:
		print("Stopped harvesting from ",depart," plan ",planned," remaining ",last_waypoints," position ",g.s.pos," clear water gap ",g.wet_land(g.s.pos))
	check(g.s.stats.harvest>count_before,"harvest "+kind+" at "+str(item.p))
func build(id:String,p:Vector2):
	if failed:return
	if not check(g.craft(id),"craft "+id+" "+g.reason(id)):return
	if not check(g.put_down(p),"build "+id+" "+g.place_reason(p)):return
	print("Built ",id," at ",p," after ",ticks*DT)
func craft(id:String,n:=1):
	if failed:return
	for i in n:
		if not check(g.craft(id),"make "+id+" "+g.reason(id)):return

func travel(goal:Vector2,dist:=.22):
	if failed:return
	var attempts=0
	while g.s.pos.distance_to(goal)>dist+.14 and attempts<5 and not failed:
		attempts+=1
		var path=g.path_to(g.s.pos,goal,dist)
		if not check(not path.is_empty(),"find route to "+str(goal)):return
		for point in path:
			var stagnant=0
			for step in 680:
				if failed or g.s.pos.distance_to(point)<.15:break
				var start=g.s.pos
				var dir=start.direction_to(point)
				tick(dir,g.equip_id("hand")=="sword")
				if start.distance_to(g.s.pos)<.025:stagnant+=1
				else:stagnant=0
				if stagnant>3:break
			if stagnant>3 or failed:break
		g.cancel_travel()
	check(g.s.pos.distance_to(goal)<=dist+.17,"reached "+str(goal))
func visit(kind:String,at:Vector2,key:String):
	if failed:return
	travel(at,1.52)
	var place=g.closest_kind([kind],at,1.1,false)
	if not check(not place.is_empty(),"find "+kind+" "+str(at)):return
	if not check(g.manage(place.id,key),"visit "+kind+" "+key):return
	print("Used ",kind," ",key," at ",g.s.pos," hp=",snappedf(g.s.hp,.1)," time=",snappedf(g.s.time,.1))

func camp():
	for kind in ["sticks","flint"]:harvest(kind)
	craft("axe")
	for kind in ["grass","tree","sticks","flint"]:harvest(kind)
	craft("pick")
	for kind in ["fir","ore","tree","fir","ore","tree","ore"]:harvest(kind)
	for i in 3:harvest("grass")
	for i in 10:harvest("flower")
	for i in 3:harvest("grass")
	if failed:return
	print("Gathered ",pack())
	travel(Vector2(.05,.9))
	build("fire",Vector2(-1.49,.27))
	build("bench",Vector2(1.76,.54))
	craft("brick",2)
	craft("coal",3)
	build("forge",Vector2(-.02,2.77))
	craft("sword")
	if not failed:check(g.use_item(g.find_item("sword")),"equip sword")
	craft("rope",2)
	craft("armor")
	craft("salve",5)
	if failed:return
	check(g.equip_id("hand")=="sword" and g.equip_id("body")=="armor","prepared")
	print("Ready to travel ",pack()," at ",g.s.pos," health=",g.s.hp," day=",g.day()," hour=",g.hour())
	if not check(storage.save(1,g),"save expedition"):return
	g.load_state(storage.load_slot(1))
	check(g.equip_id("hand")=="sword" and g.equip_id("body")=="armor","load equipment")
func duel(index:int):
	if failed:return
	visit("shrine",g.SHRINES[index],"summon")
	if failed:return
	var kind=g.Book.BOSS[index]
	var shrine=g.closest_kind(["shrine"],g.s.pos,4.0,false)
	var foe=g.obj(shrine.mob_id)
	if not check(not foe.is_empty(),"summoned "+kind):return
	g.interact("attack",foe.id)
	var last_roll=-1
	for i in 900:
		if failed or not g.world.mobs.has(foe.id):break
		var danger=0
		for h in g.dangers:
			if h.timer<.13 and h.p.distance_to(g.s.pos)<h.r:danger+=1
		if foe.mode=="wind" and foe.timer<=.13:danger+=1
		if danger>0 and g.dodge_cd<=0 and i-last_roll>10:
			g.start_dodge(g.s.pos.direction_to(foe.p).orthogonal())
			last_roll=i
		tick(Vector2.ZERO,true)
		if g.target_id==0 and g.dodge<=0 and g.world.mobs.has(foe.id):g.interact("attack",foe.id)
	check(g.s.bosses.has(kind) and g.has(g.Book.RELICS[index]),"obtained "+kind+" seal")
	print("Fight ",kind," hp=",g.s.hp," weapon=",g.equip_id("hand")," seals=",g.s.bosses.size()," t=",g.s.time-g.day_len*.055)
func journey():
	duel(0)
	duel(1)
	duel(2)
	visit("gate",g.CAVE_MOUTH,"layer")
	if not check(g.s.level==1,"enter cave"):return
	duel(3)
	visit("exit",Vector2(0,-2),"layer")
	if not check(g.s.level==0,"return from cave"):return
	visit("tower",g.TOWER,"victory")


var farms=[]
var refuge=Vector2(-1.36,-14.62)
var raids_seen=0
var alert_active=false
var conditions:={}
var observed={}
func build_near(k:String,where:=Vector2(999,999)):
	if where==Vector2(999,999):where=refuge
	if not check(g.craft(k),"prepare "+k+" "+g.reason(k)):return -1
	for j in 6:
		for i in 24:
			var at=where+Vector2.from_angle(float(i)/24*TAU)*(1.6+.4*j)
			if g.place_reason(at)!="":continue
			if g.put_down(at):return g.s.uid
	g.cancel_place()
	check(false,"found room for "+k)
	return -1
func tidy():
	for k in ["rot","feather","mush","meat","fang","hide","honey","nut","cone","wool","silk","egg","ice","gear","salt"]:
		while g.count(k)>0:g.discard(g.find_item(k),true)
func provision():
	if failed:return
	for k in ["rock","rock","fir","tree","grass","grass","grass","carrot"]:harvest(k)
	craft("rope")
	travel(refuge)
	refuge=g.s.pos
	for i in 2:
		var id=build_near("farm")
		if not check(id>0,"planting area"):return
		farms.append(id)
		if not check(g.manage(id,"seed"),"plant"):return
	build_near("scarecrow")
	tidy()
	print("Village farm ",farms," at ",refuge," bag ",pack())
func farm_day(target_day:int):
	if failed:return
	travel(refuge)
	if failed:return
	var day_now=g.day()
	while g.day()<target_day and not failed:
		var delta=.08
		tick(Vector2.ZERO,true,delta)
		conditions[g.s.weather]=true
		observed[g.season()]=true
		if g.s.raid and not alert_active:raids_seen+=1
		alert_active=bool(g.s.raid)
		if ticks%40==0:
			if g.s.pos.distance_to(refuge)>1.5 and g.target_id==0:travel(refuge)
			for f in farms:
				var o=g.obj(f)
				if not check(not o.is_empty(),"garden survives"):return
				if g.s.pos.distance_to(o.p)>4.65:continue
				if o.get("burn",0.0)>0:check(g.manage(o.id,"quench"),"put out a fire")
				if o.finish>0 and o.finish<=g.s.time:
					check(g.manage(f,"collect"),"harvest")
					check(g.manage(f,"seed"),"sow")
				elif o.finish>g.s.time+g.day_len*.72 and g.has("rot"):g.manage(f,"feed")
			if long_run and day_now>=25 and g.hour()>.48 and not failed:stay_at_inn()
		if g.day()!=day_now:
			day_now=g.day()
			print("Day ",day_now," season=",g.season()," hp=",snappedf(g.s.hp,.1)," food=",snappedf(g.s.food,.1)," mind=",snappedf(g.s.mind,.1)," position=",g.s.pos," carrots=",g.count("veg")," sword=",g.s.gear.hand.get("dur",0)," kills=",g.s.stats.kills)
			if day_now%3==0:tidy()
			if g.season_day()==1:
				check(storage.save(1,g),"seasonal save")
				g.load_state(storage.load_slot(1))
				if long_run and day_now>25:
					print("RECOVERY day=",day_now," objects=",g.world.objects.size()," mobs=",g.world.mobs.size()," bytes=",FileAccess.get_file_as_bytes(storage.slot_path(1)).size())
					check(g.s.won and g.day()==day_now and g.s.bosses.size()==4,"postgame checkpoint")

func checkpoint_home():
	# Use the same farm and character as the full first year. The extra plot,
	# food and equipment below are funded with gathering and crop sales.
	check(storage.save(2,g,true),"preserve first year")
	tidy()
	travel(g.LANDING)
	for kind in ["grass","grass","fir","tree","rock"]:harvest(kind)
	if failed:return
	travel(refuge)
	var patch=build_near("farm")
	if patch<0:return
	farms.append(patch)
	check(g.manage(patch,"seed"),"start third field")
	print("POSTGAME ",farms," ",pack())
	repair_blade()

func sell_carrots(amount:int):
	if failed:return
	while g.count("coin")<amount and g.count("veg")>=9:
		if not g.trade(22):return

func repair_blade():
	if failed:return
	var wheel=g.closest_kind(["whetstone"],g.LANDING,5.,false)
	if not check(not wheel.is_empty(),"keep the grinding wheel"):return
	var inn=Vector2(-3.94,-10.94)
	travel(inn,1.73)
	sell_carrots(7)
	if g.count("flint")<2 and g.count("coin")>=2:check(g.trade(5),"buy repair stones")
	if failed:return
	travel(wheel.p,1.95)
	if not check(g.equip_id("hand")=="sword" and g.manage(wheel.id,"sharpen"),"sharpen after victory"):return
	repairs+=1
	travel(refuge)

func stay_at_inn():
	if g.s.raid:return
	var inn=g.closest_kind(["inn"],Vector2(-4,-11),1.,false)
	if not check(not inn.is_empty(),"inn after victory"):return
	if g.s.pos.distance_to(inn.p)>4.52:travel(inn.p,2.6)
	if failed:return
	sell_carrots(5)
	if g.count("coin")>=3 and g.s.food>=55 and g.manage(inn.id,"sleep"):
		lodgings+=1
		if g.s.gear.hand.get("dur",0.)<64:repair_blade()
		if g.count("seed")>=50:g.discard(g.find_item("seed"),true)
		travel(refuge)
func four_seasons():
	provision()
	if failed:return
	duel(0)
	farm_day(7)
	duel(1)
	farm_day(13)
	maintain()
	visit("gate",g.CAVE_MOUTH,"layer")
	duel(3)
	visit("exit",Vector2(0,-2),"layer")
	farm_day(19)
	duel(2)
	visit("tower",g.TOWER,"victory")
	farm_day(25)
	check(g.s.done.has("year") and observed.size()==4,"four seasons")
	check(raids_seen>0,"wolf packs")
	print("Calendar stats weather ",conditions," seasons ",observed," wolf alerts ",raids_seen," ticks ",ticks)


func maintain():
	if failed:return
	travel(Vector2(-3.94,-10.94),1.73)
	for i in 3:check(g.trade(22),"sell surplus vegetables")
	check(g.trade(8),"buy gear")
	travel(g.LANDING)
	harvest("fir")
	craft("board",2)
	travel(g.LANDING)
	if failed:return
	var rack=build_near("whetstone",g.s.pos)
	if failed:return
	check(g.manage(rack,"sharpen"),"restore sword")
	print("Repaired sword to ",g.s.gear.hand.get("dur",0)," at ",g.s.pos)
