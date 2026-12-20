extends Node
## Cross-fades exploration and combat themes, with ambience and a shared pool for action cues.
var collection:={}
var voices:=[]
var tracks:={}
var mix:={}
var chase_time:=0.0
var theme:=""
var pending_theme:=""
var theme_time:=0.0
var quiet:=false
var music:=.46
var fx:=.76
var random=RandomNumberGenerator.new()
var last:={}
var event_clock:=0.0
var loaded:=false
const MUSIC=["cover","day","night","chase","snow","cave","sand","bloom","sail"]
const LOOPS=["rainbed","brook","breeze","flames","surf"]

func _ready():
	random.randomize()
	# Leave headroom for a loud impact during a musical transition.
	if AudioServer.get_bus_effect_count(0)==0:
		var limiter=AudioEffectHardLimiter.new()
		limiter.ceiling_db=-1.0
		AudioServer.add_bus_effect(0,limiter)
	for name in MUSIC+LOOPS:
		var path="res://audio/score/"+name+".ogg"
		if not ResourceLoader.exists(path):continue
		var stream=load(path)
		stream.loop=true
		var player=AudioStreamPlayer.new()
		player.stream=stream
		player.volume_db=-70
		add_child(player)
		tracks[name]=player
		mix[name]=0.0
	for i in 20:
		var player=AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	loaded=tracks.size()>0

func set_volume(settings:Dictionary,muted:bool):
	music=settings.music
	fx=settings.fx
	quiet=muted
	if quiet or fx==0:
		for v in voices:v.stop()

func play(id:String):
	if id in ["pain","roar","growl","howl"]:chase_time=8.5
	if quiet or fx<=0:return
	if not collection.has(id):
		var name="res://audio/foley/"+id+".wav"
		if not ResourceLoader.exists(name):return
		collection[id]=load(name)
	if event_clock-last.get(id,-1.0)<0.048:return
	last[id]=event_clock
	for player in voices:
		if player.playing:continue
		player.stream=collection[id]
		var vol={"step":0.39,"woodstep":0.47,"tap":0.43,"harvest":0.67,"pickup":0.62,"chop":0.8,"owl":0.48,"bird":0.47,"wind":0.38,"rain":0.34,"stream":0.39,"crackle":0.29,"page":0.55,"achieve":0.52,"night":0.52,"dawn":0.47,"dusk":0.48,"magic":0.58,"craft":0.58,"death":0.56,"ending":0.71,"heal":0.57,"roar":0.68,"howl":0.55,"coin":0.62,"thunder":0.76,"growl":0.57,"pain":0.62,"hurt_mob":0.74,"sheep":0.53,"dog":0.58,"cluck":0.46}.get(id,0.86)
		player.volume_db=linear_to_db(vol*fx)
		player.pitch_scale=random.randf_range(0.92,1.075) if id not in ["dawn","night","ending","achieve","death"] else 1.0
		player.play()
		break

func frame(dt:float,g,menu:bool,pause:bool):
	event_clock+=dt
	if not loaded:return
	var target="day"
	var zone=g.region(g.s.pos)
	if not pause:chase_time=maxf(0.0,chase_time-dt)
	if menu:
		chase_time=0.0
		target="cover"
	elif g.boss_close or chase_time>0.0 or g.s.raid:target="chase"
	elif g.s.level:target="cave"
	elif g.night():target="night"
	elif g.at_sea():target="sail"
	elif zone==3:target="sand"
	elif g.season()==1 or zone==2:target="snow"
	elif zone in [4,5]:target="bloom"
	if target!=pending_theme:
		pending_theme=target
		theme_time=0
	theme_time+=dt
	# Avoid restarting a theme with every step across a biome edge.
	if target in ["cover","chase","cave"] or theme in ["","cover","cave"] or theme_time>=1.0:
		theme=target
	var multipliers={theme:music*(0.60 if pause else 1.0)}
	if not g.s.level:
		multipliers.breeze=fx*0.31
		if g.s.weather in [1,3]:multipliers.rainbed=fx*0.59
		if g.at_sea():
			multipliers.surf=fx*(.46 if g.afloat() else .28)
		else:multipliers.brook=fx*0.44*clampf(1.0-absf(g.s.pos.y-g.river(g.s.pos.x))/7,0,1)
	if g.near_fire:multipliers.flames=fx*.52
	for key in tracks:
		var audio=tracks[key]
		var demand=0.0 if quiet else multipliers.get(key,0.0)
		mix[key]=move_toward(mix[key],demand,dt*(4.7 if quiet else (.25 if key in MUSIC else .51)))
		if mix[key]<=0.001:
			if audio.playing:audio.stop()
			continue
		audio.volume_db=linear_to_db(mix[key])
		if not audio.playing:audio.play()


func shutdown():
	quiet=true
	loaded=false
	for p in voices+tracks.values():
		if is_instance_valid(p):
			p.stop()
			p.stream=null
	collection.clear()
	tracks.clear()
	voices.clear()

func _exit_tree():
	shutdown()
