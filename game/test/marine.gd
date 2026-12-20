extends SceneTree
## Invariant checks for free movement between islands, repair, and voyage isolation.
const Sim=preload("res://core/simulation.gd")
const Stores=preload("res://core/saves.gd")
var g=Sim.new()
var storage=Stores.new("user://checks/mariner/")
var checks=0
var errors=0
var who=0
func test(v:bool,msg:String):
	checks+=1
	if not v:
		print("CHECK FAILED | ",who," ",msg)
		errors+=1
func try_deck(i:int):
	who=i
	var seed_num=2026+301*i
	g.setup(i,seed_num,i%3)
	g.s.pos=g.TOWER+Vector2.DOWN*1.7
	var packed=g.s.bag.duplicate(true)
	var gear=g.s.gear.duplicate(true)
	var old_phase=g.s.time
	test(g.depart(g.TIDE_CHAPTER),"enter tide route")
	test(g.at_sea() and not g.afloat() and not g.s.level and g.region(g.s.pos)==7,"dry port")
	test(g.s.mode==i%3 and g.equip_id("light")!="" and g.tool_id("axe")!="" and g.tool_id("rod")!="","provisions")
	test(not g.repair_vessel() and g.count("log")>=2,"full health costs nothing")
	for row in g.PASSAGES:
		test(g.wet_land(row[2])>3.,"mission on dry land")
	for p in g.TIDE_FISH:
		test(g.wet_land(p)<0,"fish in sea "+str(p))
	for p in g.SEA_CARGO:
		test(g.wet_land(p)<0,"box at sea "+str(p))
	for k in g.world.mobs.values():
		if k.k in ["crab"]:test(g.wet_land(k.p)>0.,"beach crab")
	g.s.pos=g.SEA_CARGO[0]+Vector2.DOWN*2.
	test(g.afloat() and g.walkable(g.s.pos),"ship deployed")
	var down=g.sea_wind()
	test(g.sea_speed(down)>g.sea_speed(-down),"wind matters")
	test(g.sea_speed(down)>7.5 if i==7 else g.sea_speed(down)<7.5,"boatman faster")
	g.placement="fire"
	test(g.place_reason(g.s.pos+Vector2.DOWN*2.)!="","no fire at sea")
	g.cancel_place()
	g.walk_to(g.s.pos+Vector2.LEFT*2.3)
	test(g.aim_point!=g.NO_POINT and not g.route.is_empty(),"click in water")
	for j in 35:g.tick(.04)
	test(g.s.voyage.hull<100. and g.s.voyage.sailed>0.,"boat wear")
	g.wear_hull(125.)
	var speed=g.sea_speed(g.sea_wind())
	test(speed>2. and speed<5. and g.s.voyage.hull==0.,"can drift after wreck")
	var wood=g.count("log")
	test(g.repair_vessel() and g.count("log")==wood-1 and g.s.voyage.hull==42.,"spend one repair")
	var current=g.s.voyage
	test(storage.save(1,g,true),"save tide slot")
	var copy=storage.load_slot(1)
	test(not copy.is_empty() and copy.voyage.hull==42. and copy.voyage.valley.seed==seed_num,"voyage retained")
	if copy.is_empty():return
	g.load_state(copy)
	test(g.at_sea() and g.afloat() and g.s.voyage.guard==current.guard,"still afloat")
	g.s.time=g.s.voyage.due-.04
	g.tick(.06)
	test(g.s.voyage.outcome<0 and not g.s.ended,"timeout safe")
	test(g.return_valley(),"come back")
	test(not g.at_sea() and not g.afloat() and g.s.time==old_phase and g.s.seed==seed_num and g.s.bag==packed and g.s.gear==gear,"restore seed supplies")
	g.s.pos=g.LANDING
	g.walk_to(Vector2(6.,g.river(6.)))
	test(g.route.is_empty(),"ordinary water remains blocked")
func _init():
	for i in g.book.CAST.size():try_deck(i)
	print("TIDE CHECKS ",checks," errors=",errors)
	quit(int(errors>0))
