extends RefCounted
## Persistent model is made only of data. No scripts/objects are deserialized from disk.
const Book = preload("res://core/book.gd")
const Almanac=Book.Almanac
const VERSION = 3
const BAG_SIZE = 24
const NO_POINT = Vector2(9999,9999)
const DAY_TIMES = [180.0,270.0,420.0]
const SEASON_DAYS = [3,6,10]
const VIEW_LIMIT = 25.0
var book = Book.new()
var rng = RandomNumberGenerator.new()
var s:Dictionary
var slot := 0
var hero:Array
var world:Dictionary
var index := {}
var day_len:float
var season_len:int
var transient := {}
var hot:int = -1
var placement := ""
var message_log:Array = []
var popups := true
var world_rev := 0
var bag_rev := 0
var recent_notice = ""
var repeat_until := -1.0
signal message(what:String,style:String)
signal sound(what:String)
signal flash(what:String,p:Vector2,value:String)
signal panel(name:String,target:int)
signal changed_world()
signal save_point(reason:String)
signal leveled(id:String)

func _make_state(person:int,seed_num:int,mode:int,pace:int,length:int,season:int,rich:int,raids:bool):
	hero=book.CAST[person]
	day_len=DAY_TIMES[pace]
	season_len=SEASON_DAYS[length]
	rng.seed=seed_num
	var nap = []
	nap.resize(BAG_SIZE+8)
	nap.fill({})
	s = {
		"version":VERSION,"seed":seed_num,"rng":rng.state,"hero":person,"mode":mode,
		"pace":pace,"length":length,"first":season,"rich":rich,"raids":raids,
		"pos":Vector2(0,0.8),"face":Vector2(0.4,1).normalized(),"hp":float(hero[2]),"food":float(hero[3]),"mind":float(hero[4]),
		"wet":0.0,"temp":19.0,"light":false,"dark":0.0,"chill":0.0,"warm":0.0,"glow":0.0,
		"time":day_len*0.055,"weather":0,"weather_until":day_len*0.78,"storm":0.0,"shade":30.0,"raid":0,"raid_at":1e10,
		"level":0,"levels":[],"uid":0,"home":NO_POINT,"grave":NO_POINT,"grave_level":0,"return":Vector2.ZERO,
		"bag":nap,"gear":{"hand":{},"body":{},"light":{},"back":{},"charm":{}},"stats":{"harvest":0,"kills":0,"craft":0,"build":0,"death":0,"fish":0,"distance":0.0,"food":0,"sleep":0},
		"done":{},"jobs":{},"regions":{},"won":false,"ended":false,"story":0,"bosses":{},"records":{},"recipe_book":{},
		"pins":[NO_POINT,NO_POINT],"journal":[],"pet":0,"cause":"","zoom":1.0,"angle":-0.29,"checkpoint":0,
		"bonds":{},"dishes":{},"mail":{"active":-1,"done":{},"since":0},"red_dragon":0,"last_dragon":-1,"seasonal":true,
		"voyage":{},"journeys":{},"guide":true,"autoequip":true,"cooldowns":{},"chapter":0,"calendar_day":1
	}
	for li in 2:
		s.levels.append({"objects":{},"mobs":{},"seen":{},"landmarks":[],"managed":{},"roads":[],"fog":{},"bridges":[]})
	world=s.levels[0]
	message_log.clear()
	recent_notice=""
	repeat_until=-1
	hot=-1
	placement=""
	transient.clear()

func say(txt:String,style:="info",force:=false):
	if not popups or txt.is_empty(): return
	if not force and recent_notice==txt and s.time<repeat_until: return
	recent_notice=txt
	repeat_until=s.time+1.35
	message_log.push_front([txt,style])
	if message_log.size()>35: message_log.pop_back()
	message.emit(txt,style)

func mark(id:String):
	if s.done.has(id) or not book.achievements.has(id): return
	s.done[id]=day()
	leveled.emit(id)
	if popups: sound.emit("achieve")

func journal(txt:String):
	s.journal.push_front([day(),txt])
	if s.journal.size()>80: s.journal.pop_back()

func day() -> int: return int(s.time/day_len)+1
func hour() -> float: return fposmod(s.time,day_len)/day_len
func season() -> int: return (s.first+int((day()-1)/float(season_len)))%4
func season_day() -> int: return 1+(day()-1)%season_len
func dusk_at() -> float: return [0.62,0.48,0.61,0.71][season()]
func night_at() -> float: return dusk_at()+0.14
func night() -> bool: return hour()>=night_at()
func daylight() -> float:
	return minf(smoothstep(0.0,0.07,hour())*0.82+0.18,1.0-smoothstep(dusk_at()-0.05,night_at()+0.035,hour())+smoothstep(0.975,1.0,hour())*0.18)
func phase() -> String:
	if night(): return "深夜"
	if hour()>=dusk_at(): return "黄昏"
	if hour()<0.09: return "清晨"
	return "白昼"
func time_text(t:float) -> String:
	if t<=0: return "就绪"
	return "%d:%02d"%[int(ceil(t)/60.0),int(ceil(t))%60]

func size_bag() -> int:
	return BAG_SIZE+8 if equip_id("back")=="pack" else BAG_SIZE

func equip_id(which:String) -> String:
	return s.gear[which].get("id","")

func lamp_lit() -> bool:
	return s.get("light",false)==true and equip_id("light") in ["torch","lantern"] and s.gear.light.get("dur",0.)>0.

func count(id:String) -> int:
	var result = 0
	for it in s.bag:
		if it.get("id","")==id: result+=it.n
	return result

func has(id:String) -> bool: return count(id)>0
func affords(cost:Dictionary)->bool:
	for id in cost:
		if count(id)<cost[id]: return false
	return true

func find_item(id:String) -> int:
	for i in size_bag():
		if s.bag[i].get("id","")==id: return i
	return -1

func new_item(id:String,n:=1) -> Dictionary:
	var spec=book.items[id]
	return {"id":id,"n":n,"dur":spec.wear,"fresh":float(spec.life)*day_len}

func empty_bin(n:int) -> Array:
	var a=[]
	a.resize(n)
	for i in n: a[i]={}
	return a

func _capacity(bins:Array,id:String,limit:int) -> int:
	var space=0
	var stack=book.items[id].stack
	for i in mini(bins.size(),limit):
		var it=bins[i]
		if it.is_empty(): space+=stack
		elif it.id==id: space+=stack-it.n
	return space

func _pack(bins:Array,obj:Dictionary,limit:int,amount:=-1) -> int:
	if obj.is_empty():return 0
	var stack=book.items[obj.id].stack
	var remaining = obj.n if amount<0 else mini(amount,obj.n)
	var want=remaining
	for pass_id in 2:
		for i in mini(bins.size(),limit):
			if remaining<=0: return want
			var it=bins[i]
			if pass_id==0:
				if it.is_empty() or it.id!=obj.id or it.n>=stack: continue
				var n=mini(stack-it.n,remaining)
				it.fresh=(it.fresh*it.n+obj.fresh*n)/float(it.n+n)
				it.n+=n
				remaining-=n
			elif it.is_empty():
				var n=mini(remaining,stack)
				bins[i]=obj.duplicate()
				bins[i].n=n
				remaining-=n
	return want-remaining

func take_at(bins:Array,i:int,n:int) -> Dictionary:
	if i<0 or i>=bins.size() or bins[i].is_empty() or n<=0: return {}
	var a=bins[i]
	var piece=a.duplicate()
	piece.n=mini(n,a.n)
	a.n-=piece.n
	if a.n<=0: bins[i]={}
	bag_rev+=1
	return piece

func spend(cost:Dictionary)->bool:
	if not affords(cost): return false
	for id in cost:
		var need=cost[id]
		for i in size_bag():
			if need<=0:break
			if s.bag[i].get("id","")==id: need-=take_at(s.bag,i,need).n
	return true

func give(id:String,n:=1,notice:=false) -> int:
	var added=_pack(s.bag,new_item(id,n),size_bag())
	if added>0:
		s.records[id]=true
		bag_rev+=1
		if notice: say("+ %d  %s"%[added,book.title(id)],"loot",true)
	return added

func give_set(items:Dictionary,at:Vector2=NO_POINT,silent:=false):
	var texts=PackedStringArray()
	var spilled=false
	for id in items:
		var n=int(items[id])
		if n<=0: continue
		var got=give(id,n)
		if got>0: texts.append("%s ×%d"%[book.title(id),got])
		if got<n:
			drop_loot(new_item(id,n-got),s.pos if at==NO_POINT else at)
			spilled=true
	if not silent and texts.size()>0: say("＋ "+"   ".join(texts),"loot",true)
	if spilled: say("背包满了，余下的物品留在地上。","warn")

func drop_loot(obj:Dictionary,at:Vector2):
	if obj.is_empty():return
	var p=at+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(0.16,0.52)
	var o=add_fixed("drop",p,{"item":obj.duplicate(),"born":s.time})
	o.h=0.48

func swap(a:int,b:int,half:=false):
	if mini(a,b)<0 or maxi(a,b)>=size_bag() or a==b:return
	var it=s.bag[a]
	if it.is_empty():return
	var other=s.bag[b]
	if other.is_empty() and half and it.n>1:
		s.bag[b]=take_at(s.bag,a,int(ceil(it.n*0.5)))
	elif other.get("id","")==it.id and book.items[it.id].stack>1 and other.n<book.items[it.id].stack:
		var moved=mini(book.items[it.id].stack-other.n, int(ceil(it.n*0.5)) if half else it.n)
		other.fresh=(other.fresh*other.n+it.fresh*moved)/float(other.n+moved)
		other.n+=moved
		take_at(s.bag,a,moved)
	else:
		s.bag[a]=other
		s.bag[b]=it
	sound.emit("tap")
	bag_rev+=1

func sort_bag():
	var newbags=empty_bin(BAG_SIZE+8)
	var filled=s.bag.filter(func(it):return not it.is_empty())
	var order=book.items.keys()
	filled.sort_custom(func(a,b):
		var x=book.items[a.id]
		var y=book.items[b.id]
		var ax=0 if x.slot!="" else (1 if x.life>0 else 2)
		var ay=0 if y.slot!="" else (1 if y.life>0 else 2)
		if ax==ay: return order.find(a.id)<order.find(b.id)
		return ax<ay)
	for it in filled: _pack(newbags,it,size_bag())
	s.bag=newbags
	bag_rev+=1
	sound.emit("tap")

func equip(i:int,auto:=false) -> bool:
	if i<0 or i>=size_bag() or s.bag[i].is_empty():return false
	var it=s.bag[i]
	var line=book.items[it.id].slot
	if line=="":return false
	s.bag[i]=s.gear[line]
	s.gear[line]=it
	if line=="light": s.light=not auto and it.dur>0
	bag_rev+=1
	if not auto:
		sound.emit("equip")
		say("装备了"+book.title(it.id),"loot")
	return true

func unequip(key:String) -> bool:
	if not s.gear.has(key) or s.gear[key].is_empty(): return false
	if key=="back":
		for i in range(BAG_SIZE,size_bag()):
			if not s.bag[i].is_empty():
				say("先把背包附加格里的物品挪出来。","warn")
				return false
	if not _pack(s.bag,s.gear[key],BAG_SIZE if key=="back" else size_bag()):
		say("需要一个空格来卸下装备。","warn")
		return false
	s.gear[key]={}
	if key=="light": s.light=false
	bag_rev+=1
	sound.emit("tap")
	return true

func tool_id(tool:String) -> String:
	var ids=[tool]
	if tool=="axe": ids.push_front("goldaxe")
	if tool=="pick": ids.push_front("goldpick")
	if equip_id("hand") in ids: return equip_id("hand")
	for id in ids:
		if has(id):return id
	return ""

func wear_tool(id:String,n:=1) -> void:
	if id=="" or (s.hero==10 and rng.randf()<0.35):return
	if equip_id("hand")==id:
		damage_gear("hand",n)
	else:
		var i=find_item(id)
		if i<0:return
		var before=s.bag[i].dur
		s.bag[i].dur-=n
		repair_alert(s.bag[i],before)
		if s.bag[i].dur<=0:
			s.bag[i]={}
			broken(id)
		bag_rev+=1

func broken(id:String):
	say(book.title(id)+"坏了。","warn",true)
	sound.emit("break")

func repair_alert(it:Dictionary,before:float):
	if book.items[it.id].slot!="hand":return
	var threshold=ceili(book.items[it.id].wear*.2)
	if before>threshold and it.dur<=threshold and it.dur>0:
		say("%s还剩 %d 次。可在磨刀架用两块燧石修理。"%[book.title(it.id),ceili(it.dur)],"warn",true)

func damage_gear(key:String,n:float) -> void:
	var it=s.gear[key]
	if it.is_empty() or book.items[it.id].wear<=0:return
	var before=it.dur
	it.dur=maxf(0.0,it.dur-n)
	if key=="hand":repair_alert(it,before)
	if it.dur>0: return
	if key=="light":s.light=false
	if it.id=="lantern":say("手灯缺油了，用松脂补充。","warn")
	else:
		s.gear[key]={}
		broken(it.id)
	if s.autoequip:
		for i in size_bag():
			var spare=s.bag[i]
			if spare.get("id","")!=it.id or spare.dur<=0:continue
			equip(i,true)
			if key=="light":s.light=true
			say("已换上备用"+book.title(spare.id)+"。","loot",true)
			break
	bag_rev+=1

func toggle_light():
	if s.light:
		s.light=false
		sound.emit("tap")
		return
	if equip_id("light")=="" or s.gear.light.dur<=0:
		if equip_id("light")=="lantern" and has("sap"):
			refill()
		elif has("lantern") and s.bag[find_item("lantern")].dur>0: equip(find_item("lantern"),true)
		elif has("torch"): equip(find_item("torch"),true)
		else:
			say("火把需树枝和干草，手灯可用松脂补充。","warn")
			return
	s.light=s.gear.light.dur>0
	if s.light: sound.emit("ignite")

func refill() -> bool:
	if equip_id("light")!="lantern" or s.gear.light.dur>=book.items.lantern.wear or not spend({"sap":1}):return false
	s.gear.light.dur=minf(book.items.lantern.wear,s.gear.light.dur+160)
	say("手灯已添油。","loot")
	sound.emit("equip")
	return true

func age_bin(bins:Array,dt:float) -> int:
	var n=0
	for i in bins.size():
		var v=bins[i]
		if v.is_empty() or book.items[v.id].life<=0: continue
		v.fresh-=dt
		if v.fresh>0: continue
		n+=v.n
		bins[i]=new_item("rot",v.n) if v.id!="ice" else {}
		bag_rev+=1
	return n

# Fixed objects use the same spatial index across all interaction systems.
const CHUNK = 5.0
static func cell(p:Vector2) -> Vector2i:
	return Vector2i(floori(p.x/CHUNK),floori(p.y/CHUNK))

func index_one(o:Dictionary):
	var c=cell(o.p)
	if not index.has(c):index[c]=[]
	index[c].append(o)
func reindex():
	index.clear()
	for o in world.objects.values(): index_one(o)
	world_rev+=1
func add_fixed(k:String,p:Vector2,props:Dictionary={}) -> Dictionary:
	s.uid+=1
	var data=book.places.get(k,book.flora.get(k,{}))
	var o={"id":s.uid,"p":p,"k":k,"v":rng.randi_range(0,10000),"r":data.get("r",0.0),"h":data.get("h",1.0),"ready":0.0,"hits":0,"built":false,"rev":0}
	o.merge(props,true)
	world.objects[s.uid]=o
	index_one(o)
	world_rev+=1
	if book.places.has(k) and (k not in ["sprout","fishspot","sign"]) or k in ["web","hive","ore","crystal","cache"]:
		world.landmarks.append(o.id)
	if o.built or k in ["drop","nest","web","sprout","grave","trap"]:
		world.managed[o.id]=true
	return o
func erase_fixed(o:Dictionary) -> void:
	if not world.objects.has(o.id):return
	world.objects.erase(o.id)
	var c=cell(o.p)
	if index.has(c):index[c].erase(o)
	world.managed.erase(o.id)
	world.landmarks.erase(o.id)
	world_rev+=1
func around(p:Vector2,d:float) -> Array:
	var a=cell(p-Vector2(d,d))
	var b=cell(p+Vector2(d,d))
	var result=[]
	for ix in range(a.x,b.x+1):
		for iy in range(a.y,b.y+1):
			var key=Vector2i(ix,iy)
			if not index.has(key): continue
			for o in index[key]:
				if p.distance_squared_to(o.p)<=d*d:result.append(o)
	return result

func closest_kind(kinds:Array,p:Vector2,dist:float,ready_only:=true) -> Dictionary:
	var nearest={}
	for o in around(p,dist):
		if not o.k in kinds or o.get("fringe",false) or (ready_only and o.ready>s.time):continue
		var d=o.p.distance_to(p)
		if d<dist:
			nearest=o
			dist=d
	return nearest

func obj(id:int) ->Dictionary:
	return world.objects.get(id,world.mobs.get(id,{}))
