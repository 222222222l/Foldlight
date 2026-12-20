extends SceneTree
## Native game frame samples. Fully rendered, no fixed timestep and no movie capture.
const Main=preload("res://main.gd")
var app=Main.new()
var g
var config
var s
var results=[]
var errors=0
var nframes=205
func _init():call_deferred("run")
func checkpoint(label:String,units:String,value:float):
	var v=snappedf(value,.01)
	print("METRIC ",label," ",v," ",units)
	results.append({label:v,"unit":units})
func render_case(label:String,position:Vector2,h:float,weather:=0,walk:=false,angle:=-.29):
	g.s.pos=g.nearest_free(position)
	g.s.time=g.day_len*h
	g.s.angle=angle
	g.s.weather=weather
	g.s.weather_until=g.s.time+1500.0
	g.s.storm=g.s.time+1500.0
	g.s.light=g.night() or g.s.level==1
	g.inspect_air()
	g.cancel_travel()
	s.invalidate()
	for i in 28:await process_frame
	var start=Time.get_ticks_usec()
	var last=start
	var timings=[]
	var commands=0.0
	var frame_cpu=[]
	for j in nframes:
		if walk:
			if j==0:g.walk_to(Vector2(0,-7.0))
			if j==105:g.s.angle+=PI*.25
		await process_frame
		var now=Time.get_ticks_usec()
		var ms=(now-last)*.001
		last=now
		commands+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		timings.append(ms)
		frame_cpu.append(Performance.get_monitor(Performance.TIME_PROCESS)*1000.)
	var fps=nframes*1e6/(last-start)
	timings.sort()
	var stats={"scene":label,"frames":nframes,"fps":snappedf(fps,.1),"median_ms":snappedf(timings[nframes>>1],.01),"p95_ms":snappedf(timings[floori(nframes*.95)],.01),"p99_ms":snappedf(timings[floori(nframes*.99)],.01),"max_ms":snappedf(timings[-1],.01),"draw_calls":roundi(commands/nframes),"nodes":int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),"gpu_mb":roundi(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.)}
	print("RENDER ",stats)
	results.append(stats)
func run():
	app.test_mode=true
	root.add_child(app)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var gpu=RenderingServer.get_video_adapter_name()
	var screen=DisplayServer.window_get_size()
	print("BENCHMARK renderer=",gpu," resolution=",screen)
	for i in 90:await process_frame
	g=app.game
	s=app.stage
	config=app.storage.prefs
	config.quality=1
	app.apply_options()
	var begin=Time.get_ticks_usec()
	app.begin(0,3,app.ui.new_game)
	checkpoint("new_and_save","ms",(Time.get_ticks_usec()-begin)*.001)
	await render_case("village",Vector2(0,-10),.27)
	await render_case("bridge_walk",Vector2(0,3.2),.38,0,true)
	await render_case("rain",Vector2(-12,-14),.55,1)
	await render_case("night",Vector2(0,-7),.89)
	await render_case("snow",Vector2(31,-35),.28,2)
	await render_case("desert",Vector2(12,53),.45,4)
	g.step_layer(1,Vector2.ZERO)
	await render_case("caves",Vector2(0,0),.6)
	g.step_layer(0,Vector2.ZERO)
	for rank in [0,2]:
		config.quality=rank
		app.apply_options()
		await render_case("village_quality_"+str(rank),Vector2(0,-10),.27)
	for i in 3:
		var real=Time.get_ticks_usec()
		var ok=app.save_now("test")
		if not ok:errors+=1
		checkpoint("write_slot_"+str(i),"ms",(Time.get_ticks_usec()-real)*.001)
	var now=Time.get_ticks_usec()
	app.continue_game(3)
	checkpoint("read_slot","ms",(Time.get_ticks_usec()-now)*.001)
	for i in 12:await process_frame
	app.ui.go("map")
	var started=Time.get_ticks_usec()
	app.ui.refresh_chart()
	checkpoint("map_first","ms",(Time.get_ticks_usec()-started)*.001)
	started=Time.get_ticks_usec()
	app.ui.refresh_chart()
	checkpoint("map_repeat","ms",(Time.get_ticks_usec()-started)*.001)
	app.ui.chart_key=""
	started=Time.get_ticks_usec()
	app.ui.refresh_chart()
	checkpoint("map_from_scratch","ms",(Time.get_ticks_usec()-started)*.001)
	await RenderingServer.frame_post_draw
	for n in [0,1,2]:
		app.ui.chart_layer=n
		app.ui.run_action("map_to:4")
		if g.s.pins[0]!=g.SHRINES[1]:errors+=1
		for j in 4:await process_frame
	for dest in [Vector2(-7,-10),Vector2(15,-12),Vector2(-7,2),Vector2(20,8)]:
		started=Time.get_ticks_usec()
		var route=g.path_to(Vector2(0,.83),g.nearest_free(dest))
		checkpoint("path_"+str(dest)+"_"+str(route.size()),"ms",(Time.get_ticks_usec()-started)*.001)
	app.ui.go("play")
	g.s.pos=g.TOWER+Vector2.DOWN*1.6
	if not g.depart(4):errors+=1
	config.quality=1
	app.apply_options()
	await render_case("sea_lane",Vector2(-14,10),.4)
	await render_case("port",Vector2(0,24),.83)
	# Reproduce effects left in the sea coordinate space during the return.
	g.flash.emit("hit",g.s.pos,"4")
	g.flash.emit("wave",g.s.pos,"")
	if s.fx_air.is_empty() or app.ui.floating.is_empty():errors+=1
	if not g.return_valley():errors+=1
	if not s.fx_air.is_empty() or not app.ui.floating.is_empty():errors+=1
	for i in 31:await process_frame
	var file=FileAccess.open("res://../work/benchmark.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"device":gpu,"size":str(screen),"samples":results},"\t"))
	file.close()
	print("RENDER CHECK failures=",errors)
	app.soundscape.shutdown()
	await create_timer(.28).timeout
	quit(errors)
