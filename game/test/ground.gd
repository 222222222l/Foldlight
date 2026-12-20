extends SceneTree
## Count individual units, tools and freshness across merges, partial pickups and storage.
const Model=preload("res://core/simulation.gd")
const Saves=preload("res://core/saves.gd")
var g=Model.new()
var disk=Saves.new("user://checks/ground/")
var checks=0
var errors=0
var p=Vector2(0,1)
func test(ok:bool,note:String):
	checks+=1
	if not ok:
		errors+=1
		print("CHECK FAILED | ",note)

func empty():
	g.setup(0,2026)
	g.s.bag=g.empty_bin(32)
	for o in g.around(p,5.):g.erase_fixed(o)
	g.s.pos=p

func spawn(id:String,n:int,delta:=Vector2.ZERO)->Dictionary:
	return g.add_fixed("drop",p+delta,{"item":g.new_item(id,n),"h":.48,"born":g.s.time})

func total()->Dictionary:
	var result={}
	var contents=g.s.bag.duplicate()
	for o in g.world.objects.values():
		if o.k=="drop":contents.append(o.item)
		elif o.has("bin"):contents.append_array(o.bin)
	for it in contents:
		if it.is_empty():continue
		result[it.id]=result.get(it.id,0)+it.n
	return result

func _init():
	empty()
	var a=spawn("seed",19)
	var b=spawn("seed",35,Vector2(.21,.14))
	var c=spawn("seed",41,Vector2(1.9,0.))
	var initial=total()
	test(g.merge_ground()==1 and total()==initial,"preserve amounts when grouping")
	test(g.nearby_drops().size()==1 and a.item.n==54 and c.item.n==41,"reach and spacing")
	test(g.obj(b.id).is_empty() and not g.around(p,2.).has(b) and not g.world.managed.has(b.id),"remove all old indices")
	test(g.merge_ground()==0 and total()==initial,"stable second pass")
	test(not g.pick_from_bag(b.id) and not g.pick_from_bag(c.id),"stale and remote IDs")
	test(g.pick_from_bag(a.id,true) and a.item.n==53 and g.count("seed")==1,"pick one")
	test(g.pick_from_bag(a.id) and a.item.n==13 and g.count("seed")==41,"pick a single bag stack")
	test(g.gather_ground()==13 and total()==initial and g.nearby_drops().is_empty(),"gather remaining nearby items")
	test(g.gather_ground()==0 and g.obj(c.id).item.n==41,"remote pile left alone")
	empty()
	var f=spawn("berry",7)
	f.item.fresh=3.
	var ripe=spawn("berry",3)
	var axe=spawn("axe",1)
	axe.item.dur=2
	var next_axe=spawn("axe",1)
	var key=g.book.RELICS[0]
	spawn(key,1)
	spawn(key,1)
	test(g.merge_ground()==0 and g.nearby_drops().size()==6,"perishables, equipment and keys are not grouped")
	test(f.item.fresh==3. and ripe.item.fresh>3. and axe.item.dur==2 and next_axe.item.dur>2,"freshness and durability unchanged")
	var r=spawn("twig",3)
	spawn("twig",4)
	g.target_id=r.id
	test(g.merge_ground()==0 and r.item.n==3,"do not take away a clicked target")
	g.cancel_travel()
	test(g.merge_ground()==1 and r.item.n==7,"merge after cancellation")
	var left=spawn("log",3,Vector2(-.58,0))
	var right=spawn("log",4,Vector2(.58,0))
	var wall=g.add_fixed("wall",p,{"built":true})
	test(g.merge_ground()==0 and left.item.n==3 and right.item.n==4,"fence blocks merging")
	g.erase_fixed(wall)
	test(g.merge_ground()==1 and left.item.n==7,"clear line after dismantling fence")
	empty()
	a=spawn("rot",9998)
	b=spawn("rot",42)
	test(g.merge_ground()==0 and a.item.n==9999 and b.item.n==41,"limit large pile and preserve overflow")
	test(disk.save(2,g,true),"save large pile")
	g.load_state(disk.load_slot(2))
	test(total().rot==10040 and g.nearby_drops().size()==2,"load large piles")
	empty()
	g.give("twig",g.size_bag()*40-2)
	var extra=spawn("twig",6)
	spawn("log",2)
	initial=total()
	test(g.gather_ground()==2 and extra.item.n==4 and total()==initial,"partial pickup limited by capacity")
	test(g.gather_ground()==0 and total()==initial,"no room for any more")
	empty()
	var chest=g.add_fixed("chest",p+Vector2(1,0),{"built":true,"bin":g.empty_bin(16)})
	chest.bin[1]=g.new_item("flint",14)
	chest.bin[2]=g.new_item("axe")
	chest.bin[3]=g.new_item(key)
	g.give_set({"flint":56,"axe":1,"log":5,key:1})
	initial=total()
	test(g.store_matching(chest.id)==56 and g.count("flint")==0 and total()==initial,"move all matching ordinary materials")
	test(g.has("axe") and g.has(key) and g.count("log")==5,"keep tools, keys and unmatched items")
	test(g.store_matching(chest.id)==0 and total()==initial,"no matches")
	chest.bin=g.empty_bin(16)
	for i in 16:chest.bin[i]=g.new_item("log",40)
	chest.bin[4].n=38
	initial=total()
	test(g.store_matching(chest.id)==2 and g.count("log")==3 and total()==initial,"storage space limit")
	var grave=g.add_fixed("grave",p+Vector2(1,0),{"bin":[g.new_item("log")]})
	test(g.store_matching(grave.id)==0 and g.count("log")==3,"grave is read only")
	var far=g.add_fixed("chest",p+Vector2(7,0),{"bin":[g.new_item("log")]})
	test(g.store_matching(far.id)==0 and g.count("log")==3,"out-of-reach chest")
	var ice=g.add_fixed("fridge",p+Vector2(0,1),{"bin":[g.new_item("berry",7)]})
	g.give("berry",3)
	ice.bin[0].fresh=30.
	var combined=g.s.bag[g.find_item("berry")].fresh*3+210
	test(g.store_matching(ice.id)==3 and absf(ice.bin[0].fresh*10-combined)<.001,"preserve weighted freshness in icebox")
	empty()
	for i in 450:
		spawn(["rot","twig","seed","hide","fang","berry"][i%6],1+i%12,Vector2.from_angle(i*2.4)*(i%39)*.056)
	initial=total()
	test(g.merge_ground()>300 and total()==initial,"densely littered garden")
	for i in 20:
		var now=total()
		g.merge_ground()
		if i%4==0:
			test(disk.save(1,g),"save cycle "+str(i))
			g.load_state(disk.load_slot(1))
		test(total()==now,"all unit counts on cycle "+str(i))
		for o in g.nearby_drops():
			test(o.item.n>0 and o.item.n<=9999 and g.obj(o.id)==o,"no stale or empty piles")
	print("GROUND checks=",checks," errors=",errors)
	quit(int(errors>0))
