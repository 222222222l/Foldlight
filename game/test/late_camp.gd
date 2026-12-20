extends SceneTree
## Visual audit of a valley that actually ran for 100 days in test/expedition.gd.
## Read only the isolated endurance fixture. Never write a game slot.
const Main=preload("res://main.gd")
const Storage=preload("res://core/saves.gd")
var a=Main.new()
func _init():call_deferred("run")
func run():
	a.test_mode=true
	root.add_child(a)
	var db=Storage.new("user://checks/long_run/")
	var state=db.load_slot(1)
	if state.is_empty() or not state.won:
		push_error("First run the century test in tools/longplay.ps1.")
		quit(1)
		return
	var original={}
	var before=0
	var nearby_before=0
	for o in state.levels[0].objects.values():
		if o.k!="drop":continue
		original[o.item.id]=original.get(o.item.id,0)+o.item.n
		before+=1
		if o.p.distance_to(state.pos)<=9.:nearby_before+=1
	var g=a.game
	g.load_state(state)
	g.slot=0
	a.playing=true
	a.stamp_entry(0)
	a.ui.hud_hidden=true
	a.storage.prefs.quality=1
	a.apply_options()
	a.set_process_input(false)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var counts={}
	var all={}
	var stacks=0
	var close=0
	var farms=[]
	for o in g.world.objects.values():
		if o.k=="farm":farms.append(o)
		if o.k!="drop":continue
		stacks+=1
		all[o.item.id]=all.get(o.item.id,0)+o.item.n
		if o.p.distance_to(g.s.pos)>9.:continue
		close+=1
		var k=o.item.id
		counts[k]=counts.get(k,0)+o.item.n
	print("HEARTH day=",g.day()," stacks=",stacks," within9=",close," contents=",counts)
	print("PILE CHECK before=",before," after=",stacks," near_before=",nearby_before," near_after=",close," conserved=",original==all)
	assert(original==all and stacks<=before)
	for i in 57:await process_frame
	await RenderingServer.frame_post_draw
	var path=ProjectSettings.globalize_path("res://../work/late_camp.png")
	assert(root.get_texture().get_image().save_png(path)==OK)
	var accessible=0
	for field in farms:
		var selected=false
		for row in 7:
			for column in 9:
				var point=a.stage.project(field.p,field.h*.12)+Vector2((column-4)*7,(row-3)*5)
				if a.stage.hit_test(point)==field.id:selected=true
		if selected:accessible+=1
	print("FIELD HIT TEST ",accessible,"/",farms.size()," nearby piles=",g.nearby_drops().size())
	assert(accessible==3 and farms.size()==3)
	var start=Time.get_ticks_usec()
	var costs=[]
	var prev=start
	for i in 275:
		await process_frame
		var now=Time.get_ticks_usec()
		costs.append((now-prev)*.001)
		prev=now
	costs.sort()
	print("CAMP AUDIT day=",g.day()," frames=",costs.size()," ms_median=",costs[137]," ms_p95=",costs[261]," fps=",snappedf(275e6/(prev-start),.1)," nodes=",get_node_count())
	a.ui.go("bag")
	a.ui.run_action("floor")
	for j in 12:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../work/late_bag.png"))==OK)
	a.soundscape.shutdown()
	await create_timer(.28).timeout
	quit(0 if g.day()==101 else 1)
