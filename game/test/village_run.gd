extends "res://test/ui_run.gd"
func run():
	app.test_mode=true
	root.add_child(app)
	await wait_frames(10)
	g=app.game
	ui=app.ui
	stage=app.stage
	ui.new_game.seed=2026
	app.begin(0,1,ui.new_game)
	g.s.pos=Vector2(-3.26,-8.48)
	g.s.face=Vector2.UP
	g.s.time=g.day_len*.31
	g.give("grass",4)
	stage.invalidate()
	await wait_frames(11)
	await shot("village")
	var old={}
	for m in g.world.mobs.values():
		if m.k=="folk" and m.folk==0:old=m
	var tip=stage.project(old.p,.84)
	print("Looking for ",old.id," point ",tip," points to ",stage.hit_test(tip))
	await mouse(tip)
	for i in 200:
		if ui.screen=="talk":break
		g.tick(.04)
	await wait_frames()
	verify(ui.screen=="talk","click on shepherd")
	if ui.screen=="talk":
		await shot("talk")
		await button("present")
		verify(g.bond(0).count==2,"present")
		await button("visiting_jobs")
		verify(ui.screen=="job" and ui.subpage==0,"job detail")
		await shot("jobs")
		await button("do_job:0")
		await press(KEY_ESCAPE)
		verify(ui.screen=="talk" and g.s.jobs.get(0,0)==1,"return to conversation")
		await press(KEY_ESCAPE)
		verify(ui.screen=="play","return to game")
	else:ui.go("play")
	await press(KEY_J)
	await button("book_tab:1")
	await shot("mission")
	await press(KEY_ESCAPE)
	g.s.pos=g.nearest_free(g.SHRINES[1]+Vector2.DOWN*1.47)
	g.s.angle=-.35
	stage.invalidate()
	await wait_frames(16)
	g.interact("use",g.closest_kind(["shrine"],g.s.pos,3).id)
	await wait_frames()
	await shot("offering")
	await button("manage:summon")
	verify(ui.screen=="site" and not g.boss_close,"refuse unpaid offering")
	await button("manage:ritual")
	verify(ui.screen=="guide" and ui.book_tab==1,"shrine explanation")
	await press(KEY_ESCAPE)
	await wait_frames()
	app.to_cover()
	ui.go("setup")
	await wait_frames(5)
	await shot("setup")
	await button("set:seasonal:0")
	verify(not ui.new_game.seasonal,"free challenge option")
	print("VILLAGE UI ",steps," failed ",failed)
	quit(1 if failed else 0)
