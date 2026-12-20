extends SceneTree
## Exercise repeated returns to identical scenes in one actual rendering process.
## Deliberately run the same heroes and seeds in the same order in both passes.
const Main=preload("res://main.gd")
var app=Main.new()
var g
var ui
var records=[]
var errors=0
var checks=0
var shown=0
func _init():call_deferred("run")
func expect(ok:bool,detail:String):
	checks+=1
	if not ok:
		errors+=1
		print("CHECK FAILED | ",detail," at cycle ",records.size()+1)
func frames(n:int):
	for i in n:
		shown+=1
		await process_frame
func watch(i:int):
	var row={
		"cycle":i+1,"frames":shown,
		"nodes":get_node_count(),
		"orphans":int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"objects":int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"resources":int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
		"static_mb":snappedf(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.,.01),
		"graphics_mb":snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,.01)
	}
	if i>=12:
		var before=records[i-12]
		# Allow bounded UI effects, audio crossfades and shader/font caches.
		expect(row.orphans<=before.orphans,"orphan count")
		expect(row.nodes<=before.nodes+48,"node growth")
		expect(row.resources<=before.resources+130,"resource growth")
		expect(row.static_mb<=before.static_mb+32.,"static memory growth")
		expect(row.graphics_mb<=before.graphics_mb+80.,"GPU memory growth")
	records.append(row)
	print("SOAK_SAMPLE ",JSON.stringify(row))
func run():
	app.test_mode=true
	root.add_child(app)
	app.set_process_input(false)
	g=app.game
	ui=app.ui
	ui.cfg.keys.clear()
	ui.cfg.quality=1
	ui.cfg.shake=0.
	app.apply_options()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var start=Time.get_ticks_usec()
	await frames(95)
	for i in 24:
		var hero=i%12
		var slot=i%3+1
		var world_seed=2026+hero*139
		ui.new_game.seed=world_seed
		ui.new_game.first=hero%4
		ui.new_game.raids=false
		app.begin(hero,slot,ui.new_game)
		g.walk_to(Vector2(0,-8.1))
		await frames(91)
		expect(app.playing and g.s.hero==hero and not g.traveling() and g.s.seed==world_seed,"new valley")
		for page in ["profile","map","play"]:
			ui.go(page)
			await frames(20)
		g.step_layer(1,Vector2.ZERO)
		if not g.s.light:g.toggle_light()
		await frames(52)
		expect(not g.s.light or g.lamp_lit(),"light requires fuel and equipment")
		expect(g.s.level==1 and app.save_now("soak"),"cave save")
		app.continue_game(slot)
		await frames(40)
		expect(g.s.level==1 and g.s.hero==hero,"cave reload")
		g.step_layer(0,Vector2.ZERO)
		g.s.pos=g.TOWER+Vector2.DOWN*1.72
		app.stage.invalidate()
		await frames(35)
		expect(g.depart(g.TIDE_CHAPTER),"take a boat")
		await frames(35)
		g.s.pos=Vector2(-14,12)
		g.s.weather=hero%6
		g.s.weather_until=g.s.time+150.
		g.s.voyage.next_wave=g.s.time+120.
		g.s.voyage.sailing=true
		app.stage.invalidate()
		await frames(61)
		expect(g.afloat() and app.stage.rigging.hull.visible,"draw ship")
		expect(app.save_now("soak"),"sea save")
		var hull=g.s.voyage.hull
		app.continue_game(slot)
		await frames(32)
		expect(g.at_sea() and is_equal_approx(g.s.voyage.hull,hull),"resume sea")
		ui.go("map")
		await frames(18)
		ui.go("play")
		expect(g.return_valley(),"back to town")
		await frames(47)
		expect(not g.traveling() and g.s.seed==world_seed and g.s.hero==hero and not app.stage.rigging.hull.visible,"unchanged home")
		app.to_cover()
		await frames(86)
		expect(ui.screen=="cover" and not app.playing and g.s.hero==0,"cover")
		watch(i)
	var elapsed=(Time.get_ticks_usec()-start)*.000001
	var file=FileAccess.open("res://../work/soak.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"device":RenderingServer.get_video_adapter_name(),"frames":shown,"seconds":snappedf(elapsed,.01),"errors":errors,"checks":checks,"samples":records},"\t"))
	file.close()
	print("SOAK cycles=",records.size()," frames=",shown," checks=",checks," errors=",errors)
	app.soundscape.shutdown()
	await create_timer(.32).timeout
	quit(int(errors>0))
