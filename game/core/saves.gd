extends RefCounted
## Each slot keeps one last known good generation. Metadata is read without loading the map.
const Book=preload("res://core/book.gd")
const Controls=preload("res://core/controls.gd")
const Journey=preload("res://core/faraway.gd")
const VERSION=preload("res://core/backpack.gd").VERSION
const MAGIC=0x464C5433
const MAX_SAVE=64*1024*1024
const MAX_UNPACKED=128*1024*1024
var folder:="user://"
var last_error:=""
var recovered:=false
var prefs={"music":0.48,"fx":0.78,"fullscreen":false,"tilt":0.68,"shake":0.6,"quality":1,"labels":true,"auto":true,"hold":true,"hints":true,"showfps":false,"vsync":true,"scale":1.0,"keys":{}}
var history:={}

func _init(path:="user://"):
	folder=path
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))

func slot_path(i:int)->String:return folder+"valley%d.sav"%i

func remove_file(path:String):
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func move_file(a:String,b:String)->Error:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(a),ProjectSettings.globalize_path(b))

func save(i:int,sim,seal:=false)->bool:
	if i<1 or i>3:
		last_error="未选择有效的旅途。"
		return false
	last_error=""
	var s=sim.s
	s.rng=sim.rng.state
	var meta={"version":VERSION,"hero":s.hero,"seed":s.seed,"day":sim.day(),"season":sim.season(),"mode":s.mode,"region":sim.region(s.pos),"ended":s.ended,"won":s.won,"stamp":Time.get_unix_time_from_system(),"boss":s.bosses.size()}
	if not s.get("voyage",{}).is_empty():
		meta.excursion=s.voyage.chapter
		meta.seed=s.voyage.valley.seed
		meta.day=int(s.voyage.valley.time/preload("res://core/backpack.gd").DAY_TIMES[s.voyage.valley.pace])+1
	var fn=slot_path(i)
	var tmp=fn+".new"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if f==null:
		last_error="写入失败，原存档未改动。"
		return false
	var raw=var_to_bytes(s)
	meta.raw_size=raw.size()
	meta.envelope=1
	var header=var_to_bytes(meta)
	var data=raw.compress(FileAccess.COMPRESSION_ZSTD)
	var digest=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(header)
	digest.update(data)
	f.store_32(MAGIC)
	f.store_32(header.size())
	f.store_buffer(header)
	f.store_32(data.size())
	f.store_buffer(digest.finish())
	f.store_buffer(data)
	f.flush()
	var good=f.get_error()==OK
	f.close()
	if not good or read_file(tmp,true).is_empty():
		last_error="未能核对新存档，原进度已保留。"
		remove_file(tmp)
		return false
	if FileAccess.file_exists(fn):
		if read_file(fn,true).is_empty():
			remove_file(fn)
		else:
			remove_file(fn+".bak")
			if move_file(fn,fn+".bak")!=OK:
				last_error="无法备份现有进度。"
				return false
	if move_file(tmp,fn)!=OK:
		last_error="无法完成存档替换。"
		return false
	if seal or s.ended:remove_file(fn+".bak")
	return true

func _header_valid(x)->bool:
	if typeof(x)!=TYPE_DICTIONARY or x.get("version",0)!=VERSION:return false
	for k in ["hero","seed","day","mode","region","season","boss","raw_size"]:
		if typeof(x.get(k))!=TYPE_INT:return false
	for k in ["ended","won"]:
		if typeof(x.get(k))!=TYPE_BOOL:return false
	if typeof(x.get("stamp")) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(x.stamp)):return false
	if x.hero<0 or x.hero>=Book.CAST.size() or x.day<1:return false
	if x.region<0 or x.region>=Book.REGIONS.size() or x.season<0 or x.season>=Book.SEASONS.size():return false
	if x.mode<0 or x.mode>=Book.DIFFICULTIES.size() or x.raw_size<=0 or x.raw_size>MAX_UNPACKED:return false
	if x.has("excursion"):
		if typeof(x.excursion)!=TYPE_INT or x.excursion<0 or x.excursion>=Journey.LETTERS.size():return false
	return x.get("envelope",0) in [0,1]

func _valid_state(m,nested:=false)->bool:
	if typeof(m)!=TYPE_DICTIONARY or m.get("version",0)!=VERSION:return false
	if typeof(m.get("ended"))!=TYPE_BOOL or typeof(m.get("won"))!=TYPE_BOOL:return false
	for k in ["hero","rng","level","mode","first","length","pace","seed","weather"]:
		if typeof(m.get(k))!=TYPE_INT:return false
	if m.hero<0 or m.hero>=Book.CAST.size() or m.mode not in [0,1,2] or m.level not in [0,1]:return false
	if m.pace not in [0,1,2] or m.length not in [0,1,2] or m.first not in [0,1,2,3]:return false
	if m.weather<0 or m.weather>=Book.WEATHER.size():return false
	if typeof(m.get("pos"))!=TYPE_VECTOR2 or not m.pos.is_finite():return false
	for k in ["time","hp","food","mind","temp","wet","zoom","angle"]:
		if typeof(m.get(k)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(m[k])):return false
	for k in ["gear","stats","done","jobs","regions","bosses","recipe_book"]:
		if typeof(m.get(k))!=TYPE_DICTIONARY:return false
	if not m.gear.has_all(Book.HOLDS):return false
	if m.has("cooldowns"):
		if typeof(m.cooldowns)!=TYPE_DICTIONARY:return false
		for key in m.cooldowns:
			if typeof(m.cooldowns[key]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(m.cooldowns[key]):return false
			if key=="path" and m.cooldowns[key] not in [0,1]:return false
	if typeof(m.get("bag"))!=TYPE_ARRAY or m.bag.size()!=32:return false
	for item in m.bag+m.gear.values():
		if typeof(item)!=TYPE_DICTIONARY or (not item.is_empty() and not item.has_all(["id","n","fresh","dur"])):return false
	if typeof(m.get("levels"))!=TYPE_ARRAY or m.levels.size()!=2:return false
	for layer in m.levels:
		if typeof(layer)!=TYPE_DICTIONARY or not layer.has_all(["objects","mobs","managed","seen","landmarks","bridges"]):return false
	var trip=m.get("voyage",{})
	if typeof(trip)!=TYPE_DICTIONARY:return false
	if m.levels[0].get("at_sea",false)!=(trip.get("chapter",-1)==Journey.TIDE_CHAPTER):return false
	if not trip.is_empty():
		if nested or not trip.has_all(["chapter","valley","due","outcome","targets","delivered"]):return false
		if typeof(trip.chapter)!=TYPE_INT or trip.chapter<0 or trip.chapter>=Journey.LETTERS.size():return false
		if not _valid_state(trip.valley,true):return false
		if trip.chapter==Journey.TIDE_CHAPTER:
			if not trip.has_all(["sailing","hull","tower","guard","sailed","next_wave","defeated","last_reef"]):return false
			if typeof(trip.hull) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(trip.hull) or trip.hull<0 or trip.hull>100:return false
			if not m.levels[0].objects.has(trip.tower) or trip.targets.size()!=3:return false
	return true

func read_file(path:String,verify_only:=false,meta_only:=false)->Dictionary:
	if not FileAccess.file_exists(path):return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()<80 or f.get_32()!=MAGIC:return {}
	var h=f.get_32()
	if h<8 or h>16384 or h>f.get_length()-44:return {}
	var header=f.get_buffer(h)
	if header.decode_u32(0)!=TYPE_DICTIONARY:return {}
	var n=f.get_32()
	if n<128 or n>MAX_SAVE or f.get_length()-f.get_position()!=n+32:return {}
	var checksum=f.get_buffer(32)
	var packed=f.get_buffer(n)
	f.close()
	# Older version 3 saves only covered the compressed world. New saves also
	# check the menu metadata, including the character and the death flag.
	var digest=HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(header)
	digest.update(packed)
	var envelope=digest.finish()==checksum
	if not envelope:
		digest.start(HashingContext.HASH_SHA256)
		digest.update(packed)
		if digest.finish()!=checksum:return {}
	var meta=bytes_to_var(header)
	if not _header_valid(meta) or (meta.get("envelope",0)==1)!=envelope:return {}
	# Legacy headers were outside the checksum. Check these against the world
	# even for a menu preview, so it agrees with the slot actually loaded.
	if (verify_only or meta_only) and envelope:return meta
	var data=packed.decompress(meta.raw_size,FileAccess.COMPRESSION_ZSTD)
	if data.size()!=meta.raw_size:return {}
	var m=bytes_to_var(data)
	if not _valid_state(m):return {}
	if m.hero!=meta.hero or m.mode!=meta.mode or m.ended!=meta.ended or m.won!=meta.won:return {}
	if meta.get("excursion",-1)!=m.get("voyage",{}).get("chapter",-1):return {}
	var home=m.get("voyage",{}).get("valley",m)
	if meta.seed!=home.seed or meta.day!=int(home.time/preload("res://core/backpack.gd").DAY_TIMES[home.pace])+1:return {}
	if verify_only or meta_only:return meta
	return m

func occupied(i:int)->bool:
	if i<1 or i>3:return false
	for ext in ["",".new",".bak"]:
		if FileAccess.file_exists(slot_path(i)+ext):return true
	return false

func load_slot(i:int)->Dictionary:
	recovered=false
	last_error=""
	if i<1 or i>3:return {}
	var path=slot_path(i)
	for ext in ["",".new",".bak"]:
		var data=read_file(path+ext)
		if data.is_empty():continue
		recovered=ext!=""
		# A crash can leave a fully written replacement between the two renames.
		if ext==".new" and not FileAccess.file_exists(path):move_file(path+ext,path)
		return data
	last_error="读取失败，未找到可用的进度。"
	return {}

func summary(i:int)->Dictionary:
	if i<1 or i>3:return {}
	for ext in ["",".new",".bak"]:
		var meta=read_file(slot_path(i)+ext,true)
		if not meta.is_empty():
			if not ext.is_empty():meta.backup=true
			return meta
	return {}

func best_slot()->int:
	var best=0
	var stamp=0.0
	for slot in range(1,4):
		var data=summary(slot)
		if not data.is_empty() and not data.ended and data.stamp>stamp:
			stamp=data.stamp
			best=slot
	return best

func read_prefs():
	var fn=folder+"preferences.cfg"
	var cfg=ConfigFile.new()
	for ext in ["",".new",".bak"]:
		if not FileAccess.file_exists(fn+ext) or cfg.load(fn+ext)!=OK or not cfg.has_section("foldlight"):continue
		for k in prefs:
			var v=cfg.get_value("foldlight",k,prefs[k])
			if typeof(v)!=typeof(prefs[k]):continue
			match k:
				"music","fx","tilt","shake":
					if is_finite(v):prefs[k]=clampf(v,0,1)
				"quality":prefs[k]=clampi(v,0,2)
				"keys":prefs[k]=Controls.sanitized(v)
				"scale":
					if is_finite(v):prefs[k]=clampf(v,0.5,2.)
				_:prefs[k]=v
		var marks=cfg.get_value("progress","marks",{})
		if typeof(marks)==TYPE_DICTIONARY and not marks.is_empty():
			for id in Book.new().achievements:
				if marks.get(id)==true:history[id]=true
		return

func write_prefs()->bool:
	var cfg=ConfigFile.new()
	for k in prefs:cfg.set_value("foldlight",k,prefs[k])
	cfg.set_value("progress","marks",history)
	var path=folder+"preferences.cfg"
	if cfg.save(path+".new")!=OK:return false
	if FileAccess.file_exists(path):
		remove_file(path+".bak")
		if move_file(path,path+".bak")!=OK:return false
	return move_file(path+".new",path)==OK
