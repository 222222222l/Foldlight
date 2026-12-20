extends SceneTree
const Sim=preload("res://core/simulation.gd")
const Store=preload("res://core/saves.gd")
var g=Sim.new()
var fs=Store.new("user://checks/mail/")
var errors=0
var count=0
func check(ok:bool,label:String):
	count+=1
	if not ok:
		errors+=1
		push_error("POST FAILURE "+label)
func _init():
	g.setup(0,71003)
	var s=g.s
	var inn=g.closest_kind(["inn"],Vector2.ZERO,17.)
	check(not g.take_mail(0),"pickup outside post office")
	check(not g.take_mail(12) and not g.take_mail(-1),"invalid request")
	g.s.pos=inn.p+Vector2.DOWN*1.8
	check(g.take_mail(2),"choose order")
	check(g.return_mail() and g.s.pins[0]==g.NO_POINT,"return")
	var recipients={}
	for i in g.Almanac.MAIL.size():
		g.step_layer(0,inn.p+Vector2.DOWN*1.8)
		g.s.bag=g.empty_bin(32)
		var row=g.Almanac.MAIL[i]
		check(g.manage(inn.id,"mail"),"open mail")
		check(g.take_mail(i),"take "+str(i))
		check(not g.take_mail(posmod(i+1,12)),"single letter")
		check(g.s.pins[0]!=g.NO_POINT,"marked address")
		check(fs.save(3,g),"save in transit")
		g.load_state(fs.load_slot(3))
		check(g.recipient()==row[1],"retained target")
		var dest=g.Almanac.FOLK[row[1]][2]
		if row[1]==11:
			check(g.s.pins[0]==g.CAVE_MOUTH and g.s.pins[1]==dest,"underground marker")
			g.step_layer(1,Vector2.ZERO)
		else:check(g.s.pins[0]==dest,"surface address")
		var to={}
		for m in g.world.mobs.values():
			if m.k!="folk":continue
			if m.folk==row[1]:to=m
			else:check(not g.deliver_mail(m.id),"no wrong delivery")
		check(not to.is_empty(),"recipient present")
		g.s.pos=g.nearest_free(to.p+Vector2.RIGHT*.35)
		g.interact("use",to.id)
		check(g.deliver_mail(to.id),"deliver")
		check(not g.deliver_mail(to.id) and not g.take_mail(i),"one reward")
		check(g.s.mail.done.has(i) and g.affords(row[5]) and g.recipient()<0,"correct reward")
		check(g.s.pins[g.s.level]==g.NO_POINT,"clear address after delivery")
		recipients[row[1]]=true
	check(g.courier() and recipients.size()==12,"full post run")
	check(fs.save(3,g),"save full set")
	g.load_state(fs.load_slot(3))
	check(g.courier() and g.s.mail.done.size()==12,"full set loaded")
	print("POST CHECKS ",count," replies=",g.s.mail.done.size()," failed=",errors)
	quit(1 if errors else 0)
