extends SceneTree
## The input test uses separate storage and viewport events. No production save paths.
const Main=preload("res://main.gd")
var app=Main.new()
var ui
var g
var stage
var failed:=false
var snap:=not OS.get_cmdline_user_args().has("no-shots")
var steps:=0
func _init():call_deferred("run")
func wait_frames(n:=3):
	for i in n:await process_frame
func verify(condition:bool,label:String):
	if condition:
		steps+=1
		print("PASS | ",label)
	else:
		push_error("CHECK FAILED | "+label)
		failed=true
func mouse(p:Vector2,right:=false):
	var hover=InputEventMouseMotion.new()
	hover.position=p
	hover.global_position=p
	root.push_input(hover,true)
	for pressed in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
		e.position=p
		e.global_position=p
		e.pressed=pressed
		root.push_input(e,true)
	await wait_frames(3)
func button(key:String,right:=false):
	for b in ui.clickable:
		if b[0]==key:
			await mouse(b[1].get_center(),right)
			return
	verify(false,"Missing "+key+" on "+ui.screen)
func press(key:int):
	for value in [true,false]:
		var e=InputEventKey.new()
		e.keycode=key
		e.physical_keycode=key
		e.pressed=value
		root.push_input(e,true)
	await wait_frames()
func shot(label:String):
	if not snap:return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../work/test_"+label+".png"))
func run():
	app.test_mode=true
	root.add_child(app)
	await wait_frames(8)
	g=app.game
	ui=app.ui
	stage=app.stage
	verify(ui.screen=="cover","cover")
	await shot("title")
	await button("new")
	if ui.screen=="choose":await button("choose:1")
	verify(ui.screen=="pick","new to heroes")
	await button("hero:6")
	verify(ui.hero_index==6,"choose doctor")
	await shot("pick")
	await button("hero:0")
	await button("to_world")
	verify(ui.screen=="setup","world settings")
	await button("seed")
	for c in [KEY_2,KEY_0,KEY_2,KEY_6,KEY_ENTER]:await press(c)
	verify(ui.new_game.seed==2026,"seed input")
	await button("start")
	if ui.screen=="confirm":
		ui.protect_confirm=0
		await button("accept")
	verify(ui.screen=="play" and app.playing,"enter valley")
	await wait_frames(8)
	await shot("field")
	await press(KEY_B)
	verify(ui.screen=="bag" and g.ui_lock,"bag pauses")
	var paused=g.s.time
	await shot("bag")
	await wait_frames(6)
	verify(is_equal_approx(paused,g.s.time),"timer stops while open")
	await press(KEY_ESCAPE)
	for id in ["sticks","flint"]:
		var obj=g.closest_kind([id],g.s.pos,5)
		var p=stage.project(obj.p,obj.h*0.47)
		verify(stage.hit_test(p)==obj.id,"visible target "+id)
		await mouse(p)
		for i in 120:
			g.tick(.033)
			if g.target_id==0:break
		await wait_frames()
	verify(g.has("twig") and g.has("flint"),"gather from scene")
	await press(KEY_C)
	verify(ui.screen=="craft","C opens crafting")
	await shot("craft")
	await button("recipe:axe")
	await button("make:axe")
	verify(g.equip_id("hand")=="axe","craft and equip")
	await press(KEY_ESCAPE)
	for id in ["grass","tree"]:
		var ob=g.closest_kind([id],g.s.pos,10)
		var p=stage.project(ob.p,ob.h*0.42)
		print("world target ",id," at ",p,", actual ",g.obj(stage.hit_test(p)).get("k",""))
		await mouse(p)
		for i in 150:
			g.tick(.033)
			if g.target_id==0:break
		await wait_frames(7)
	verify(g.has("log") and g.has("grass"),"chop wood")
	await press(KEY_C)
	await button("cat:1")
	await button("recipe:fire")
	await button("make:fire")
	verify(g.placement=="fire","building ghost")
	await mouse(stage.project(g.s.pos+Vector2.DOWN*1.85))
	verify(g.placement=="" and g.s.done.has("camp"),"build campfire")
	await press(KEY_R)
	await press(KEY_F5)
	var saved_time=g.s.time
	verify(not app.storage.summary(g.slot).is_empty(),"saved game metadata")
	await press(KEY_M)
	verify(ui.screen=="map","map open")
	await shot("map")
	await button("map_to:2")
	await press(KEY_M)
	verify(g.s.pins[0]==g.CAVE_MOUTH,"waypoint on map")
	g.s.time=g.day_len*.86
	await wait_frames(9)
	await shot("dusk")
	await press(KEY_J)
	await shot("guide")
	await button("book_tab:1")
	await shot("mission")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	verify(ui.screen=="pause","esc pauses")
	await button("prefs")
	await shot("prefs")
	await button("pref_tab:2")
	await shot("bind")
	await press(KEY_ESCAPE)
	await button("return")
	verify(not app.playing and ui.screen=="cover","return to menu")
	await press(KEY_ENTER)
	verify(app.playing and g.s.time>=saved_time and g.s.done.has("camp") and g.equip_id("hand")=="axe","resume same run")
	print("INPUT CHECKS ",steps," failed ",failed)
	quit(1 if failed else 0)
