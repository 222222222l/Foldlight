extends "res://ui/field.gd"
## Event router. A page change discards the previous page's hit targets.
const CONTENT_VIEWS=["play","bag","craft","map","guide","profile"]
var craft_back:=""
var input_cool:=0.0
var protect_confirm:=0.0
var filter_for:=""
var show_notes:=false

func _draw():
	clickable.clear()
	over=""
	tip=""
	draw_atmosphere()
	match screen:
		"cover":draw_cover()
		"choose","slots":draw_slots()
		"pick":draw_pick()
		"setup":draw_setup()
		"play":draw_field()
		"profile":draw_profile()
		"prefs":draw_prefs()
		"pause":draw_pause()
		"confirm":draw_prompt()
		"bag":draw_bag()
		"craft":draw_crafting()
		"site":draw_site()
		"herd":draw_herd()
		"talk":draw_talk()
		"kitchen":draw_kitchen()
		"storage":draw_storage()
		"market":draw_market()
		"job":draw_jobs()
		"map":draw_chart()
		"guide":draw_guide()
		"death":draw_death()
		"ending":draw_ending()
		"report":draw_report()
		"credits":draw_credits()
		"badges":draw_badges()
		"letter":draw_letter()
	if screen!="play":draw_messages()
	if last_hover_id!=over:
		hover_started=t
		last_hover_id=over
	if tip!="" and screen!="confirm":draw_tooltip()
	if key_nav and key_focus!="":
		for hit in clickable:
			if hit[0]==key_focus:
				slab(hit[1].grow(3),Color.TRANSPARENT,8,Color("f09c38"),2)
				break

func draw_letter():
	warm_fade()
	paper(Rect2(443,141,714,618))
	center("一封无主的信",800,226,30,PINE,2)
	rule(639,271,322)
	para("亲爱的旅人，\n\n从驿馆往西看，傍晚的树梢像一簇火。循着那抹红走向林子，你会见到一头长着枝杈的鹿。\n\n不要惊动它，除非你准备好了迎接从天而降的红叶。愿你的灯，总能亮到天明。",529,329,525,21,INK,32,2)
	button("close","收起信件",Rect2(655,650,290,56))

func frame(dt:float):
	t+=dt
	cursor=get_local_mouse_position()
	if screen=="play":
		hint_clock+=dt
		refresh_chart(3)
		if touch(cursor)=="" and game.placement=="" and not hud_hidden:
			stage.hovered=stage.hit_test(cursor)
		else:stage.hovered=0
		tip_tick+=1
		if tip_tick%5==0:selected_object=game.nearby()
		if not selected_object.is_empty() and game.obj(selected_object.id).is_empty():selected_object={}
	else:stage.hovered=0
	for i in range(floating.size()-1,-1,-1):
		if t-floating[i].at>1:floating.remove_at(i)
	if t-entered>.13 and screen=="play" and not hud_hidden and game.placement=="" and touch(cursor)=="":
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if stage.hovered!=0 else Input.CURSOR_ARROW)
	else:Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if touch(cursor)!="" else Input.CURSOR_ARROW)
	queue_redraw()

func go(next:String,from:=""):
	if next=="":next="play" if app.playing else "cover"
	if next=="craft":order_reset()
	if next=="bag":
		floor_open=false
		floor_page=0
	prevview=screen
	if next in ["bag","craft","map","guide","prefs","badges","credits"]:
		back_to=from if from!="" else ("play" if app.playing else "cover")
	screen=next
	game.ui_lock=next!="play"
	stage.menu=not app.playing
	hud_hidden=false
	stage.hovered=0
	clickable.clear()
	pressed=""
	dragging=false
	key_nav=false
	key_focus=""
	focus_index=-1
	rebind=""
	field_seed=false
	entered=t
	show_notes=false
	if next!="play":
		game.motion=Vector2.ZERO
		if app.playing:game.cancel_travel()
	if next=="cover" or next=="slots" or next=="choose":refresh_slots()
	if next=="guide":
		page_idx=0
		book_tab=0
	if next=="map":
		map_zoom=1.9 if game.world.seen.size()<135 else 1.15
		map_pos=game.s.pos
		clamp_map()
	if next=="prefs":prefs_tab=0
	if next=="play":input_cool=t+0.15
	if next=="job":subpage=0
	if next=="market":village_tab=0
	if next=="bag":
		if bag_index>=game.size_bag():bag_index=0
		if which_item().is_empty():
			for i in game.size_bag():
				if not game.s.bag[i].is_empty():
					bag_index=i
					break
	queue_redraw()

func ask(msg:String,action:String):
	upload_prompt=msg
	prompt_return=screen
	accept_action=action
	protect_confirm=t+0.20
	go("confirm")

func close_page():
	match screen:
		"play":
			if hud_hidden:hud_hidden=false
			elif game.following_marker:game.cancel_travel()
			elif game.placement!="":game.cancel_place()
			elif not game.fishing.is_empty():game.stop_fishing()
			else:go("pause")
		"report":
			messages_reset()
			game.return_valley()
		"cover":ask("离开《折野长灯》？","quit")
		"setup":go("pick")
		"pick","slots","choose","badges","credits":go("cover")
		"prefs","guide","craft","bag","map":
			if screen=="prefs":store.write_prefs()
			go(back_to)
		"kitchen","herd":go("site")
		"market","job":go("talk" if game.obj(target).get("k","")=="folk" else "site")
		"confirm":go(prompt_return)
		"death":
			if game.s.ended:app.to_cover()
			else:go("play")
		"letter":go("bag")
		_:go("play" if app.playing else "cover")
	app.trigger("page")

func open_event(what:String,idx:int):
	if what=="far":
		target=idx
		tab_guide(6)
		back_to="site"
	elif what=="mail":
		target=idx
		tab_guide(5)
		back_to="site"
	elif what=="mission":tab_guide(1)
	elif what=="craft":
		category=idx
		selection=""
		filter_available=false
		go("craft","play")
	elif what=="kitchen":
		target=idx
		pot_items.clear()
		pot_last=""
		pot_index=0
		go("kitchen")
	elif what in ["site","storage","talk","herd"]:
		target=idx
		go(what)
		app.trigger("page")
	elif what in ["market","job"]:
		target=idx
		go(what)
	else:
		if what=="death" and not game.s.ended:refresh_slots()
		go(what)

func open_crafting(id:="",from:="play"):
	if id!="" and game.book.recipes.has(id):
		category=game.book.recipes[id].cat
		selection=id
	else:
		category=0
		selection=""
	filter_available=false
	go("craft",from)
func commit_seed():
	if field_seed and seed_text.is_valid_int():new_game.seed=clampi(int(seed_text),1,999999999)
	field_seed=false
func toggle_prefs(key:String,value):
	cfg[key]=value
	app.apply_options()
	store.write_prefs()
func choose_slot(i:int):
	save_index=i
	go("pick")
func start_new():
	if app.playing:
		app.to_cover()
		if app.playing:return
	refresh_slots()
	new_game.seed=randi_range(10000,9999999)
	for i in 3:
		if maps[i].is_empty() and not (i+1) in broken_slots:
			choose_slot(i+1)
			return
	go("choose")
func tab_guide(index:int):
	go("guide",screen if screen in ["pause","cover"] else "")
	book_tab=index
	if index==5:current_letter()
	page_idx=0

func focus_marker(point:Vector2):
	if point==game.NO_POINT:return
	if screen!="map":
		chart_layer=0
		go("map","play")
	pin(point)
	var distance=game.s.pos.distance_to(point)
	if distance>0:
		map_zoom=clampf(1.43*game.boundary()/distance,1.0,2.3)
		map_pos=(game.s.pos+point)*.5
		clamp_map()

func run_action(key:String,alt:=false):
	if key=="":return
	if field_seed and key!="seed":commit_seed()
	var args=key.split(":")
	var cmd=args[0]
	var arg=args[1] if args.size()>1 else ""
	var i=arg.to_int()
	if not cmd in ["slide","map_field","info","meter","weather_info","clock","hot","item","in","out","sell","trade"]:app.trigger("tap")
	match cmd:
		"new":start_new()
		"slots":go("slots")
		"choose":choose_slot(i)
		"confirmed_slot":go("pick")
		"hero":hero_index=i
		"to_pick":go("pick")
		"to_world":go("setup")
		"start":
			commit_seed()
			if store.occupied(save_index) and screen!="confirm":
				ask("确认用此次旅途替换第 %02d 个存档？旧世界无法恢复。"%save_index,"replace")
			else:app.begin(hero_index,save_index,new_game)
		"replace":app.begin(hero_index,save_index,new_game)
		"set":new_game[arg]=(args[2].to_int()==1) if arg in ["raids","seasonal"] else args[2].to_int()
		"shuffle":new_game.seed=randi_range(1,999999999)
		"seed":
			seed_text=""
			field_seed=true
		"resume":
			if i>0 and not maps[i-1].is_empty() and not maps[i-1].ended:app.continue_game(i)
		"exit":ask("离开《折野长灯》？","quit")
		"prefs":go("prefs",screen)
		"credits","badges":go(cmd)
		"audio":app.toggle_mute()
		"pause":go("pause")
		"quit":app.exit_game()
		"accept":
			if t>=protect_confirm:run_action(accept_action)
		"close":close_page()
		"return":app.to_cover()
		"save":app.save_now("manual")
		"pref_tab":prefs_tab=i;rebind=""
		"pref":
			var value=args[2].to_int()
			toggle_prefs(arg,value if arg=="quality" else bool(value))
		"defaults":
			var defaults=app.Saves.new().prefs
			store.prefs=defaults
			cfg=defaults
			stage.settings=cfg
			app.apply_options()
			store.write_prefs()
			rebind=""
		"bind":rebind=arg
		"bag":go("bag")
		"equip_view":
			go("bag")
			bag_index=-1-i
		"floor":
			floor_open=not floor_open
			floor_page=0
		"floor_prev":floor_page=maxi(0,floor_page-1)
		"floor_next":floor_page+=1
		"floor_pick":game.pick_from_bag(i,alt)
		"floor_all":game.gather_ground()
		"store_matching":game.store_matching(target)
		"sort":
			game.sort_bag()
			bag_index=0
		"item","hot":
			floor_open=false
			if cmd=="hot":
				if alt:
					go("bag")
					bag_index=i
				elif game.placement=="":
					use(i)
				return
			bag_index=i
			if alt or (last_k==key and t-last_t<0.34):use(i)
			last_k=key
			last_t=t
		"equip":
			floor_open=false
			bag_index=-1-i
			if alt:game.unequip(Book.HOLDS[i])
		"unequip":game.unequip(Book.HOLDS[i])
		"use":use(i)
		"drop","dropall":
			if game.discard(i,cmd=="dropall"):app.trigger("equip")
		"oil":
			if not game.refill():game.refuse("需要松脂，并且手灯尚未加满。")
		"light":game.toggle_light()
		"craft":open_crafting()
		"cat":
			category=i
			selection=""
		"recipe":
			selection=arg
			if order_id!=arg:order_reset(arg)
			if alt:make(arg,1)
		"track":
			var same=game.tracked_recipe()==arg and game.s.get("tracked_count",1)==order_size
			game.track_recipe("" if same else arg,order_size)
			note("取消配方追踪" if same else "正在追踪  ·  "+game.book.title(arg),"loot")
		"revisit":
			if alt:
				game.track_recipe("")
				note("已取消配方追踪。","loot")
			else:open_crafting(arg)
		"more","fewer":order_size=clampi(order_size+(1 if cmd=="more" else -1),1,10)
		"most":
			if game.repeatable(selection):
				order_size=1
				for n in range(10,0,-1):
					if game.reason(selection,n)=="":
						order_size=n
						break
		"part":
			if game.book.recipes.has(arg):open_crafting(arg)
		"filter":filter_available=not filter_available
		"make":make(arg)
		"hint":
			if arg=="far":tab_guide(6)
			elif arg=="nav_exit":
				if game.s.level and not game.traveling():focus_marker(game.CAVE_EXIT)
			elif arg=="nav_raven":
				if game.s.level and not game.traveling():focus_marker(game.shrine_route(3))
			elif arg=="nav_tower":
				if not game.s.level and not game.traveling():focus_marker(game.TOWER)
			elif arg!="":open_crafting(arg)
			elif not game.s.done.has("gather"):tab_guide(0)
			else:tab_guide(1)
		"shrine_pin":
			if not game.traveling() and i>=0 and i<Book.BOSS.size() and not game.s.bosses.has(Book.BOSS[i]):
				focus_marker(game.shrine_route(i))
		"manage":
			if arg=="remove":
				ask("拆除"+game.display_name(game.obj(target))+"？只能收回部分材料。","destroy")
			else:game.manage(target,arg)
		"destroy":
			var original=prompt_return
			go(original)
			game.manage(target,"remove")
		"remove_bin":ask("拆除空箱并收回部分材料？","destroy")
		"release":
			var animal=game.obj(i)
			if animal.has("barn"):ask("让"+animal.nickname+"回到野外？需要重新摇铃才能把它领回牧棚。","free_stock:"+str(i))
		"free_stock":
			go("herd")
			game.release_animal(target,i)
		"in","out":game.transfer(target,cmd=="out",i,alt)
		"take_all":game.take_all(target)
		"market_tab":village_tab=i
		"trade":game.trade(i)
		"ingredient":pot_add(arg,alt)
		"unpot":
			if i>=0 and i<pot_items.size():pot_items.remove_at(i)
		"empty_pot":pot_items.clear()
		"cook":do_cook()
		"repeat_pot":pot_repeat()
		"prev_food","next_food":pot_index=posmod(pot_index+(1 if cmd=="next_food" else -1),Book.Almanac.DISHES.size())
		"present":game.offer(target)
		"visiting_jobs":
			go("job")
			var person=game.obj(target).get("folk",0)
			subpage=person if person<game.book.jobs.size() else 0
		"visiting_shop":go("market")
		"jobs":go("job")
		"job_pick":subpage=i
		"do_job":game.do_job(i)
		"map":go("map")
		"map_to":
			if not map_marker.has(i):return
			focus_marker(map_marker[i])
		"map_layer":chart_layer=i
		"map_home":map_zoom=2.0;map_pos=game.s.pos;clamp_map()
		"travel_pin":
			if game.walk_marker():go("play")
		"unpin":game.s.pins[game.s.level]=game.NO_POINT
		"map_field":
			if alt:game.s.pins[game.s.level]=game.NO_POINT
			else:pin(view_to_chart(cursor))
		"guide":tab_guide(6 if game.traveling() and screen!="pause" else 0)
		"destination":far_pos=i
		"mark_tower":
			game.s.pins[0]=game.TOWER
			if game.s.level:game.s.pins[1]=Vector2(0,-2)
			go("map")
		"depart":
			messages_reset()
			chart_layer=0
			if not game.depart(i):note("到长灯塔附近再出发。","warn")
		"retreat":ask("结束本次远行并返回山谷？这次任务进度会清除。","homeward")
		"homeward":
			messages_reset()
			game.return_valley()
		"bio","profile":go("profile")
		"mend":game.repair_vessel()
		"show_marks":
			tab_guide(4)
			back_to="profile"
		"learn":game.set_talent(i)
		"talent":
			if screen=="profile":
				if game.talent_wait()>0.:
					note("还要稍等  "+game.time_text(game.talent_wait()),"info")
				else:
					go("play")
					game.cast_talent()
			elif alt:go("profile")
			elif screen=="play":game.cast_talent()
		"book_tab":
			book_tab=i
			page_idx=0
			if i==5:current_letter()
		"letter_for":post_select=i
		"take_mail":game.take_mail(i)
		"mail_return":game.return_mail()
		"mail_track":
			if game.map_delivery():go("map")
		"deliver":
			var delivered=game.s.mail.active
			if game.deliver_mail(target):
				tab_guide(5)
				post_select=delivered
				back_to="talk"
		"chapter","page":page_idx=i

func make(id:String,times:=-1):
	if times<0:times=order_size if order_id==id else 1
	if not game.craft(id,times):return
	order_reset()
	if game.placement!="":go("play")

func confirm_build(repeat:bool):
	var again=game.placement
	var turns=game.place_angle
	var kit=game.built_from_kit
	if game.put_down(stage.world_point(cursor)) and repeat and not kit and game.reason(again)=="":
		if game.craft(again):game.place_angle=turns

func use(i:int):
	if i<0 or i>=game.size_bag() or game.s.bag[i].is_empty():return
	var id=game.s.bag[i].id
	if id=="letter":
		go("letter")
		return
	if use_label(id)=="查找用途":
		for k in game.book.recipes:
			if game.book.recipes[k].cost.has(id):
				open_crafting(k,screen)
				return
		game.say(game.book.items[id].note)
		return
	game.use_item(i)
	if game.s.hp<=0:game.fall()

func key_press(e:InputEventKey)->bool:
	var code=e.keycode
	if code==0:code=e.physical_keycode
	if not e.pressed:return false
	if rebind!="":
		if code==KEY_ESCAPE:rebind=""
		elif not e.echo:
			if app.bind_key(rebind,code):rebind=""
		return true
	if field_seed:
		if code in [KEY_ENTER,KEY_KP_ENTER]:commit_seed()
		elif code==KEY_ESCAPE:field_seed=false
		elif code==KEY_BACKSPACE:seed_text=seed_text.left(maxi(0,seed_text.length()-1))
		elif code>=KEY_0 and code<=KEY_9 and seed_text.length()<9:seed_text+=str(code-KEY_0)
		elif code>=KEY_KP_0 and code<=KEY_KP_9 and seed_text.length()<9:seed_text+=str(code-KEY_KP_0)
		return true
	if e.echo:return true
	if code==KEY_F11:
		toggle_prefs("fullscreen",not cfg.fullscreen)
		return true
	if code==KEY_ESCAPE:
		close_page()
		return true
	if code==KEY_F5 and app.playing and screen!="death":app.save_now("manual");return true
	if code==KEY_TAB and screen!="play" and screen!="map":
		focus_cycle(-1 if e.shift_pressed else 1)
		return true
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		if key_nav and key_focus!="":run_action(key_focus)
		else:
			match screen:
				"cover":run_action("resume:"+str(store_cache_last()) if store_cache_last()>0 else "new")
				"pick":go("setup")
				"setup":run_action("start")
				"confirm":run_action("accept")
				"craft":
					if selection!="":make(selection)
				"pause","death","ending","report":close_page()
				"bag":
					if bag_index<0:run_action("unequip:"+str(-bag_index-1))
					else:use(bag_index)
		return true
	if screen=="pick":
		var offset={KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-4,KEY_DOWN:4,KEY_A:-1,KEY_D:1,KEY_W:-4,KEY_S:4}.get(code,0)
		if offset:
			hero_index=posmod(hero_index+offset,12)
			app.trigger("tap")
		return true
	if screen=="guide" and book_tab==0 and code in [KEY_LEFT,KEY_RIGHT]:
		page_idx=posmod(page_idx+(-1 if code==KEY_LEFT else 1),Book.GUIDE.size())
		return true
	if screen=="craft" and code in [KEY_LEFT,KEY_RIGHT]:
		category=posmod(category+(-1 if code==KEY_LEFT else 1),Book.CATEGORIES.size())
		selection=""
		return true
	if screen not in CONTENT_VIEWS or not app.playing:return true
	if code>=KEY_0 and code<=KEY_9 and screen in ["play","bag"]:
		var i=posmod(code-KEY_1,10)
		if screen=="play":run_action("hot:"+str(i))
		else:bag_index=i
		return true
	if code in [KEY_TAB] or app.match_action(e,"map"):
		toggle_book("map")
	elif app.match_action(e,"bag") or code==KEY_I:toggle_book("bag")
	elif app.match_action(e,"craft"):toggle_book("craft")
	elif code==KEY_F1:
		if screen=="guide" and book_tab==0:close_page()
		else:tab_guide(0)
	elif app.match_action(e,"guide"):toggle_book("guide")
	elif app.match_action(e,"profile"):toggle_book("profile")
	elif screen=="profile" and app.match_action(e,"talent"):run_action("talent")
	elif screen=="play":
		if app.match_action(e,"hide"):hud_hidden=not hud_hidden
		elif app.match_action(e,"talent"):game.cast_talent()
		elif app.match_action(e,"light"):game.toggle_light()
		elif app.match_action(e,"turn") and game.placement!="":game.place_angle=posmod(game.place_angle+1,8)
		elif app.match_action(e,"leftcam"):game.s.angle-=PI*.25
		elif app.match_action(e,"rightcam"):game.s.angle+=PI*.25
		elif app.match_action(e,"dodge") and game.placement=="":game.start_dodge(app.axis())
		elif app.match_action(e,"act"):
			if game.placement!="":confirm_build(e.shift_pressed)
			else:game.interact()
		elif app.match_action(e,"fight"):
			if game.placement=="":game.interact("attack")
	return true

func toggle_book(kind:String):
	game.cancel_place()
	if kind==screen:close_page()
	else:run_action(kind)
func focus_cycle(dir:int):
	var options=[]
	for area in clickable:
		if not options.has(area[0]):options.append(area[0])
	if options.is_empty():return
	key_nav=true
	focus_index=posmod(focus_index+dir,options.size())
	key_focus=options[focus_index]

func slider(key:String):
	var prop=key.get_slice(":",1)
	cfg[prop]=clampf(snappedf((cursor.x-646)/454.0,.01),0,1)
	app.update_sound()
	stage.focus.set_shader_parameter("amount",cfg.tilt)

func mouse_move(e:InputEventMouseMotion):
	cursor=e.position
	key_nav=false
	last_mouse=t
	if pressed!="":
		if pressed.begins_with("slide:"):
			slider(pressed)
			return
		if cursor.distance_to(origin_mouse)>6:dragging=true
		if dragging and pressed=="map_field":
			map_pos=map_start-(cursor-origin_mouse)/map_unit()
			clamp_map()

func mouse_button(e:InputEventMouseButton):
	cursor=e.position
	key_nav=false
	var key=touch(cursor)
	var button=e.button_index
	if button in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if not e.pressed:return
		var zooming=1 if button==MOUSE_BUTTON_WHEEL_UP else -1
		if screen=="play":
			game.s.zoom=clampf(game.s.zoom-.075*zooming,.68,1.44)
		elif screen=="map":
			var point_before=view_to_chart(cursor)
			map_zoom=clampf(map_zoom*pow(1.16,zooming),1.0,4.6)
			map_pos+=point_before-view_to_chart(cursor)
			clamp_map()
		elif screen=="guide" and book_tab==0:page_idx=clampi(page_idx-zooming,0,Book.GUIDE.size()-1)
		elif screen=="bag" and floor_open:floor_page=maxi(0,floor_page-zooming)
		return
	if e.pressed:
		if field_seed and key!="seed":commit_seed()
		origin_mouse=cursor
		dragging=false
		map_start=map_pos
		pressed=key
		if key.begins_with("slide:"):slider(key)
		if screen=="play":
			if button==MOUSE_BUTTON_RIGHT and game.placement!="":
				game.cancel_place()
				pressed=""
				return
			if key=="":
				if not game.fishing.is_empty():game.reel()
				elif game.placement!="":confirm_build(e.shift_pressed)
				else:
					var id=stage.hit_test(cursor)
					if id:
						var m=game.obj(id)
						if m.is_empty():return
						if button==MOUSE_BUTTON_RIGHT and game.book.mobs.has(m.k):game.interact("attack",id)
						elif button==MOUSE_BUTTON_RIGHT:game.say(game.display_name(m)+"  ·  "+game.action_name(m))
						else:game.interact("use",id)
					elif button==MOUSE_BUTTON_LEFT:game.walk_to(stage.world_point(cursor))
					elif button==MOUSE_BUTTON_RIGHT:game.cancel_travel()
				return
		elif button==MOUSE_BUTTON_RIGHT and key=="":close_page()
	else:
		if pressed.begins_with("slide:"):
			store.write_prefs()
		elif dragging and (pressed.begins_with("item:") or pressed.begins_with("hot:")):
			if key.begins_with("item:") or key.begins_with("hot:"):
				var a=pressed.get_slice(":",1).to_int()
				var b=key.get_slice(":",1).to_int()
				game.swap(a,b,e.shift_pressed)
				bag_index=b
			elif key.begins_with("equip:"):
				var i=pressed.get_slice(":",1).to_int()
				var v=game.s.bag[i]
				if not v.is_empty() and game.book.items[v.id].slot==Book.HOLDS[key.get_slice(":",1).to_int()]:game.equip(i)
		elif key!="" and pressed==key and not dragging:run_action(key,button==MOUSE_BUTTON_RIGHT)
		pressed=""
		dragging=false


func messages_reset():
	msgs.clear()
	floating.clear()
	banner.clear()
	saved_at=-50
	stage.fx_air.clear()
