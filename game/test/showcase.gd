extends "res://test/kitchen_run.gd"
## Native Godot MovieWriter capture of the game. The time, weather, and camp
## are staged between shots. Within a shot the ordinary game simulation runs.
const FPS=30
const INTERVAL=1.0/FPS
var shade_layer:ColorRect
var play_axis=Vector2.ZERO
var protect=false
var fight=false
var cursor=Vector2(24,415)
var frame_count=0
var snapshots=true
var fast=false
var scene_id=""
func run():
	Engine.max_fps=0
	app.test_mode=true
	root.add_child(app)
	app.set_process(false)
	app.set_process_input(false)
	g=app.game
	ui=app.ui
	stage=app.stage
	ui.cfg.quality=2
	ui.cfg.tilt=.59
	ui.cfg.music=.66
	ui.cfg.fx=.71
	ui.cfg.keys.clear()
	ui.cfg.auto=true
	ui.cfg.hints=true
	ui.cfg.showfps=false
	ui.cfg.labels=true
	ui.cfg.shake=.3
	app.apply_options()
	app.soundscape.random.seed=87
	var layer=CanvasLayer.new()
	layer.layer=12
	root.add_child(layer)
	shade_layer=ColorRect.new()
	shade_layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade_layer.color=Color("101b18")
	shade_layer.size=Vector2(1600,900)
	layer.add_child(shade_layer)
	var args=OS.get_cmdline_user_args()
	fast=args.has("preview")
	ui.maps=[{},{},{}]
	if not args.has("part2"):await title_take()
	if not args.has("sample"):
		if not args.has("part2"):
			await camp_take()
			await village_take()
			await climates()
		if not args.has("part1"):
			await new_day()
			await cooking()
			await ranch_take()
			await quests()
			await sea_take()
			await battle()
			await camp_end()
	await frames(4)
	app.soundscape.shutdown()
	print("FILM END frames=",frame_count," seconds=",frame_count/float(FPS)," failed=",failed)
	quit(int(failed))
func slate(key:String):
	scene_id=key
	print("TAKE ",key," at ",frame_count," (",snappedf(frame_count/float(FPS),.01)," seconds)")
func still(key:String):
	if not snapshots:return
	await RenderingServer.frame_post_draw
	var p=ProjectSettings.globalize_path("res://../work/film_"+key+".png")
	verify(root.get_texture().get_image().save_png(p)==OK,"snapshot "+key)
func cycle():
	frame_count+=1
	if app.playing and ui.screen=="play":
		if protect:
			for hazard in g.dangers:
				if hazard.timer<.19 and hazard.p.distance_to(g.s.pos)<hazard.r+.08 and g.dodge_cd<=0:
					g.start_dodge(Vector2.DOWN)
					break
			var foe=g.obj(g.boss_close)
			if not foe.is_empty() and foe.mode=="wind" and foe.timer<.18 and g.dodge_cd<=0:g.start_dodge(g.s.pos.direction_to(foe.p).orthogonal())
			if not foe.is_empty() and g.target_id==0 and fight and g.dodge<=0:g.interact("attack",foe.id)
		g.tick(INTERVAL,play_axis,false,fight)
	elif not app.playing:
		for m in g.world.mobs.values():
			if m.p.distance_to(g.s.pos)<16 and not g.dangerous(m):g.animal_step(m,INTERVAL)
	stage.draw_frame(INTERVAL)
	app.soundscape.frame(INTERVAL,g,not app.playing,app.playing and ui.screen!="play")
	ui.frame(INTERVAL)
	ui.cursor=cursor
	stage.hovered=0
func frames(n:int):
	for j in n:
		cycle()
		if not fast or frame_count%4==0 or j==n-1:await process_frame
func fade(inward:bool,n:=10):
	for j in n:
		shade_layer.color.a=lerpf(1.,0.,smoothstep(0.,1.,float(j+1)/n)) if inward else smoothstep(0.,1.,float(j+1)/n)
		await frames(1)
func view_hero(point:Vector2,angle:float,zoom:float,hour:float,weather:=0,shown:=false):
	g.s.pos=g.nearest_free(point)
	g.s.angle=angle
	g.s.zoom=zoom
	g.s.time=hour*g.day_len
	g.s.face=Vector2(.6,1.)
	g.s.weather=weather
	g.s.weather_until=g.s.time+300
	g.s.storm=g.s.time+40
	g.s.light=g.night() and g.equip_id("light")!=""
	g.reset_transients()
	g.dangers.clear()
	g.inspect_air()
	g.explore()
	ui.go("play")
	ui.messages_reset()
	ui.hud_hidden=not shown
	ui.hint_clock=40
	play_axis=Vector2.ZERO
	stage.invalidate()
func new_day():
	ui.new_game.seed=2026
	app.begin(0,2,ui.new_game)
	ui.messages_reset()
	await frames(2)
func title_take():
	slate("cover")
	shade_layer.color.a=0.
	await frames(22)
	await frames(34)
	await still("cover")
	await frames(49)
	if OS.get_cmdline_user_args().has("sample"):
		await fade(false)
		return
	slate("cast")
	ui.go("pick")
	app.trigger("page")
	for i in [0,5,7,2,0]:
		ui.run_action("hero:"+str(i))
		await frames(25 if i!=0 else 33)
		if i==2:await still("cast")
	await fade(false,8)

func collect(k:String,at:Vector2):
	var o=g.closest_kind([k],at,2.2)
	if o.is_empty():
		verify(false,"no "+k)
		return
	var count_before=g.s.stats.harvest
	g.interact("use",o.id)
	for j in 117:
		await frames(1)
		if g.target_id==0:break
	verify(g.s.stats.harvest>count_before,"collected "+k)
	await frames(11)
func camp_take():
	slate("arrival")
	await new_day()
	ui.hint_clock=50
	await fade(true)
	await frames(34)
	await still("arrival")
	await collect("sticks",Vector2(-1.62,.18))
	await collect("flint",Vector2(1.47,.06))
	await frames(14)
	slate("handcraft")
	ui.open_crafting("axe")
	app.trigger("page")
	await frames(31)
	await still("craft")
	ui.run_action("make:axe")
	await frames(19)
	ui.go("play")
	verify(g.equip_id("hand")=="axe","crafted and equipped")
	await collect("grass",Vector2(2.67,1.99))
	await collect("tree",Vector2(4.45,-1.04))
	await frames(14)
	ui.open_crafting("fire")
	app.trigger("page")
	await frames(29)
	ui.run_action("make:fire")
	verify(g.placement=="fire","prepare fire")
	var at=g.s.pos+Vector2(-1.36,1.78)
	for i in 24:
		if g.place_reason(at)=="":break
		at=g.s.pos+Vector2.from_angle(TAU*i/24.)*2.3
	for i in 18:
		cursor=stage.project(at)
		await frames(1)
	verify(g.put_down(at),"set down")
	cursor=Vector2(24,415)
	await frames(30)
	await still("build")
	slate("talents")
	ui.messages_reset()
	ui.go("profile")
	await frames(38)
	await still("talents")
	ui.run_action("learn:1")
	verify(g.talent_perk(1),"select night lantern")
	await frames(28)
	ui.go("play")
	verify(g.cast_talent(),"use traveler's kite")
	await frames(26)
	await fade(false,7)
	slate("dusk")
	g.s.time=g.day_len*.811
	g.s.weather_until=900
	g.s.face=g.s.pos.direction_to(at)
	g.s.angle+=.24
	ui.hud_hidden=true
	ui.messages_reset()
	g.s.zoom=.79
	g.inspect_air()
	stage.invalidate()
	await fade(true,8)
	await frames(39)
	await still("fire")
	await frames(28)
	await fade(false,7)
func village_take():
	slate("bridge")
	await new_day()
	view_hero(Vector2(0,1.72),-.24,.852,.285)
	g.s.face=Vector2.UP
	await fade(true,9)
	await frames(17)
	for i in 62:
		if g.s.pos.y > -8.85:play_axis=Vector2.UP
		else:play_axis=Vector2.ZERO
		g.s.angle+=.0041
		await frames(1)
		if i==29:await still("crossing")
	play_axis=Vector2.ZERO
	verify(g.s.pos.y< -7.14,"crossed bridge")
	await frames(14)
	await still("bridge")
	g.walk_to(Vector2(-3.68,-9.12))
	await frames(37)
	await still("inn")
	await frames(9)
	slate("post")
	var inn=g.closest_kind(["inn"],g.s.pos,4.4)
	if not inn.is_empty():
		g.manage(inn.id,"mail")
		ui.run_action("letter_for:9")
		await frames(27)
		ui.run_action("take_mail:9")
		await frames(20)
		await still("post")
		await frames(14)
		ui.run_action("mail_track")
		ui.run_action("map_layer:2")
		await frames(26)
		await still("chart")
		await frames(22)
	verify(g.recipient()==11,"cave letter")
	await fade(false,9)
func climates():
	slate("blossom")
	await new_day()
	g.s.first=2
	view_hero(Vector2(23.5,-12.81),.32,.90,.36,1)
	g.walk_to(Vector2(12,-13))
	await fade(true)
	await frames(38)
	await still("blossom")
	await frames(38)
	await fade(false,10)
	slate("desert")
	g.s.first=3
	view_hero(Vector2(8.2,60.7),-.19,.91,.44,0)
	g.walk_to(Vector2(19.2,57.05))
	await fade(true,9)
	await frames(47)
	await still("desert")
	await frames(21)
	await fade(false,10)
	slate("snow")
	g.s.first=1
	view_hero(Vector2(26.14,-32.27),-.27,.84,.81,2)
	g.walk_to(Vector2(36.85,-35.59))
	await fade(true,12)
	await frames(40)
	await still("snow")
	await frames(34)
	await fade(false,10)
	slate("underworld")
	g.s.first=2
	g.step_layer(1,Vector2.ZERO)
	view_hero(Vector2(0,1.12),.16,.88,.22)
	g.s.light=true
	g.walk_to(Vector2(6.92,-6.36))
	await fade(true,9)
	await frames(30)
	await still("crystal")
	await frames(26)
	slate("directions")
	ui.tab_guide(1)
	cursor=Vector2(1279,647)
	await frames(50)
	await still("trailbook")
	await frames(24)
	ui.run_action("shrine_pin:3")
	verify(ui.screen=="map" and g.s.pins[1]==g.SHRINES[3],"pin the night shrine")
	cursor=Vector2(26,415)
	await frames(37)
	await still("trailmap")
	await frames(21)
	await fade(false,8)

func cooking():
	slate("settlement")
	var pot=layout()
	g.give_set({"herb":3,"berry":4,"milk":4,"flour":3,"pumpkin":4,"corn":4,"egg":2,"apple":4,"honey":5,"ice":6})
	g.mark("gather")
	g.mark("camp")
	g.s.recipe_book.bench=true
	view_hero(hub+Vector2(2.4,2.8),.29,.95,.354)
	g.walk_to(hub)
	await fade(true,12)
	for i in 47:
		g.s.angle-=.0046
		await frames(1)
	await still("homestead")
	await frames(22)
	slate("pot")
	verify(g.manage(pot.id,"kitchen"),"kitchen")
	await frames(17)
	for ingredient in ["corn","milk","egg","herb"]:
		ui.run_action("ingredient:"+ingredient)
		await frames(10)
	await still("cook")
	ui.run_action("cook")
	await frames(27)
	verify(g.has("chowder"),"cooked corn and milk")
	await still("dinner")
	await frames(28)
	await fade(false,8)
func pasture_build(k:String,p:Vector2)->Dictionary:
	g.give_set(g.book.recipes[k].cost)
	verify(g.craft(k) and g.put_down(p),"place "+k)
	return g.obj(g.s.uid)
func ranch_take():
	slate("pasture")
	await new_day()
	var point=Vector2(-5,17)
	g.s.raids=false
	g.world.mobs.clear()
	for fixed in g.around(point,6.1):g.erase_fixed(fixed)
	view_hero(point,.29,.799,.35)
	g.add_fixed("bench",point+Vector2(-3,1.3))
	var barn=pasture_build("barn",point+Vector2(-.6,-3.08))
	pasture_build("manger",point+Vector2(-3.25,-2.75))
	pasture_build("creamery",point+Vector2(3.51,-2.57))
	pasture_build("churn",point+Vector2(3.12,-.64))
	g.give_set({"bell":1,"brush":1})
	g.equip(g.find_item("bell"))
	for k in ["sheep","sheep","cow","cow"]:
		g.adopt(barn,g.spawn_mob(k,point+Vector2(-1,1)))
	barn.feed=36
	for day_index in 2:
		if day_index==1:verify(g.manage(barn.id,"groom"),"brush flock")
		g.s.time+=g.day_len
		g.pasture_morning()
	verify(barn.total_born==2 and g.flock_mates(barn).size()==6,"two births")
	g.s.weather_until=g.s.time+300
	g.s.pos=point+Vector2(-.24,2.65)
	g.s.face=Vector2.UP
	for i in 178:
		for m in g.world.mobs.values():g.animal_step(m,.04)
	stage.invalidate()
	ui.messages_reset()
	await fade(true,11)
	for i in 86:
		g.s.angle-=.0046
		if i==24:g.walk_to(point+Vector2(-.08,-.48))
		if i==53:await still("pasture")
		await frames(1)
	slate("ranch")
	ui.hud_hidden=false
	verify(g.manage(barn.id,"herd") and ui.screen=="herd","open ranch")
	await frames(26)
	await still("ranch")
	await frames(32)
	ui.run_action("manage:produce")
	verify(g.count("milk")==6 and g.count("yarn")==1,"milk and yarn")
	await frames(19)
	slate("gather")
	ui.go("bag")
	for id in ["milk","yarn","wool"]:
		verify(g.discard(g.find_item(id),true),"set produce down "+id)
	ui.messages_reset()
	ui.run_action("floor")
	verify(ui.floor_open and g.nearby_drops().size()>=3,"show nearby produce")
	await frames(41)
	await still("collection")
	ui.run_action("floor_all")
	await frames(21)
	verify(g.count("milk")==6 and g.count("yarn")==1,"all produce retrieved")
	ui.run_action("floor")
	await frames(14)
	await fade(false,9)
func quests():
	slate("snowbound")
	await new_day()
	view_hero(g.TOWER+Vector2(.46,1.7),0.,.97,.36,0,true)
	ui.tab_guide(6)
	ui.far_pos=1
	await fade(true)
	await frames(49)
	await still("journeys")
	ui.run_action("depart:1")
	var sheep=g.obj(g.s.voyage.targets[2])
	g.s.pos=g.nearest_free(sheep.p+Vector2(2.7,1.7))
	stage.invalidate()
	ui.messages_reset()
	g.interact("use",sheep.id)
	await frames(28)
	verify(sheep.joined,"rescued sheep")
	ui.hud_hidden=true
	g.s.zoom=.81
	g.walk_to(g.s.voyage.base+Vector2(0,1.6))
	await frames(38)
	await still("flock")
	await frames(59)
	await fade(false)
	slate("night_watch")
	await new_day()
	g.s.pos=g.TOWER+Vector2(.5,1.7)
	g.depart(3)
	for i in 324:g.tick(INTERVAL)
	ui.messages_reset()
	stage.invalidate()
	fight=true
	await fade(true,8)
	await frames(26)
	await still("watch")
	await frames(59)
	fight=false
	await fade(false,8)

func sea_take():
	slate("tide")
	await new_day()
	g.s.pos=g.TOWER+Vector2.DOWN*1.75
	verify(g.depart(4),"sail")
	view_hero(Vector2(-11.2,13),.29,.86,.36)
	g.s.voyage.sailing=true
	g.s.voyage.next_wave=g.s.time+50.
	g.s.face=Vector2.LEFT
	play_axis=Vector2.LEFT
	await frames(12)
	await fade(true,9)
	for i in 76:
		g.s.angle-=.002
		await frames(1)
		if i==2:
			verify(g.afloat() and stage.rigging.hull.visible,"ship has deployed")
			await still("sailing")
		if i==61:await still("coasting")
	await fade(false,9)
	slate("kraken")
	view_hero(g.BAY+Vector2(-3.6,2.68),-.24,.918,.36,0,true)
	g.s.face=Vector2.RIGHT
	g.s.voyage.next_wave=g.s.time+50.
	ui.saved_at=-80
	await fade(true,10)
	await frames(21)
	await still("shoreline")
	await frames(12)
	fight=true
	await frames(22)
	await still("kraken")
	await frames(36)
	fight=false
	await fade(false,8)

func battle():
	slate("guardian")
	await new_day()
	view_hero(g.SHRINES[0]+Vector2(1.3,1.4),-.29,.887,.36,0,true)
	g.give_set({"sword":1,"armor":1,"salve":5,"roast":3,"berry":4,"honey":4})
	g.equip(g.find_item("sword"),true)
	g.equip(g.find_item("armor"),true)
	g.s.face=Vector2.UP
	g.s.done.gather=1
	g.s.done.camp=1
	g.s.recipe_book.bench=true
	ui.messages_reset()
	var shrine=g.closest_kind(["shrine"],g.s.pos,3.1)
	verify(not shrine.is_empty() and g.manage(shrine.id,"summon"),"woke guardian")
	ui.saved_at=-80
	protect=true
	await fade(true,10)
	await frames(76)
	await still("warning")
	fight=true
	var captured=false
	for i in 355:
		await frames(1)
		if not captured and g.s.stats.kills<1 and g.swing>.17 and i>62:
			await still("duel")
			captured=true
		if not g.world.mobs.has(shrine.mob_id):break
	fight=false
	protect=false
	verify(g.s.bosses.has("stag"),"guardian cleared")
	await frames(37)
	await still("seal")
	await frames(19)
	await fade(false)
func camp_end():
	slate("home")
	await new_day()
	layout()
	view_hero(hub+Vector2(.0,2.45),-.14,.964,.854)
	g.s.face=Vector2.UP
	g.s.light=true
	g.walk_to(hub)
	await fade(true,15)
	for j in 124:
		g.s.angle+=.00194
		g.s.zoom-=.00051
		await frames(1)
		if j==56:await still("home")
	await fade(false,22)
