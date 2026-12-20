extends SceneTree
## Disk-level fixtures only in user://checks/storage, never the active slots.
const Game=preload("res://core/simulation.gd")
const Storage=preload("res://core/saves.gd")
const TEST_DIR="user://checks/storage/"
var g=Game.new()
var fs=Storage.new(TEST_DIR)
var count:=0
var failed:=0

func check(ok:bool,label:String):
	count+=1
	if not ok:
		failed+=1
		print("CHECK FAILED | ",label)

func put(path:String,bytes:PackedByteArray):
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()

func legacy(source:PackedByteArray,change:Dictionary={})->PackedByteArray:
	var hs=source.decode_u32(4)
	var meta=bytes_to_var(source.slice(8,8+hs))
	meta.erase("envelope")
	meta.merge(change,true)
	var packed=source.slice(8+hs+36)
	var digest=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(packed)
	var header=var_to_bytes(meta)
	var old=source.slice(0,8)
	old.encode_u32(4,header.size())
	old.append_array(header)
	old.append_array(source.slice(hs+8,hs+12))
	old.append_array(digest.finish())
	old.append_array(packed)
	return old

func _init():
	for i in range(1,4):
		for ext in ["",".new",".bak"]:fs.remove_file(fs.slot_path(i)+ext)
	for ext in ["",".new",".bak"]:fs.remove_file(TEST_DIR+"preferences.cfg"+ext)
	check(fs.best_slot()==0 and not fs.occupied(1),"empty list")
	check(not fs.save(0,g) and not fs.save(4,g) and fs.summary(4).is_empty(),"invalid slots")
	for person in 12:
		var slot=1+person%3
		g.setup(person,182+person,person%3,(person+1)%3,(person+2)%3,person%4)
		g.s.time+=g.day_len*person
		g.give("twig",3)
		var oldstate=g.rng.state
		check(fs.save(slot,g,true),"save "+str(person))
		var m=fs.summary(slot)
		check(m.hero==person and m.seed==182+person and m.day==person+1 and m.mode==person%3,"slot summary")
		g.step_time=1.9
		g.weapon="bow"
		g.place_angle=3
		g.walk_cycle=19
		g.load_state(fs.load_slot(slot))
		check(g.s.hero==person and g.count("twig")>=3 and g.rng.state==oldstate,"restore rng and bag")
		check(g.step_time==0 and g.weapon=="" and g.place_angle==0 and g.walk_cycle==0,"reset real-time animation state")
	var path=fs.slot_path(1)
	g.setup(0,900)
	check(fs.save(1,g,true),"generation 1")
	var first=FileAccess.get_file_as_bytes(path)
	g.setup(10,901)
	check(fs.save(1,g),"generation 2")
	var second=FileAccess.get_file_as_bytes(path)
	check(fs.summary(1).hero==10 and fs.load_slot(1).seed==901,"latest wins")
	var bad_header=second.duplicate()
	bad_header[bad_header.decode_u32(4)+4]^=8
	var bad_payload=second.duplicate()
	bad_payload[-10]^=1
	var bad_length=second.duplicate()
	bad_length.encode_u32(4,0xffffffff)
	var bad_magic=second.duplicate()
	bad_magic[1]^=123
	var examples=[bad_magic,bad_payload,bad_length,bad_header,second.slice(0,7),second.slice(0,-55)]
	for change in [{"hero":-2},{"mode":9},{"stamp":"late"},{"excursion":4},{"excursion":5},{"seed":73},{"day":7},{"hero":1},{"region":-1},{"raw_size":200000000}]:
		examples.append(legacy(second,change))
	var sample_id=0
	for bytes in examples:
		sample_id+=1
		put(path,bytes)
		var meta=fs.summary(1)
		check(meta.get("backup",false) and meta.get("seed",0)==900,"menu uses the backup, case %d"%sample_id)
		check(fs.load_slot(1).get("seed",0)==900 and fs.recovered,"load matches menu, case %d"%sample_id)
	put(path,legacy(second))
	check(fs.summary(1).get("seed",0)==901 and fs.load_slot(1).get("seed",0)==901 and not fs.recovered,"read previous version 3 layout")
	var stale_light=fs.load_slot(1)
	stale_light.gear.light={}
	stale_light.light=true
	g.load_state(stale_light)
	check(not g.s.light and not g.lamp_lit(),"missing lamp cannot emit light after restore")
	g.load_state(fs.load_slot(1))
	fs.remove_file(path)
	put(path+".new",second)
	check(fs.summary(1).get("seed",0)==901 and fs.summary(1).get("backup",false),"interrupted replacement")
	check(fs.load_slot(1).seed==901 and fs.recovered and FileAccess.file_exists(path),"promote interrupted save")
	put(path+".new",first)
	check(fs.load_slot(1).seed==901 and not fs.recovered,"valid primary beats a leftover temp file")
	put(path,bad_payload)
	put(path+".new",bad_length)
	put(path+".bak",bad_magic)
	check(fs.occupied(1) and fs.summary(1).is_empty() and fs.load_slot(1).is_empty(),"unreadable slot is never considered blank")
	check(fs.save(1,g,true) and not FileAccess.file_exists(path+".bak"),"intentional replacement seals old progress")
	g.setup(0,2941,2)
	check(fs.save(1,g,true),"hard mode save")
	g.injure(2000,"测试")
	g.tick(.03)
	check(fs.save(1,g) and fs.summary(1).ended and not FileAccess.file_exists(path+".bak"),"no hard mode backup resurrection")
	var cfg=ConfigFile.new()
	cfg.set_value("foldlight","quality",6)
	cfg.set_value("foldlight","music",-3.)
	cfg.set_value("foldlight","shake",6.)
	cfg.set_value("foldlight","keys",{"north":KEY_S,"south":KEY_F5})
	cfg.set_value("progress","marks",["unknown"])
	cfg.save(TEST_DIR+"preferences.cfg")
	fs.read_prefs()
	check(fs.prefs.quality==2 and fs.prefs.music==0. and fs.prefs.shake==1.,"clamp audio and graphics")
	check(fs.prefs.keys.is_empty() and fs.history.is_empty(),"reject invalid bindings and malformed badges")
	fs.prefs.keys={"bag":KEY_M,"map":KEY_B}
	fs.history={"camp":true,"obsolete":true}
	check(fs.write_prefs() and fs.write_prefs(),"save preferences")
	fs.remove_file(TEST_DIR+"preferences.cfg")
	var recovered=Storage.new(TEST_DIR)
	recovered.read_prefs()
	check(recovered.prefs.keys==fs.prefs.keys and recovered.history=={"camp":true},"recover preferences and known badges")
	print("STORAGE CHECKS ",count," errors=",failed)
	quit(1 if failed else 0)
