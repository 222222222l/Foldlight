extends "res://test/ui_run.gd"
## Prepared camp fixture for product screenshots and mixed UI acceptance checks.
var hub=Vector2(0,16.0)
func prop(k:String,x:float,z:float,turn:=0)->Dictionary:
	var o=g.add_fixed(k,hub+Vector2(x,z),{"built":true,"hp":100,"turn":turn,"finish":0.0,"work":"","uses":12,"burn":0.0})
	if k in g.FIRES:o.fuel=150.0
	if k in g.CONTAINERS:o.bin=g.empty_bin(16)
	if k=="barrel" or k=="rodpole":o.stored=2.0
	if k=="door":o.open=false
	if k=="farm":
		o.finish=g.s.time-1
		o.work="corn"
	return o
func layout():
	g.s.pos=hub
	g.s.angle=.24
	g.s.time=g.day_len*.39
	for o in g.around(hub,7.77):g.erase_fixed(o)
	prop("homehut",-3.74,-3.41)
	prop("glass",4.17,-3.25)
	prop("mill",1.28,-5.63)
	prop("coop",6.46,-2.4)
	prop("barrel",-1.44,-2.84)
	prop("bench",-3.65,-.61)
	prop("chest",-5.32,-.61)
	prop("apiary",5.73,-.28)
	prop("farm",2.41,-.57)
	prop("scarecrow",3.71,.82)
	prop("fire",.81,1.37)
	prop("postbox",-6.48,1.01)
	prop("lamp",.03,-2.87)
	prop("lamp",-4.68,2.78)
	prop("rack",-5.71,2.21)
	prop("door",0.0,4.62)
	for i in [1,2,3,4,5]:
		prop("wall",i*1.09+.24,4.62)
		prop("wall",-i*1.09-.24,4.62)
	g.s.home=hub+Vector2(-3.74,-3.41)
	stage.invalidate()
	return prop("pot",-1.55,.37)
func run():
	app.test_mode=true
	root.add_child(app)
	await wait_frames(9)
	g=app.game
	stage=app.stage
	ui=app.ui
	app.begin(4,2,ui.new_game)
	var pot=layout()
	g.give_set({"herb":3,"wool":2,"berry":4,"milk":4,"flour":3,"pumpkin":4,"corn":4,"egg":2,"apple":4,"honey":5,"ice":6})
	g.mark("gather")
	g.mark("camp")
	g.s.recipe_book.bench=true
	ui.messages_reset()
	ui.hint_clock=45
	await wait_frames(15)
	await shot("farm")
	await mouse(stage.project(pot.p,.69))
	verify(ui.screen=="site" and ui.target==pot.id,"click pot")
	await button("manage:kitchen")
	verify(ui.screen=="kitchen","flexible cooking")
	for k in ["milk","corn","egg","honey"]:await button("ingredient:"+k)
	verify(g.recipe_for(ui.pot_items)=="chowder","prepared correct recipe")
	await shot("kitchen")
	await button("unpot:3")
	verify(ui.pot_items.size()==3,"remove before cooking")
	await button("ingredient:honey")
	await button("cook")
	verify(g.has("chowder") and g.s.dishes.has("chowder"),"dinner")
	await button("repeat_pot")
	verify(ui.pot_items.size()==4,"reuse notes")
	await shot("cooked")
	await button("empty_pot")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await press(KEY_C)
	await button("cat:6")
	await button("recipe:homehut")
	await shot("home_recipes")
	verify(ui.selection=="homehut","home tab")
	await press(KEY_ESCAPE)
	await press(KEY_J)
	await button("book_tab:4")
	await shot("badges")
	await press(KEY_ESCAPE)
	g.s.time=g.day_len*.79
	ui.messages_reset()
	await wait_frames(15)
	await press(KEY_H)
	await shot("farm_night")
	await press(KEY_H)
	g.s.pos=g.nearest_free(g.SHRINES[0]+Vector2(1.3,1.4))
	g.s.time=g.day_len*.43
	stage.invalidate()
	g.give("sword")
	g.equip(g.find_item("sword"))
	g.s.face=Vector2.UP
	await wait_frames(12)
	var o=g.closest_kind(["shrine"],g.s.pos,3)
	g.interact("use",o.id)
	await wait_frames(4)
	await button("manage:summon")
	verify(ui.screen=="play" and g.world.mobs.has(o.mob_id),"summon guardian")
	for i in 75:
		g.tick(.043)
		if not g.dangers.is_empty():break
	await wait_frames(4)
	await shot("stag")
	print("KITCHEN UI ",steps," failed ",failed)
	quit(1 if failed else 0)
