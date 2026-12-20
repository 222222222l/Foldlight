extends "res://test/ui_run.gd"
const HUB=Vector2(-5,17)
var barn:Dictionary
func build(k:String,p:Vector2):
	g.give_set(g.book.recipes[k].cost)
	verify(g.craft(k) and g.put_down(p),"place "+k)
	return g.obj(g.s.uid)
func run():
	app.test_mode=true
	root.add_child(app)
	await wait_frames(9)
	g=app.game
	stage=app.stage
	ui=app.ui
	ui.new_game.seed=2026
	app.begin(2,2,ui.new_game)
	g.s.pos=HUB
	g.s.angle=.22
	g.s.time=g.day_len*.35
	g.world.mobs.clear()
	for fixed in g.around(HUB,6.1):g.erase_fixed(fixed)
	g.add_fixed("bench",HUB+Vector2(-3,1.3))
	barn=build("barn",HUB+Vector2(-.6,-3.08))
	build("manger",HUB+Vector2(-3.25,-2.75))
	build("creamery",HUB+Vector2(3.51,-2.57))
	build("churn",HUB+Vector2(3.12,-.64))
	g.give_set({"brush":1,"bell":1,"fodder":40})
	g.equip(g.find_item("bell"))
	var sheep=g.spawn_mob("sheep",HUB+Vector2(1.08,.44))
	stage.invalidate()
	await wait_frames(15)
	var p=stage.project(sheep.p,sheep.h*.62)
	verify(stage.hit_test(p)==sheep.id,"visible sheep")
	await mouse(p)
	verify(g.guided_animal().get("id",-1)==sheep.id,"lead with bell")
	await mouse(stage.project(barn.p,barn.h*.52))
	for t in 35:
		g.tick(.04)
		if ui.screen=="site":break
	await wait_frames(4)
	verify(ui.screen=="site" and ui.target==barn.id,"open barn")
	await button("manage:board")
	verify(ui.screen=="herd" and barn.stock.size()==1 and g.guided_animal().is_empty(),"board from panel")
	await button("manage:supply")
	verify(barn.feed==36,"stock up")
	for k in ["sheep","cow","cow"]:g.adopt(barn,g.spawn_mob(k,HUB+Vector2(-1,1)))
	for n in 2:
		if n==1:await button("manage:groom")
		g.s.time=g.day_len*(n+1.31)
		g.on_dawn(true)
		await wait_frames(4)
	ui.messages_reset()
	verify(g.flock_mates(barn).size()==6 and barn.total_born==2,"two births")
	await shot("ranch")
	await button("manage:produce")
	verify(g.count("yarn")==1 and g.count("milk")==6 and g.count("wool")==6,"collect")
	await button("manage:c7")
	verify(ui.screen=="craft" and ui.category==7,"pasture category")
	await button("recipe:bell")
	await shot("pasture_tools")
	await press(KEY_ESCAPE)
	verify(ui.screen=="play","leave book")
	for i in 215:
		for m in g.world.mobs.values():g.animal_step(m,.04)
	ui.messages_reset()
	ui.hud_hidden=true
	await wait_frames(22)
	await shot("barn")
	for id in barn.stock:
		var m=g.obj(id)
		var visual=stage.beasts.get(id,{})
		verify(visual.get("name","")==g.appearance(m),"correct creature "+str(id))
		if not visual.is_empty():verify(visual.shape.legs.size()>=2,"jointed legs")
	ui.hud_hidden=false
	g.manage(barn.id,"herd")
	await wait_frames(3)
	await button("release:"+str(sheep.id))
	verify(ui.screen=="confirm" and sheep.has("barn"),"release confirmation")
	ui.protect_confirm=0
	await button("accept")
	verify(ui.screen=="herd" and not sheep.has("barn") and barn.stock.size()==5,"return to meadow")
	await press(KEY_ESCAPE)
	verify(ui.screen=="site","back to barn")
	await press(KEY_ESCAPE)
	var previous=barn.stock.duplicate()
	for i in 2:
		g.s.time+=g.day_len
		g.on_dawn(true)
	await wait_frames(13)
	for id in previous:
		var m=g.obj(id)
		var visual=stage.beasts.get(id,{})
		verify(m.young==0 and visual.get("name","")==g.book.mobs[m.k].icon,"adult mesh refreshed")
	verify(barn.stock.size()==6 and g.obj(barn.stock[-1]).young==2,"newborn takes open place")
	print("PASTURE UI ",steps," failed ",failed)
	quit(1 if failed else 0)
