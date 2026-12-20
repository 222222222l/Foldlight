extends SceneTree
## Deterministic fixtures exercise every crafting plan and each production machine.
const Sim=preload("res://core/simulation.gd")
var g=Sim.new()
var count:=0
var failed:=false
const CENTER=Vector2(0,19)
const SPOT=Vector2(0,21.16)
var current=""
func test(ok:bool,what:String):
	count+=1
	if not ok:
		push_error(current+" :: "+what)
		failed=true
func reset():
	g.s.bag=g.empty_bin(32)
	for k in g.Book.HOLDS:g.s.gear[k]={}
	g.s.pos=CENTER
	g.cancel_place()
	for o in g.around(CENTER,7.0):g.erase_fixed(o)
func prep(what:Dictionary):
	g.s.bag=g.empty_bin(32)
	g.give_set(what)
func station(k:String):
	var t=g.add_fixed(k,CENTER+Vector2.LEFT*2.4)
	if k=="fire":t.fuel=200.0
	return t
func build(k:String):
	var p=g.book.recipes[k]
	if p.station!="":station(p.station)
	g.give_set(p.cost)
	if not g.craft(k):return {}
	if not g.put_down(SPOT):return {}
	return g.obj(g.s.uid)
func _init():
	g.setup(0,2026)
	g.s.autoequip=false
	all_plans()
	agriculture()
	machines()
	food()
	var discovered=g.s.dishes.size()
	shrines()
	print("HOMESTEAD ",count," recipes=",g.book.recipes.size()," combo_meals=",discovered," failed=",failed)
	quit(1 if failed else 0)
func all_plans():
	var cat_count=[]
	cat_count.resize(g.Book.CATEGORIES.size())
	cat_count.fill(0)
	for k in g.book.recipes:
		current=k
		reset()
		var plan=g.book.recipes[k]
		cat_count[plan.cat]+=1
		test(not g.craft(k),"no materials")
		prep(plan.cost)
		if plan.station!="":
			test(not g.craft(k) and g.affords(plan.cost),"requires station")
			station(plan.station)
		test(g.craft(k),"can craft")
		if plan.build:
			test(not g.put_down(CENTER) and g.affords(plan.cost),"bad spot is free")
			g.cancel_place()
			test(g.craft(k) and g.put_down(SPOT),"can place")
			var o=g.obj(g.s.uid)
			test(o.get("k","")==k and o.built and g.world.managed.has(o.id),"persistent site")
			g.site_status(o)
			g.site_options(o)
			g.give("hammer")
			test(g.manage(o.id,"remove") and g.obj(o.id).is_empty(),"dismantle")
		else:
			test(g.count(k)==plan.qty,"quantity")
			for mat in plan.cost:test(g.count(mat)==0,"exact price "+mat)
	for n in cat_count:test(n<=16,"no hidden recipes")
	print("Plans per category ",cat_count)

func agriculture():
	current="crops"
	for field in ["farm","glass"]:
		for crop in g.Almanac.CROP:
			reset()
			var o=build(field)
			g.add_fixed("scarecrow",CENTER+Vector2.RIGHT*2.0)
			prep({"seed":1,"rot":2,"water":3})
			var cmd={"corn":"plantcorn","veg":"seed","pumpkin":"plantpumpkin"}[crop]
			test(g.manage(o.id,cmd),"plant "+crop)
			test(not g.manage(o.id,"collect"),"no raw crops")
			var ready=o.finish
			test(g.manage(o.id,"irrigate") and o.finish<ready,"water")
			if o.finish>g.s.time:test(g.manage(o.id,"feed"),"fertilize")
			g.s.time=maxf(o.finish,g.s.time)
			test(g.manage(o.id,"collect"),"harvest")
			test(g.count(crop)==(7 if field=="glass" else 5),"harvest volume")
			test(g.count("seed")==2 and not g.manage(o.id,"collect"),"replant")
	reset()
	var crop=build("farm")
	g.give("seed")
	g.manage(crop.id,"seed")
	var old=crop.finish
	g.s.weather=1
	g.manage_sites(6)
	test(crop.finish<old,"rainfall")
	g.s.weather=0

func machines():
	for kind in ["mill","aviary","coop","apiary"]:
		current=kind
		reset()
		var o=build(kind)
		prep({"corn":1,"seed":2})
		if kind!="apiary":test(g.manage(o.id,"workshop"),"load")
		test(not g.manage(o.id,"production"),"not ready yet")
		g.s.time=o.finish+.01
		var product=o.work
		test(g.manage(o.id,"production") and g.count(product)==3,"retrieve")
		test(not g.manage(o.id,"production"),"no duplicate")
	current="farm tools"
	reset()
	var barrel=build("barrel")
	g.s.weather=1
	g.manage_sites(36.0)
	test(barrel.stored==2,"rainwater")
	prep({"ice":1})
	test(g.manage(barrel.id,"melt"),"melt")
	test(g.manage(barrel.id,"production") and g.count("water")==4,"transfer water")
	reset()
	var rod=build("rodpole")
	g.s.weather=3
	g.s.storm=0
	g.manage_sites(1.0)
	test(rod.stored>0 and g.dangers.is_empty(),"grounded")
	test(g.manage(rod.id,"production") and g.count("shard")==1,"energy")
	g.s.weather=0
	reset()
	var door=build("door")
	test(not g.walkable(door.p),"closed")
	test(g.manage(door.id,"toggle") and g.walkable(door.p),"open")
	g.s.pos=door.p
	test(not g.manage(door.id,"toggle") and door.open,"no trapping a player")
	g.s.pos=CENTER
	test(g.manage(door.id,"toggle") and not g.walkable(door.p),"close again")
	reset()
	var wall=build("masonry")
	wall.hp-=100
	g.give("stone")
	test(g.manage(wall.id,"fix") and wall.hp==270,"reinforce")
	reset()
	var home=build("homehut")
	g.inspect_air()
	test(g.shelter and g.near_fire and g.s.home==home.p,"home effect")
	g.s.time=g.day_len*(g.day()-.32)
	test(g.manage(home.id,"sleep") and g.hour()<.2,"sleep")
	reset()
	var water=build("fountain")
	prep({"shard":2})
	test(g.manage(water.id,"calm") and g.s.glow>0,"glow")
	test(not g.manage(water.id,"calm") and g.count("shard")==1,"limit")
	reset()
	var r=build("whetstone")
	prep({"sword":1,"flint":2})
	g.equip(g.find_item("sword"))
	g.damage_gear("hand",100)
	test(g.manage(r.id,"sharpen") and g.s.gear.hand.dur==110,"sharpen")
	reset()
	var post=build("postbox")
	test(g.manage(post.id,"job") and g.do_job(1),"mail")
	reset()
	build("shadecloth")
	g.inspect_air()
	test(g.shelter and g.air_temp<=25,"protective shade")

func food():
	reset()
	current="four ingredient pot"
	var pot=build("pot")
	var bad=["salt","salt","salt","salt"]
	test(not g.pot_cook(pot.id,bad),"need supplies")
	prep({"salt":6})
	test(not g.pot_cook(pot.id,["salt","salt","salt"]) and g.count("salt")==6,"need four")
	test(not g.pot_cook(pot.id,["shard","salt","salt","salt"]),"invalid")
	test(g.pot_cook(pot.id,bad) and g.has("sludge"),"failed dish")
	for d in g.Almanac.DISHES:
		var chosen=[]
		for k in d[1]:
			for n in d[1][k]:chosen.append(k)
		while chosen.size()<4:chosen.append("bread")
		prep(g.ingredients(chosen))
		test(g.recipe_for(chosen)==d[0],"non-conflicting pattern "+d[0])
		test(g.pot_cook(pot.id,chosen) and g.has(d[0]),"cook "+d[0])
		test(g.s.dishes.has(d[0]),"discovery")
		test(g.use_item(g.find_item(d[0])),"can eat "+d[0])
	test(g.s.dishes.size()==16 and g.s.done.has("table"),"collection")
	prep({"salt":15,"axe":23})
	test(not g.pot_cook(pot.id,bad) and g.count("salt")==15,"full pack")
	test(not g.pot_cook(999,bad),"missing station")

func shrines():
	current="shrine calendar"
	for first in range(4):
		g.setup(0,71,1,1,1,first)
		for i in 4:
			test(g.season_open(i)==(g.Book.FESTIVAL[i]==first),"first season "+str(i))
		for p in range(4):
			g.s.time=g.day_len*(g.season_len*p+.12)
			var ready=0
			for i in 4:
				if g.season_open(i):ready+=1
			test(ready==p+1,"no relocking")
	g.setup(0,2026)
	for i in range(1,4):
		if i==3:g.step_layer(1,Vector2.ZERO)
		var o=g.closest_kind(["shrine"],g.SHRINES[i],2)
		g.s.pos=g.nearest_free(o.p+Vector2.RIGHT*1.6)
		test(not g.manage(o.id,"summon") and o.state==0,"locked")
		prep(g.Book.TRIBUTE[i])
		test(g.manage(o.id,"summon") and o.state==1,"early opening")
		test(not g.affords(g.Book.TRIBUTE[i]) and not g.manage(o.id,"summon"),"one payment")
		g.hit_mob(g.obj(o.mob_id),1000,g.s.pos)
		test(o.state==2 and g.has(g.Book.RELICS[i]),"relic "+str(i))
