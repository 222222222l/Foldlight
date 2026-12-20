extends SceneTree
## Complete all letters from one normal new game. No direct state changes.
const Game=preload("res://core/simulation.gd")
const Storage=preload("res://core/saves.gd")
var g=Game.new()
var savefile=Storage.new("user://checks/journeys/")
var bad=false
var passes=0
var alerts={}
var seed_num=2026
var frames=0
func check(condition:bool,why:String)->bool:
	if bad:return false
	if not condition:
		bad=true
		push_error("VOYAGE CHECK | "+why+" at "+str(g.s.pos)+" "+str(g.message_log.slice(0,3)))
		return false
	passes+=1
	return true
func step(fight:=false):
	if bad or (g.traveling() and g.s.voyage.outcome!=0):return
	g.tick(.05,Vector2.ZERO,false,fight)
	frames+=1
	if g.s.hp<g.hero[2]-28 and g.s.hp>0 and g.has("salve"):g.use_item(g.find_item("salve"))
	if g.s.food<52 and g.has("bread"):g.use_item(g.find_item("bread"))
func settle_target():
	for j in 645:
		if bad or g.target_id==0:break
		step()
func get_target(id:int):
	if not check(not g.obj(id).is_empty(),"known target "+str(id)):return
	var o=g.obj(id)
	for a in 3:
		if bad or g.s.pos.distance_to(o.p)<=g.reach(o):break
		g.interact("use",o.id)
		settle_target()
	check(g.s.pos.distance_to(o.p)<g.reach(o)+.14,"reached "+g.display_name(o))
func loot(id:String):
	var target=g.closest_kind([id],g.s.pos,14.)
	if not check(not target.is_empty(),"find "+id):return
	var n=g.s.stats.harvest
	g.interact("use",target.id)
	settle_target()
	check(g.s.stats.harvest>n,"gather "+id)
func save_resume():
	if not check(savefile.save(1,g),"save mid-letter"):return
	var loaded=savefile.load_slot(1)
	if not check(not loaded.is_empty(),"read stored letter"):return
	g.load_state(loaded)
	check(g.traveling() and g.s.voyage.valley.seed==seed_num,"valley preserved")
func woodland():
	loot("grass")
	loot("fir")
	loot("tree")
	if not check(g.count("log")>=6 and g.count("grass")>=3,"woodland materials"):return
	var todo=g.s.voyage.targets.duplicate()
	for id in todo:
		get_target(id)
		if not check(g.manage(id,"kindle"),"light beacon"):return
		check(not g.manage(id,"kindle"),"no duplicate fuel")
		if id==todo[0]:save_resume()
func winter():
	for id in g.s.voyage.targets.duplicate():
		if bad:return
		g.interact("use",id)
		settle_target()
		if not check(g.obj(id).joined,"sheep called"):return
		if g.following()==1:save_resume()
	var pen=g.s.voyage.tower
	get_target(pen)
	for j in 180:
		if g.s.voyage.outcome!=0 or bad:break
		step()
	check(g.s.voyage.delivered.size()==3,"all sheep home")
func feast():
	var ids=g.s.voyage.targets
	for j in 2:
		get_target(ids[2+j])
		check(g.manage(ids[2+j],"plantcorn" if j==0 else "plantpumpkin"),"sow")
		check(g.manage(ids[2+j],"irrigate"),"water")
		check(g.manage(ids[2+j],"collect"),"pick crop")
	get_target(ids[1])
	for food in [["corn","milk","herb","herb"],["pumpkin","milk","herb","herb"],["berry","berry","honey","apple"]]:
		check(g.pot_cook(ids[1],food),"cook "+str(food))
	save_resume()
	get_target(ids[0])
	for k in g.SOUP_MENU:
		check(g.manage(ids[0],"serve_"+k),"deliver "+k)
func watch():
	var i=0
	while not bad and g.s.voyage.outcome==0 and i<3400:
		i+=1
		step(true)
		if i%30==0:
			var tower=g.obj(g.s.voyage.tower)
			if tower.hp<=190 and g.s.pos.distance_to(tower.p)<4.4 and g.count("log")>=2:g.manage(tower.id,"reinforce")
		if i==1120:save_resume()
	check(g.s.voyage.wave==4 and g.s.voyage.outcome>0,"withstand waves")

func _init():
	if OS.get_cmdline_user_args().size()>0:seed_num=int(OS.get_cmdline_user_args()[0])
	g.setup(0,seed_num)
	check(not g.depart(0),"must walk to tower")
	var tower=g.closest_kind(["tower"],g.TOWER,1.)
	get_target(tower.id)
	for chapter in g.LETTERS.size():
		if bad:break
		var old_time=g.s.time
		var old_seed=g.s.seed
		var old_pos=g.s.pos
		var old_food=g.s.food
		if not check(g.depart(chapter),"depart "+str(chapter)):break
		check(not g.depart(chapter),"no nested travel")
		check(g.guide_targets().size()>=1 and g.next_goal()[3]=="far","objective and pin")
		print("LETTER ",chapter," opened ",g.s.seed," at ",g.s.pos)
		match chapter:
			0:woodland()
			1:winter()
			2:feast()
			3:watch()
			4:tides()
		if not check(g.s.voyage.outcome==1,"completed letter "+str(chapter)):break
		print("LETTER ",chapter," won in ",g.s.voyage.spent," seconds. hp=",g.s.hp," harvest=",g.s.stats.harvest," kills=",g.s.stats.kills," builds=",g.s.stats.build)
		save_resume()
		check(g.return_valley(),"return after clear")
		check(not g.traveling() and g.s.seed==old_seed and g.s.pos==old_pos and g.s.time==old_time and g.s.food==old_food,"untouched valley "+str(chapter))
		check(g.s.journeys.size()==chapter+1 and g.s.journeys[chapter].wins==1,"first clear")
		for key in g.LETTERS[chapter][9]:check(g.count(key)>=g.LETTERS[chapter][9][key],"earned "+key)
	if not bad:
		check(g.depart(0) and g.return_valley() and g.s.journeys.size()==g.LETTERS.size(),"abandon, preserve progress")
		var axes=g.count("goldaxe")
		if g.depart(0):
			woodland()
			check(g.return_valley() and g.s.journeys[0].wins==2 and g.count("goldaxe")==axes,"replay, no duplicate gifts")
	print("JOURNEYS seed=",seed_num," passes=",passes," ticks=",frames," failed=",bad)
	quit(int(bad))

func sail_to(p:Vector2):
	if bad:return
	g.s.pins[0]=p
	for attempt in 3:
		if g.s.pos.distance_to(p)<=3.4:return
		if not check(g.walk_marker(),"map route to "+str(p)):return
		for i in 610:
			if bad:break
			step()
			if not g.following_marker:break
	check(g.s.pos.distance_to(p)<3.4,"reach pin "+str(p))

func tides():
	if not check(g.at_sea(),"coast"):return
	var trip=g.s.voyage
	check(not g.manage(trip.tower,"landfall"),"early return blocked")
	var box=g.closest_kind(["flotsam"],g.SEA_CARGO[0],1.)
	g.interact("use",box.id)
	settle_target()
	if not check(g.afloat() and g.count("log")>=5 and g.has("grass"),"cast off and salvage"):return
	check(g.s.voyage.sailed>0 and g.s.voyage.hull<100,"wake and wear")
	check(g.craft("rope"),"twist rope")
	save_resume()
	if bad:return
	trip=g.s.voyage
	check(g.at_sea() and g.afloat() and g.repair_vessel() and g.s.voyage.hull>99.,"repair after save")
	get_target(trip.targets[0])
	check(not g.afloat() and g.manage(trip.targets[0],"post_sea"),"wood and line delivered")
	check(not g.manage(trip.targets[0],"post_sea"),"no duplicate delivery")
	for i in [4,5]:
		sail_to(g.TIDE_FISH[i])
		if bad:return
		var shoal=g.closest_kind(["fishspot"],g.TIDE_FISH[i],.3)
		# A wave can interrupt the cast, without using up the fishing spot.
		var before=g.count("fish")
		for attempt in 3:
			g.interact("use",shoal.id)
			settle_target()
			for j in 100:
				if g.fishing.is_empty() or g.fishing.get("bite",false):break
				step()
			if g.fishing.get("bite",false):g.interact()
			if g.count("fish")>before:break
			if not check(shoal.ready<=g.s.time,"aborted cast kept fish"):return
		if not check(g.count("fish")>before,"land a fish"):return
	get_target(trip.targets[1])
	check(g.manage(trip.targets[1],"post_sea"),"fresh catch")
	var boss=g.obj(trip.guard)
	sail_to(boss.p)
	for j in 780:
		if bad or trip.defeated:break
		if g.target_id==0:g.interact("attack",boss.id)
		step(true)
	check(trip.defeated,"tide king")
	get_target(trip.targets[2])
	check(g.manage(trip.targets[2],"post_sea"),"third letter")
	check(trip.delivered.size()==3 and trip.outcome==0 and g.s.pins[0]==g.HARBOR,"wait for handover")
	save_resume()
	get_target(g.s.voyage.tower)
	check(g.manage(g.s.voyage.tower,"landfall"),"home port")
