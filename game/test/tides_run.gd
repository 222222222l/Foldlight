extends "res://test/ui_run.gd"
func run():
	app.test_mode=true
	root.add_child(app)
	g=app.game
	ui=app.ui
	stage=app.stage
	ui.cfg.keys.clear()
	ui.cfg.quality=2
	ui.new_game.seed=2026
	app.begin(0,2,ui.new_game)
	g.s.pos=g.TOWER+Vector2.DOWN*1.92
	stage.invalidate()
	await wait_frames(10)
	await press(KEY_J)
	await button("book_tab:6")
	await button("destination:4")
	verify(ui.far_pos==4,"select sea adventure")
	await shot("tide_letter")
	await button("depart:4")
	await wait_frames(12)
	verify(g.at_sea() and g.traveling() and ui.screen=="play" and not g.afloat(),"home quay")
	verify(stage.floor_mat.get_shader_parameter("ocean"),"render island shader")
	await shot("quay")
	await press(KEY_M)
	verify(ui.map_marker.size()==6,"maritime map")
	await shot("seamap")
	await button("map_to:0")
	await button("travel_pin")
	verify(g.following_marker,"route to first wharf")
	for i in 140:
		if g.afloat() or not g.following_marker:break
		g.tick(.043)
	await wait_frames(22)
	verify(stage.rigging.hull.visible and g.afloat(),"deploy paper hull")
	for j in 14:g.tick(.05)
	await wait_frames(7)
	await shot("sailing")
	g.cancel_travel()
	await wait_frames(4)
	if g.s.voyage.hull<99.99:
		var n=g.count("log")
		await button("mend")
		verify(g.s.voyage.hull>=99.99 and n-g.count("log")==1,"mend button")
	await press(KEY_V)
	await wait_frames(25)
	verify(stage.rigging.wing.visible,"flying kite")
	await shot("kite")
	await press(KEY_J)
	await button("book_tab:6")
	await shot("tide_route")
	await press(KEY_ESCAPE)
	await press(KEY_F5)
	var before=g.s.voyage.hull
	app.continue_game(2)
	verify(g.at_sea() and g.s.voyage.hull==before,"load ocean save")
	for i in 80:
		if stage.rigging.hull.visible:break
		await process_frame
	g.s.pos=Vector2(-12,12)
	g.s.time=g.day_len*.38
	g.s.zoom=.86
	g.s.angle=.33
	g.s.cooldowns.tailwind=0.
	g.s.weather=0
	g.s.voyage.next_wave=g.s.time+80.
	g.s.weather_until=g.s.time+220.
	g.s.face=Vector2.LEFT
	g.inspect_air()
	stage.invalidate()
	ui.messages_reset()
	ui.hud_hidden=true
	app.set_process(false)
	for i in 41:
		g.tick(.02,Vector2.LEFT)
		stage.draw_frame(.02)
		await process_frame
	await shot("sail_side")
	g.s.pos=Vector2(-15,11)
	stage.invalidate()
	for i in 41:
		g.tick(.02,Vector2.UP)
		stage.draw_frame(.02)
		await process_frame
	await shot("sail_away")
	g.s.pos=Vector2(-16,8.1)
	stage.invalidate()
	for i in 41:
		g.tick(.02,Vector2.DOWN)
		stage.draw_frame(.02)
		await process_frame
	await shot("sail_close")
	app.set_process(true)
	g.s.pos=g.BAY+Vector2(-2.9,2.52)
	g.s.zoom=.93
	g.s.angle=-.16
	g.s.face=Vector2.RIGHT
	g.s.voyage.next_wave=g.s.time+80
	stage.invalidate()
	ui.hud_hidden=false
	for i in 67:
		g.tick(.036)
		await process_frame
	verify(g.boss_close!=0 and stage.beasts.has(g.s.voyage.guard),"octopus active")
	await shot("kraken")
	g.s.pos=Vector2(.1,22.83)
	g.s.time=g.day_len*.85
	g.s.light=true
	g.s.face=Vector2.UP
	stage.invalidate()
	ui.hud_hidden=true
	await wait_frames(26)
	await shot("sea_night")
	verify(not stage.rigging.hull.visible,"pack ship on shore")
	ui.hud_hidden=false
	await press(KEY_J)
	await button("book_tab:6")
	await button("retreat")
	ui.protect_confirm=0.
	await button("accept")
	if ui.screen=="report":await button("homeward")
	await wait_frames(7)
	verify(not g.traveling() and not g.at_sea() and not stage.rigging.hull.visible,"old valley")
	verify(not stage.floor_mat.get_shader_parameter("ocean"),"restore meadow")
	print("ISLANDS UI ",steps," failed ",failed)
	quit(int(failed))
