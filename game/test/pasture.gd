extends SceneTree
const Sim=preload("res://core/simulation.gd")
const Storage=preload("res://core/saves.gd")
const BASE=Vector2(0,18)
var g=Sim.new()
var fs=Storage.new("user://checks/pastures/")
var count:=0
var failed:=0
var shed:Dictionary
var species:=""
func check(ok:bool,label:String):
	count+=1
	if not ok:
		failed+=1
		print("CHECK FAILED | ",species," ",label)
func tomorrow(underground:=false):
	if underground:g.step_layer(1,Vector2.ZERO)
	g.s.time=g.day()*g.day_len+1.
	g.on_dawn()
	if underground:g.step_layer(0,BASE)
func get_prop(id:String,p:Vector2):
	g.give_set(g.book.recipes[id].cost)
	check(g.craft(id) and g.put_down(p),"construct "+id)
	return g.obj(g.s.uid)
func herd(k:String)->Dictionary:
	var m=g.spawn_mob(k,g.s.pos+Vector2.LEFT*1.1)
	check(g.bell_at(m) and g.action_name(m)=="摇铃引路","target animal")
	g.interact("use",m.id)
	check(g.guided_animal()==m,"follow")
	check(g.manage(shed.id,"board") and m.barn==shed.id and g.guided_animal().is_empty(),"board")
	return m
func start():
	g.setup(0,2026)
	g.world.mobs.clear()
	for o in g.around(BASE,12.):g.erase_fixed(o)
	g.s.pos=BASE
	g.add_fixed("bench",BASE+Vector2.LEFT*3.5)
	shed=get_prop("barn",BASE+Vector2.UP*2.9)
	g.give_set({"gold":1,"twig":2,"rope":1,"brush":1,"hammer":1})
	check(g.craft("bell") and g.equip_id("hand")=="bell","bell")
func verify_species(i:int):
	var k=g.Almanac.STOCK[i]
	species=k
	start()
	var m=g.spawn_mob(k,BASE+Vector2(1.,.3))
	g.interact("use",m.id)
	check(g.guided_animal().is_empty() and g.s.gear.hand.dur==40,"no free adoption")
	g.give_set({"grass":20,"seed":10})
	check(g.craft("fodder",10) and g.count("fodder")==40,"four portions per batch")
	g.interact("use",m.id)
	check(g.count("fodder")==39 and g.s.gear.hand.dur==39 and g.guided_animal().id==m.id,"follow cost")
	g.s.pos+=Vector2(4.,.1)
	for tick in 45:g.animal_step(m,.035)
	check(m.p.distance_to(g.s.pos)<1.5,"trail")
	g.s.pos=BASE
	for tick in 50:g.animal_step(m,.035)
	g.interact("use",m.id)
	check(g.guided_animal().is_empty(),"let go")
	g.world.mobs.erase(m.id)
	var mother=herd(k)
	herd(k)
	g.hit_mob(mother,999,g.s.pos)
	check(g.world.mobs.has(mother.id),"captive protected")
	tomorrow()
	check(shed.goods.is_empty() and shed.last_fed<0,"hungry animals pause")
	check(g.manage(shed.id,"supply") and shed.feed==12,"basic silo")
	check(not g.manage(shed.id,"supply") and shed.feed==12,"full silo")
	var trough=get_prop("manger",BASE+Vector2(2.55,-1.6))
	check(g.manage(shed.id,"supply") and shed.feed==36,"extended capacity")
	check(g.manage(shed.id,"groom") and not g.manage(shed.id,"groom") and g.s.mind==g.hero[4],"daily brushing")
	tomorrow(true)
	var yield_id=g.Almanac.PRODUCE[i]
	check(g.world.mobs.size()==2 and shed.feed==34 and shed.goods[yield_id]==4,"cave recovery and brushing")
	check(shed.goods.has("yarn")==(i==0),"only sheep extra yarn")
	g.pasture_morning()
	check(shed.feed==34 and shed.goods[yield_id]==4,"no duplicate morning")
	check(fs.save(1,g,true),"save")
	g.load_state(fs.load_slot(1))
	shed=g.obj(shed.id)
	check(shed.feed==34 and shed.stock.size()==2 and g.world.mobs[mother.id].nickname==mother.nickname,"restore pasture")
	tomorrow(true)
	check(g.flock_mates(shed).size()==3 and shed.total_born==1 and shed.feed==32,"pair breeds underground")
	var child=g.world.mobs[shed.stock[-1]]
	check(child.young==2 and g.appearance(child)==g.Almanac.YOUNG_SPRITES[i],"age-specific illustration")
	check(not g.release_animal(shed.id,child.id) and not g.manage(shed.id,"remove"),"hold newborn and occupied shelter")
	check(g.manage(shed.id,"produce") and g.count(yield_id)==6 and not g.manage(shed.id,"produce"),"collect once")
	g.s.time=g.day_len*(g.day()-.3)
	check(g.sleep_until_morning(false),"sleep")
	check(child.young==1 and shed.feed==29,"sleep counts a day")
	tomorrow()
	check(child.young==0 and g.appearance(child)==g.book.mobs[k].icon and shed.stock.size()==4,"grew up")
	var births=shed.total_born
	for j in 3:tomorrow()
	check(g.season()==1 and shed.total_born==births,"winter rest")
	var adults=g.flock_mates(shed)
	for a in adults:check(g.release_animal(shed.id,a.id),"release adult")
	check(shed.stock.is_empty() and shed.feed>0,"herd empty")
	check(g.manage(shed.id,"produce") and g.manage(shed.id,"withdraw"),"recover supplies")
	check(g.manage(shed.id,"remove") and not g.world.objects.has(shed.id),"dismantle barn")
	if i==0:
		check(g.has("yarn"),"collected yarn")
		var loom=g.add_fixed("loom",BASE+Vector2.RIGHT)
		check(g.manage(loom.id,"knit") and g.count("cloth")==2,"knitting")
	check(g.obj(trough.id).k=="manger","valid trough")
func habitat():
	start()
	species="habitat"
	var enemy=g.spawn_mob("wolf",BASE+Vector2.RIGHT,{"hound":true})
	g.interact("attack",enemy.id)
	g.resolve_work()
	check(enemy.hp==g.book.mobs.wolf.hp-9 and g.s.gear.hand.dur==40,"bare hands while carrying a bell")
	g.cancel_travel()
	g.world.mobs.erase(enemy.id)
	var cow=g.spawn_mob("cow",BASE)
	var wolf=g.spawn_mob("wolf",BASE,{"hound":true})
	g.hit_mob(cow,500,BASE)
	g.hit_mob(wolf,500,BASE)
	check(g.world.migration.size()==1 and g.world.migration[0].kind=="cow","only wild population")
	for i in 5:tomorrow()
	check(g.world.mobs.is_empty(),"no instant return near player")
	g.s.pos=Vector2(41,23)
	tomorrow()
	check(g.world.migration.is_empty() and g.world.mobs.size()==1 and g.world.mobs.values()[0].k=="cow","habitat recovers")
	tomorrow()
	check(g.world.mobs.size()==1,"recovery capped")
func _init():
	for i in 4:verify_species(i)
	habitat()
	print("PASTURE CHECKS ",count," errors=",failed)
	quit(1 if failed else 0)
