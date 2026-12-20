extends "res://test/ui_run.gd"

func shift_click(pos:Vector2):
	var hover=InputEventMouseMotion.new()
	hover.position=pos
	root.push_input(hover,true)
	for down in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=pos
		e.global_position=pos
		e.button_index=MOUSE_BUTTON_LEFT
		e.shift_pressed=true
		e.pressed=down
		root.push_input(e,true)
	await wait_frames()

func run():
	app.test_mode=true
	root.add_child(app)
	await wait_frames(9)
	g=app.game
	ui=app.ui
	stage=app.stage
	ui.new_game.seed=2026
	app.begin(0,1,ui.new_game)
	g.give_set({"twig":12,"flint":5,"grass":15,"log":5})
	await wait_frames(9)
	await press(KEY_C)
	await button("recipe:arrow")
	await button("most")
	verify(ui.order_size==5,"material limit")
	await button("more")
	var total=g.s.stats.craft
	await button("make:arrow")
	verify(g.count("arrow")==0 and g.count("twig")==12 and g.s.stats.craft==total,"short batch consumes nothing")
	await button("fewer")
	await button("track:arrow")
	verify(g.tracked_recipe()=="arrow" and g.s.tracked_count==5,"track 30 arrows")
	await shot("order")
	await press(KEY_ESCAPE)
	await press(KEY_F5)
	var record=app.storage.load_slot(1)
	verify(record.get("tracked","")=="arrow" and record.tracked_count==5,"save target")
	await shot("card")
	await button("revisit:arrow")
	verify(ui.screen=="craft" and ui.selection=="arrow" and ui.order_size==5,"card opens requested item")
	await button("recipe:arrow",true)
	verify(g.count("arrow")==6 and g.s.tracked_count==4 and ui.order_size==4,"quick craft subtract one batch")
	await press(KEY_ENTER)
	verify(g.count("arrow")==30 and g.count("flint")==0 and g.tracked_recipe()=="","complete remaining batches")
	await button("cat:1")
	await button("recipe:tent")
	await button("track:tent")
	await button("part:rope")
	verify(ui.selection=="rope" and g.tracked_recipe()=="tent","component jump keeps original pin")
	await button("revisit:tent")
	verify(ui.selection=="tent" and ui.category==1,"return to parent")
	await press(KEY_ESCAPE)
	await button("revisit:tent",true)
	verify(ui.screen=="play" and g.tracked_recipe()=="","right-click cancels target")
	await press(KEY_C)
	await button("cat:1")
	await button("recipe:wall")
	await button("track:wall")
	await button("make:wall")
	verify(g.placement=="wall" and g.tracked_recipe()=="wall","plan stays until placement")
	await press(KEY_T)
	var location=g.s.pos+Vector2(0,2.8)
	for o in g.around(location,1.7):g.erase_fixed(o)
	var roots=g.add_fixed("grass",location,{"ready":g.s.time+12,"r":0.0})
	await shift_click(stage.project(location))
	verify(g.s.stats.build==1 and g.count("log")==3 and g.placement=="wall" and g.place_angle==1,"shift keeps next wall and rotation")
	verify(not g.world.objects.has(roots.id) and g.tracked_recipe()=="","harvested roots clear on build")
	await mouse(stage.project(location),true)
	verify(g.placement=="" and g.count("log")==3,"cancel repeat costs nothing")
	g.s.bag=g.empty_bin(32)
	for i in g.size_bag():g.s.bag[i]=g.new_item("axe")
	g.s.bag[0]=g.new_item("grass",10)
	verify(g.reason("rope",3)=="背包已满" and not g.craft("rope",3) and g.count("grass")==10,"full pack atomic")
	g.s.bag[0]=g.new_item("grass",9)
	verify(g.craft("rope",3) and g.count("rope")==3,"spending frees last slot")
	verify(not g.craft("axe",2) and not g.craft("rope",0) and not g.craft("rope",11),"forbid invalid amounts")
	print("ORDERS UI ",steps," failed ",failed)
	quit(1 if failed else 0)
