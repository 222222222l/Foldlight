extends SceneTree
const Sim=preload("res://core/simulation.gd")
const Store=preload("res://core/saves.gd")
var g=Sim.new()
var c=0
var failed=false
var screen=""
var target=0
func event(s:String,id:int):
	screen=s
	target=id
func check(ok:bool,txt:String):
	c+=1
	if not ok:
		push_error("COMMUNITY FAILED "+txt)
		failed=true
func _init():
	g.setup(1,2026)
	g.panel.connect(event)
	var residents=[]
	var creatures=[]
	for layer in [0,1]:
		g.step_layer(layer,Vector2.ZERO)
		for m in g.world.mobs.values():
			if m.k!="folk":
				if not creatures.has(m.k):creatures.append(m.k)
				continue
			residents.append(m.folk)
			var row=g.Almanac.FOLK[m.folk]
			g.s.pos=g.nearest_free(m.p)
			g.s.bag=g.empty_bin(32)
			g.interact("attack",m.id)
			check(screen=="talk" and target==m.id and not g.dangerous(m),row[0]+" say hello")
			var old=m.hp
			g.hit_mob(m,1000,g.s.pos)
			check(m.hp==old and g.world.mobs.has(m.id),"cannot hunt residents")
			var b=g.bond(m.folk)
			check(b.count==1 and not g.offer(m.id),"no free gifts")
			g.give(row[3],2)
			check(g.offer(m.id) and b.count==2 and g.count(row[3])==1,"gift")
			check(not g.offer(m.id) and b.count==2 and g.count(row[3])==1,"one per day")
			if m.folk<8:
				var j=g.book.jobs[m.folk]
				check(g.do_job(m.folk),"accept")
				g.give_set(j[3])
				check(g.do_job(m.folk) and g.affords(j[4]),"deliver")
				check(not g.do_job(m.folk),"once per quest")
			else:
				g.s.time+=g.day_len
				check(g.offer(m.id),"return visit")
			check(b.count==3 and g.offer(m.id) and b.paid and g.affords(row[4]),"return gifts")
			check(not g.offer(m.id),"one reward per person")
	check(residents.size()==12,"all residents")
	var st=Store.new("user://checks/residents/")
	check(st.save(1,g),"write")
	g.load_state(st.load_slot(1))
	for i in 12:check(g.bond(i).paid and g.bond(i).met,"trust saved")
	check(g.s.jobs.size()==8,"all commissions")
	for m in g.world.mobs.values():
		if m.k=="folk":check(not g.offer(m.id),"no rollback")
	g.step_layer(0,Vector2.ZERO)
	for k in ["cow","squirrel","cat","butterfly","goose","robin","owl","peacock"]:
		g.s.bag=g.empty_bin(32)
		g.give_set({"grass":2,"seed":2,"meat":2,"apple":2})
		var m=g.spawn_mob(k,g.s.pos+Vector2.RIGHT)
		g.interact("use",m.id)
		check(m.ready>g.s.time,k+" interaction")
		if k=="cow":check(g.count("milk")==2,"milk")
		if k=="squirrel":check(g.count("nut")==3,"nuts")
		if k=="goose":check(g.count("egg")==1 and g.count("feather")==1,"bird's nest")
		if k in ["owl","robin","peacock"]:check(g.count("feather")>=2,"plume")
		var bag=g.s.bag.duplicate(true)
		g.interact("use",m.id)
		check(g.s.bag==bag,"no double harvest")
	print("COMMUNITY checks=",c," residents=",residents.size()," resident rewards=",g.s.bonds.size()," types encountered=",creatures.size()," failed=",failed)
	quit(1 if failed else 0)
