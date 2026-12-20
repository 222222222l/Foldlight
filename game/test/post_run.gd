extends "res://test/ui_run.gd"
func run():
	app.test_mode=true
	root.add_child(app)
	await wait_frames(8)
	g=app.game
	ui=app.ui
	stage=app.stage
	app.begin(0,3,ui.new_game)
	g.s.pos=Vector2(-3.77,-9.11)
	stage.invalidate()
	await wait_frames(10)
	g.interact("use",g.closest_kind(["inn"],g.s.pos,6).id)
	await wait_frames(3)
	await button("manage:mail")
	verify(ui.screen=="guide" and ui.book_tab==5,"open mail")
	await button("letter_for:9")
	await button("take_mail:9")
	verify(g.recipient()==11 and g.s.pins[0]==g.CAVE_MOUTH,"dispatch to cave")
	await shot("post")
	await button("mail_track")
	verify(ui.screen=="map","track receiver")
	await button("map_layer:2")
	await shot("postmap")
	await press(KEY_ESCAPE)
	g.step_layer(1,Vector2(-2.5,1.8))
	await wait_frames(10)
	var recipient={}
	for m in g.world.mobs.values():
		if m.k=="folk":recipient=m
	var p=stage.project(recipient.p,.82)
	await mouse(p)
	verify(ui.screen=="talk","meet watchman")
	await button("deliver")
	verify(ui.screen=="guide" and ui.book_tab==5 and ui.post_select==9 and g.s.mail.done.has(9),"read reply")
	await shot("postreply")
	await press(KEY_ESCAPE)
	verify(ui.screen=="talk","return to watchman")
	await press(KEY_ESCAPE)
	await press(KEY_F5)
	await press(KEY_ESCAPE)
	await button("return")
	await button("badges")
	await shot("allbadges")
	await press(KEY_ESCAPE)
	await press(KEY_ENTER)
	verify(g.s.level==1 and g.s.mail.active==-1 and g.s.mail.done.has(9),"save in cave")
	print("POST UI ",steps," failed ",failed)
	quit(1 if failed else 0)
