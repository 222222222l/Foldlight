extends Node
const Sim=preload("res://core/simulation.gd")
const Palette=preload("res://world/palette.gd")
const Saves=preload("res://core/saves.gd")
const Stage=preload("res://world/stage.gd")
const BookUI=preload("res://ui/book_ui.gd")
const Sound=preload("res://audio/soundscape.gd")
const Controls=preload("res://core/controls.gd")
const ACTIONS=Controls.ACTIONS
var art
var game
var storage=Saves.new()
var stage
var ui
var soundscape
var playing:=false
var muted:=false
var test_mode:=false
var menu_tick:=0.0
var safe_zone:=0.0
var running:=false
var last_slot:=0
var record_settings:=true
var input_axis=Vector2.ZERO
var end_requested:=false

func _ready():
	if test_mode:storage=Saves.new("user://checks/ui/")
	# A display-less main scene has no listener. Audio tests instantiate the mixer directly.
	if DisplayServer.get_name()=="headless" and not test_mode:muted=true
	storage.read_prefs()
	get_tree().auto_accept_quit=false
	get_window().min_size=Vector2i(960,540)
	art=Palette.new()
	game=Sim.new()
	stage=Stage.new()
	preview()
	add_child(stage)
	stage.setup(art,game,storage.prefs)
	stage.menu=true
	var paper=CanvasLayer.new()
	paper.layer=7
	add_child(paper)
	ui=BookUI.new()
	paper.add_child(ui)
	ui.initialize(self,art,game,stage,storage)
	soundscape=Sound.new()
	add_child(soundscape)
	game.sound.connect(trigger)
	game.save_point.connect(save_now)
	ui.go("cover")
	apply_options()
	running=true

func preview():
	game.popups=false
	game.setup(0,2026)
	game.s.pos=Vector2(0,-3.45)
	game.s.face=Vector2(0.92,1)
	game.s.time=game.day_len*.33
	game.s.angle=-.32
	game.ui_lock=true
	game.popups=true
	game.slot=0

func begin(person:int,i:int,options:Dictionary):
	playing=true
	game.popups=false
	game.setup(person,options.seed,options.mode,options.pace,options.length,options.first,options.rich,options.raids,options.get("seasonal",true))
	game.popups=true
	game.slot=i
	stamp_entry(i)
	game.s.autoequip=storage.prefs.auto
	trigger("dawn")
	save_now("new")
	ui.banner={"text":"第一天  ·  蜜枫河谷","time":ui.t,"img":"","kind":"region"}

func stamp_entry(i:int):
	last_slot=i
	ui.save_index=i
	ui.hint_clock=0
	ui.messages_reset()
	ui.go("play")
	ui.bag_index=0
	ui.selected_object={}
	ui.chart_key=""
	ui.category=0
	stage.invalidate()
	safe_zone=.28
	game.s.autoequip=storage.prefs.auto
	ui.hud_hidden=false

func continue_game(i:int):
	var state=storage.load_slot(i)
	if state.is_empty() or state.ended:
		ui.note("此处没有可继续的旅途。","warn")
		return
	game.load_state(state)
	game.slot=i
	playing=true
	stamp_entry(i)
	if storage.recovered:ui.note("已从上一次有效的备份恢复。","warn")
	else:ui.note("回到"+game.book.REGIONS[game.region(game.s.pos)]+"。","loot")
	trigger("page")

func save_now(reason:String="manual")->bool:
	if not playing or game.slot<=0:return true
	var ok=storage.save(game.slot,game,reason=="new")
	if not ok:
		ui.note(storage.last_error,"warn")
		return false
	ui.autosave="旅途已结束" if game.s.ended else ("已保存到旅途 %02d"%game.slot)
	ui.saved_at=ui.t
	if reason=="manual":trigger("page")
	return true

func to_cover():
	if playing and not game.s.ended and not save_now("return"):return
	playing=false
	preview()
	ui.messages_reset()
	ui.go("cover")
	stage.invalidate()
	trigger("page")

func exit_game():
	if end_requested:return
	if playing and not game.s.ended and not save_now("exit"):
		ui.go("pause")
		return
	end_requested=true
	storage.write_prefs()
	running=false
	soundscape.shutdown()
	# Let the mixer retire its queued playbacks even on a slow dummy audio clock.
	await get_tree().create_timer(.25,true,false,true).timeout
	get_tree().quit()

func key_code(id:String)->int:
	return int(storage.prefs.keys.get(id,ACTIONS[id][1]))
func key_name(id:String)->String:
	var code=key_code(id)
	if code==KEY_SPACE:return "空格"
	if code==KEY_SHIFT:return "Shift"
	return OS.get_keycode_string(code)
func convert_guide(body:String)->String:
	if storage.prefs.keys.is_empty():return body
	var changes={}
	for id in ACTIONS:
		var original=OS.get_keycode_string(ACTIONS[id][1])
		if original=="Space":original="空格"
		changes[original]=key_name(id)
	changes.WASD="".join([changes.W,changes.A,changes.S,changes.D])
	var parts=PackedStringArray()
	var i=0
	while i<body.length():
		if body.substr(i,2)=="空格":
			parts.append(key_name("act"))
			i+=2
		elif body.unicode_at(i)<128 and body[i].is_valid_identifier():
			var start=i
			i+=1
			while i<body.length() and body.unicode_at(i)<128 and (body[i].is_valid_identifier() or body[i].is_valid_int()):
				i+=1
			var token=body.substr(start,i-start)
			parts.append(changes.get(token,token))
		else:
			parts.append(body[i])
			i+=1
	return "".join(parts)

func match_action(e:InputEventKey,k:String)->bool:
	var c=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
	return c==key_code(k)
func down(k:String)->bool:
	return Input.is_physical_key_pressed(key_code(k))
func bind_key(id:String,code:int)->bool:
	if not Controls.legal(code):
		ui.note("这是保留按键，请换一个。","warn")
		return false
	for k in ACTIONS:
		if k!=id and key_code(k)==code:storage.prefs.keys[k]=key_code(id)
	storage.prefs.keys[id]=code
	storage.write_prefs()
	return true
func axis()->Vector2:
	var dx=int(down("east") or Input.is_key_pressed(KEY_RIGHT))-int(down("west") or Input.is_key_pressed(KEY_LEFT))
	var dy=int(down("south") or Input.is_key_pressed(KEY_DOWN))-int(down("north") or Input.is_key_pressed(KEY_UP))
	return Vector2(dx,dy).normalized().rotated(-stage.angle)

func _process(dt:float):
	if not running:return
	dt=minf(dt,.10)
	safe_zone=maxf(0,safe_zone-dt)
	if playing and ui.screen=="play" and safe_zone<=0.0:
		var may_hold=game.placement=="" and ui.t>=ui.input_cool
		game.tick(dt,axis(),may_hold and down("act") and storage.prefs.hold,may_hold and down("fight"))
	elif not playing:
		menu_tick+=dt
		if menu_tick>=.04:
			for m in game.world.mobs.values():
				if m.p.distance_to(game.s.pos)<16.5 and not game.dangerous(m):game.animal_step(m,menu_tick)
			menu_tick=0.0
	stage.draw_frame(dt)
	soundscape.frame(dt,game,not playing,playing and ui.screen!="play")
	ui.frame(dt)

func _input(event):
	if not running:return
	if event is InputEventKey:ui.key_press(event)
	elif event is InputEventMouseMotion:ui.mouse_move(event)
	elif event is InputEventMouseButton:ui.mouse_button(event)
func _notification(what):
	if not running:return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		exit_game()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and not test_mode:
		if playing and ui.screen=="play":ui.go("pause")
		ui.pressed=""
		ui.dragging=false

func apply_options():
	var cfg=storage.prefs
	if not test_mode:
		var fullscreen=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		if cfg.fullscreen!=fullscreen:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED)
	if game:game.s.autoequip=cfg.auto
	if stage:stage.quality()
	update_sound()
func trigger(key:String):
	if soundscape:soundscape.play(key)
func update_sound():
	if soundscape:soundscape.set_volume(storage.prefs,muted)
func toggle_mute():
	muted=not muted
	update_sound()
