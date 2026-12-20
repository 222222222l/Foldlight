extends SceneTree
## Verify both the actual master output and scene-driven music selection.
const Sound=preload("res://audio/soundscape.gd")
const Sim=preload("res://core/simulation.gd")
var sc=Sound.new()
var g=Sim.new()
var effect=AudioEffectCapture.new()
var count:=0
var failed:=false
var cfg={"music":0.46,"fx":0.76}
func _init():call_deferred("test")
func expect(ok:bool,what:String):
	count+=1
	if not ok:
		failed=true
		push_error("AUDIO CHECK FAILED "+what)
func update_mix(elapsed:float,menu:=false,pause:=false):
	for i in ceili(elapsed*20):sc.frame(.05,g,menu,pause)
func sample(seconds:float,title:String)->float:
	effect.clear_buffer()
	await create_timer(seconds).timeout
	var frames=effect.get_buffer(effect.get_frames_available())
	var peak=0.0
	var sq=0.0
	for v in frames:
		peak=maxf(peak,maxf(absf(v.x),absf(v.y)))
		sq+=v.length_squared()
	var rms=sqrt(sq/maxf(1,frames.size()*2))
	print(title," frames=",frames.size()," rms=",snappedf(rms,.00001)," peak=",snappedf(peak,.00001))
	expect(frames.size()>0 and peak<1.0,title+" buffer")
	return rms
func test():
	g.setup(0,2026)
	root.add_child(sc)
	effect.buffer_length=3.0
	AudioServer.add_bus_effect(0,effect)
	expect(sc.tracks.size()==14,"14 audio streams")
	var files=DirAccess.get_files_at("res://audio/foley")
	for f in files:
		if f.ends_with(".wav"):
			sc.play(f.get_basename())
			expect(sc.collection.has(f.get_basename()),f)
	expect(sc.collection.size()==47,"47 sound effects")
	sc.set_volume(cfg,true)
	sc.set_volume(cfg,false)
	update_mix(2.5,true)
	await create_timer(.24).timeout
	expect(await sample(.44,"cover")>.003,"non-silent theme")
	update_mix(2.5)
	expect(sc.theme=="day","field")
	expect(await sample(.4,"river")>.002,"day and river")
	sc.play("chop")
	sc.play("achieve")
	sc.play("mine")
	expect(await sample(.4,"overlap")>.005,"foley")
	g.s.pos=Vector2(0,-52)
	update_mix(3.0)
	expect(sc.theme=="snow","winter")
	g.s.pos=Vector2(0,50)
	update_mix(3.0)
	expect(sc.theme=="sand","desert")
	g.s.pos=Vector2(43,-17)
	update_mix(3.0)
	expect(sc.theme=="bloom","hills")
	var full_volume=sc.mix.bloom
	update_mix(1.5,false,true)
	expect(sc.mix.bloom>0.0 and sc.mix.bloom<full_volume,"pause")
	g.s.time=g.day_len*.9
	update_mix(3.0)
	expect(sc.theme=="night","night")
	g.s.level=1
	update_mix(3.0)
	expect(sc.theme=="cave","underground")
	g.step_layer(0,g.TOWER+Vector2.DOWN*1.86)
	expect(g.depart(4),"sailing letter")
	g.s.pos=g.SEA_CARGO[0]
	update_mix(3.0)
	expect(sc.theme=="sail" and sc.mix.surf>.1 and sc.mix.brook<.01,"ocean ambience")
	expect(await sample(.44,"ocean")>.002,"sailing stereo")
	sc.play("roar")
	update_mix(3.0)
	expect(sc.theme=="chase","threat")
	expect(await sample(.37,"fight")>.005,"fight music")
	sc.set_volume(cfg,true)
	update_mix(1.5)
	await create_timer(.24).timeout
	expect(await sample(.29,"mute")<.0001,"mute")
	print("AUDIO CHECKS ",count," failed ",failed)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	quit(1 if failed else 0)
