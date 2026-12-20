extends "res://test/ui_run.gd"
## Exercise the on-screen help through real window inputs. Fixtures skip the farming.
func fit_hint():
	var h=g.next_goal()
	verify(ui.measure(h[0],19,2)<254 and ui.measure(app.convert_guide(h[1]),15)<254,"fits "+h[0])

func has_hit(id:String)->bool:
	for hit in ui.clickable:
		if hit[0]==id:return true
	return false

func run():
	app.test_mode=true
	root.add_child(app)
	g=app.game
	stage=app.stage
	ui=app.ui
	await wait_frames(8)
	ui.cfg.keys.clear()
	ui.cfg.hints=true
	ui.new_game.seed=2026
	ui.new_game.first=0
	ui.new_game.raids=false
	ui.new_game.seasonal=true
	app.begin(0,2,ui.new_game)
	g.s.pins[1]=Vector2(9,-4)
	await wait_frames(6)
	await press(KEY_J)
	await button("book_tab:1")
	verify(ui.screen=="guide" and ui.book_tab==1,"mission book")
	for i in 4:verify(has_hit("shrine_pin:"+str(i)),"pin button "+str(i))
	await shot("directions_guide")
	await button("shrine_pin:3")
	verify(ui.screen=="map" and g.s.pins[0]==g.CAVE_MOUTH,"map to first gate")
	verify(g.s.pins[1]==Vector2(9,-4),"underground custom marker preserved")
	await shot("directions_chart")
	await press(KEY_ESCAPE)
	g.s.pos=Vector2(33,-29)
	await press(KEY_J)
	await button("book_tab:1")
	await button("shrine_pin:3")
	verify(ui.screen=="map" and g.s.pins[0]==g.CAVE_NORTH,"choose northern entrance from snow")
	await press(KEY_ESCAPE)
	g.step_layer(1,Vector2.ZERO)
	g.s.return=g.CAVE_NORTH+Vector2(0,1.8)
	await wait_frames(8)
	fit_hint()
	verify(g.s.pins[1]==Vector2(9,-4) and has_hit("hint:nav_raven"),"no silent route changes")
	await shot("directions_early")
	await button("hint:nav_raven")
	verify(g.s.pins[1]==g.SHRINES[3] and ui.screen=="map","hint focuses shrine")
	verify(ui.MAP_RECT.has_point(ui.chart_to_view(g.s.pos)) and ui.MAP_RECT.has_point(ui.chart_to_view(g.SHRINES[3])),"both route ends visible")
	await button("travel_pin")
	verify(g.following_marker and ui.screen=="play","can walk toward shrine")
	await press(KEY_ESCAPE)
	verify(not g.following_marker and ui.screen=="play","cancel travel")
	g.give_set(g.Book.TRIBUTE[3])
	g.s.pos=g.nearest_free(g.SHRINES[3]+Vector2(1.7,0))
	g.explore()
	var altar=g.closest_kind(["shrine"],g.SHRINES[3],1.,false)
	await wait_frames(4)
	fit_hint()
	verify(g.manage(altar.id,"summon"),"offer early tribute")
	await wait_frames(5)
	fit_hint()
	var m=g.shrine_guardian(3)
	verify(not m.is_empty() and "已苏醒" in g.next_goal()[0],"fight replaces search")
	await button("hint:nav_raven")
	verify(ui.screen=="map" and g.s.pins[1]==m.p,"alive marker matches visible target")
	await shot("directions_active")
	await press(KEY_ESCAPE)
	g.hit_mob(m,2000,g.s.pos)
	await wait_frames(8)
	fit_hint()
	verify(has_hit("hint:nav_exit") and not has_hit("hint:nav_raven"),"new objective after battle")
	await shot("directions_found")
	await press(KEY_F5)
	app.continue_game(2)
	await wait_frames(10)
	verify(has_hit("hint:nav_exit"),"load still directs to exit")
	await press(KEY_J)
	await button("book_tab:1")
	verify(not has_hit("shrine_pin:3"),"no link for recovered relic")
	await button("shrine_pin:1")
	verify(g.s.pins[1]==g.CAVE_EXIT and g.s.pins[0]==g.CAVE_NORTH,"exit before an above-ground target")
	await button("unpin")
	await press(KEY_ESCAPE)
	await button("hint:nav_exit")
	verify(ui.screen=="map" and g.s.pins[1]==g.CAVE_EXIT,"pin ladder from objective")
	await shot("directions_exit")
	await button("travel_pin")
	verify(ui.screen=="play" and g.following_marker,"ladder is reachable")
	for j in 1500:
		if not g.following_marker:break
		g.player_step(.04,Vector2.ZERO,false,false)
	verify(g.s.pos.distance_to(g.CAVE_EXIT)<2.7,"arrived by the stairs")
	for i in 3:
		g.s.bosses[g.Book.BOSS[i]]=true
		g.give(g.Book.RELICS[i],1)
	await wait_frames()
	fit_hint()
	verify("已齐" in g.next_goal()[0],"all seals underground")
	var ladder=g.closest_kind(["exit"],g.CAVE_EXIT,1.,false)
	verify(g.manage(ladder.id,"layer") and not g.s.level,"return to correct gate")
	await wait_frames(8)
	fit_hint()
	await button("hint:nav_tower")
	verify(g.s.pins[0]==g.TOWER and ui.screen=="map","pin tower on surface")
	verify(g.s.pins[1]==g.CAVE_EXIT,"cave pin not replaced")
	await press(KEY_ESCAPE)
	await press(KEY_J)
	await button("book_tab:1")
	verify(has_hit("hint:nav_tower") and not has_hit("shrine_pin:0"),"final letter directs to tower")
	await shot("directions_return")
	await button("hint:nav_tower")
	verify(g.s.pins[0]==g.TOWER and ui.screen=="map","tower linked from letter")
	print("DIRECTIONS UI ",steps," failed ",failed)
	quit(int(failed))
