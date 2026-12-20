extends "res://core/backpack.gd"
## X and Y in the model correspond to X and Z on the stage. Distances are in metres.
const BOUND=70.0
const CAVE_BOUND=39.0
const LANDING=Vector2(0.0,0.8)
const CROSSINGS=[-55.0,-27.0,0.0,28.0,56.0]
const LAKES=[Vector3(25,10,4.4),Vector3(-18,-26,3.7),Vector3(39,-23,3.4),Vector3(15,43,3.1)]
const SHRINES=[Vector2(-52,-17),Vector2(20,-53),Vector2(-16,55),Vector2(25,-26)]
const CAVE_MOUTH=Vector2(-19,15)
const CAVE_EXIT=Vector2(0,-2)
const CAVE_NORTH=Vector2(35,-31)
const TOWER=Vector2(6,-15)
const PATH_W=1.05
const RIVER_W=1.34
const PLAYER_R=0.265
const FISH_SPOTS=[-62,-45,-31,-16,-7,6,14,33,46,61]
const REGION_COLORS=["c8bd78","7c9b75","d4e2df","eab865","afbd79","7e9a79","756a7a","b5b969"]
const ISLANDS=[Vector3(0,20,10.7),Vector3(-31,6,9.7),Vector3(17,-25,10.2),Vector3(37,21,9.6),Vector3(-24,-33,8.6),Vector3(-2,-5,5.3),Vector3(-43,38,6.9),Vector3(54,-31,6.3)]
const TILE=3.50
var phase_seed:float=0.0

func init_world(person:int,world_seed:int,mode:=1,pace:=1,length:=1,start_season:=0,rich:=1,raids:=true):
	_make_state(clampi(person,0,11),world_seed,mode,pace,length,start_season,rich,raids)
	phase_seed=posmod(world_seed,997)*0.006
	index.clear()
	world.bridges=CROSSINGS.duplicate()
	_village()
	_sow_overworld()
	_populate()
	s.level=1
	world=s.levels[1]
	index.clear()
	_underworld()
	enrich(true)
	s.level=0
	world=s.levels[0]
	reindex()
	enrich(false)
	_classify_scenery(world)
	give_set(hero[7],NO_POINT,true)
	give("bread",1)
	give("coin",3)
	for i in size_bag():
		if not s.bag[i].is_empty() and book.items[s.bag[i].id].slot!="":equip(i,true)
	sort_bag()
	if start_season==1:give("log",2)
	s.home=NO_POINT
	s.raid_at=day_len*2.63 if raids else 1e10
	journal("从蜜枫河谷启程。长灯塔在桥的另一端。")
	explore()
	s.rng=rng.state

func restore(model:Dictionary):
	s=model
	s.light=lamp_lit()
	if not s.has("cooldowns"):s.cooldowns={}
	if not s.levels[0].get("fringe_checked",false):_classify_scenery(s.levels[0])
	s.merge({"voyage":{},"journeys":{},"bonds":{},"dishes":{},"mail":{"active":-1,"done":{},"since":0},"red_dragon":0,"last_dragon":-1,"seasonal":false})
	rng.state=s.rng
	day_len=DAY_TIMES[s.pace]
	season_len=SEASON_DAYS[s.length]
	hero=book.CAST[s.hero]
	world=s.levels[s.level]
	phase_seed=posmod(s.seed,997)*0.006
	reindex()
	transient.clear()
	message_log.clear()
	recent_notice=""
	repeat_until=-1
	hot=-1
	placement=""
	changed_world.emit()

func _classify_scenery(area:Dictionary):
	# Seven metres of background continue past the map so the horizon does
	# not end in a hard line. That scenery must never issue gameplay orders.
	for o in area.objects.values():
		if maxf(absf(o.p.x),absf(o.p.y))<=BOUND or o.get("built",false) or o.k in ["drop","grave"]:continue
		o.fringe=true
		area.managed.erase(o.id)
		area.landmarks.erase(o.id)
	for m in area.mobs.values():
		if maxf(absf(m.p.x),absf(m.p.y))>BOUND or area.objects.get(m.get("den",0),{}).get("fringe",false):
			area.mobs.erase(m.id)
	area.fringe_checked=true

func boundary() -> float: return CAVE_BOUND if s.level else BOUND
func at_sea()->bool:return world.get("at_sea",false)
func tide_shore(p:Vector2)->float:
	var best=-200.
	for a in ISLANDS:
		best=maxf(best,a.z-p.distance_to(Vector2(a.x,a.y)))
	return best+.75*sin(phase_seed+p.x*.52)+.45*cos(p.y*.64+p.x*.11)
func afloat()->bool:return at_sea() and tide_shore(s.pos)<.0
func sea_wind()->Vector2:
	if not at_sea():return Vector2.RIGHT
	return Vector2.from_angle(phase_seed+.91*floorf((s.time-s.voyage.start)/35.)+.27*sin(s.time*.24))
func sea_speed(heading:Vector2)->float:
	var base=5.2+1.5*heading.dot(sea_wind())
	if s.hero==7:base*=1.18
	return base*(.54 if s.voyage.hull<25. else 1.)
func river(x:float) -> float:
	return -4.6+2.8*sin(x*0.102)+1.25*(sin(phase_seed+x*0.19)-sin(phase_seed))

func wet_land(p:Vector2) -> float:
	if s.level: return 100.0
	if at_sea():return tide_shore(p)
	var val=absf(p.y-river(p.x))-RIVER_W
	for l in LAKES:
		if absf(p.x-l.x)<val+l.z and absf(p.y-l.y)<val+l.z:
			val=minf(val,p.distance_to(Vector2(l.x,l.y))-l.z)
	return val

func bridge_near(p:Vector2) -> float:
	if s.level:return 1000
	for bx in world.bridges:
		if absf(p.x-bx)<1.04 and absf(p.y-river(bx))<2.65:
			return bx
	return 1000

func ground_height(p:Vector2) -> float:
	if s.level:return 0.0
	var bx=bridge_near(p)
	if bx!=1000:
		var t=(p.y-river(bx))/2.65
		return maxf(0.0,0.54*(1.0-t*t))+0.012
	return 0.0

func road_dist(p:Vector2) -> float:
	if s.level or at_sea():return 100.0
	var long_road=absf(p.x-2.1*sin((p.y+4.6)*0.16))
	var cross_road=absf(p.y-0.9-1.3*sin(p.x*0.17))
	var north_road=absf(p.y+13.8-1.55*sin(p.x*0.18))
	return minf(long_road,minf(cross_road,north_road))

func region(p:Vector2) -> int:
	if s.level: return 6
	if at_sea():return 7
	var z=p.y+4.8*sin(p.x*0.105+phase_seed)+1.5*cos(0.26*p.x)
	var x=p.x+3.4*sin(p.y*0.157+phase_seed*0.5)
	if z < -33: return 2
	if z > 33: return 3
	if x < -23: return 1
	if x > 14 and p.y>2: return 5
	if x > 21: return 4
	return 0

static func map_tile(p:Vector2) -> Vector2i:
	return Vector2i(floori(p.x/TILE),floori(p.y/TILE))
func is_seen(p:Vector2) -> bool:
	return world.seen.has(map_tile(p))

func explore():
	var c=map_tile(s.pos)
	var radius=4 if s.hero==0 else 3
	for x in range(-radius,radius+1):
		for y in range(-radius,radius+1):
			if x*x+y*y<=radius*radius+2:world.seen[c+Vector2i(x,y)]=true
	var zone=region(s.pos)
	if not s.regions.has(zone):
		s.regions[zone]=day()
		if s.regions.size()>1:
			say("抵达  ·  "+book.REGIONS[zone],"region")
			journal("到达"+book.REGIONS[zone]+"。")
		if s.regions.size()-int(s.regions.has(6))-int(s.regions.has(7))>=6:mark("map")

func _village():
	# A small, curated trailhead guarantees a playable first day with any seed.
	for def in [
		["sticks",-1.62,0.18],["flint",1.47,0.06],["grass",2.67,1.99],["grass",-3.12,1.88],["berry",-3.38,-0.77],
		["tree",4.45,-1.04,0],["tree",-5.95,1.33,2],["flower",3.19,-1.2],["ore",-6.55,-1.75],["rock",6.7,2.0],
		["fir",-7.4,3.25],["fir",7.55,-0.55],["sapling",-3.6,3.65],["tree",6.65,5.68,1],["sticks",-0.8,4.2],
		["mush",4.65,3.85],["flint",-4.54,3.6],["grass",5.78,3.9],["flower",-2.6,-2.37],["carrot",-4.53,0.6],
		["sign",1.37,-1.58],["reed",2.54,-2.16],["reed",-4.97,-4.13],["flower",5.06,0.5],["berry",1.93,4.56],
		["tree",-6.25,-9.66,1],["tree",3.32,-6.7,2],["fir",7.49,-7.5],["tree",9.5,0.8,0],
		["inn",-3.94,-10.94],["hut",7.15,-10.12],["stall",2.5,-11.45],["well",-0.94,-9.52],
		["hut",-9.4,-12.76],["hut",-4.51,-17.06],["hut",11.81,-15.16],["hut",0.38,-16.91],
		["sign",0.82,-7.25],["lamp",-1.62,-7.52],["lamp",-6.63,-11.04],["lamp",4.46,-14.2],
		["flower",1.58,-6.48],["flower",-2.71,-8.64],["berry",5.8,-7.91],["tree",-8.4,-10.92,0],["tree",4.0,-16.53,0],
		["grass",-8.4,0.43],["flint",3.03,5.36],["carrot",0.63,6.4],["rock",-5.5,6.34],["fir",-4.95,8.65],
		["hive",8,7.5],["rock",-8.05,6.0],["ore",8.93,4.18],["sticks",2.33,6.75],["fir",5.6,8.93],
		["tree",2.39,8.2,2],["flower",-1.9,5.25],["grass",-6.7,4.9],["sapling",6.4,-0.68],
	]:
		var p=Vector2(def[1],def[2])
		if wet_land(p)<0.05 and def[0] not in ["reed","inn","sign"]:
			p.y=river(p.x)+(1.78 if p.y>river(p.x) else -1.78)
		var o=add_fixed(def[0],p)
		if def.size()>3:o.v=def[3]
	add_fixed("tower",TOWER)
	add_fixed("gate",CAVE_MOUTH)
	add_fixed("gate",CAVE_NORTH)
	for i in 3: add_fixed("shrine",SHRINES[i],{"boss":i,"state":0})
	for p in [Vector2(-32,21),Vector2(33,-37),Vector2(13,54),Vector2(47,-13)]:
		add_fixed("inn",p)
		add_fixed("stall",p+Vector2(4,0.3))
		add_fixed("hut",p+Vector2(-3.4,-2.4))
		add_fixed("well",p+Vector2(1,3.3))
		add_fixed("lamp",p+Vector2(2.8,2.5))
		add_fixed("sign",p+Vector2(-3,2))
	for pair in [[Vector2(-11,9),Vector2(26,-47)],[Vector2(11,-21),Vector2(-37,42)],[Vector2(21,20),Vector2(-49,-24)]]:
		for i in 2:add_fixed("warp",pair[i],{"to":pair[1-i]+Vector2.DOWN*1.55})
	for x in FISH_SPOTS:
		add_fixed("fishspot",Vector2(x,river(x)+0.68))
	for l in LAKES:
		add_fixed("fishspot",Vector2(l.x,l.y+l.z-0.53))
		add_fixed("fishspot",Vector2(l.x,l.y-l.z+0.53))
	for p in [Vector2(15,12),Vector2(-16,0),Vector2(7,-26),Vector2(22,-15),Vector2(-32,-18),Vector2(8,29)]:
		if wet_land(p)>0.25:add_fixed("cache",p)
	for d in [["sheep",-3.85,-7.86],["sheep",-5.65,-7.65],["hen",3.8,0.92],["hen",5.15,1.34],["dog",3.24,-8.94],["rabbit",-4.47,2.0],["deer",-8.6,-1.18],["bee",8,7],["duck",-3,river(-3)],["duck",4,river(4)]]:
		var p=Vector2(d[1],d[2])
		spawn_mob(d[0],p if d[0] in ["duck","bee"] else nearest_free(p,0.32))

func _random_point(rad:float) -> Vector2:
	return Vector2(rng.randf_range(-rad,rad),rng.randf_range(-rad,rad))
func choose(a:Array):
	return a[rng.randi_range(0,a.size()-1)]

func _sow_overworld():
	var groups=[
		["tree","tree","tree","tree","fir","sapling","berry","berry","grass","grass","sticks","flint","carrot","flower","flower","mush","rock","ore","hive","cache"],
		["fir","fir","fir","fir","fir","tree","tree","tree","sapling","mush","mush","berry","herb","flint","web","grass","rock","ore","sticks","nest"],
		["fir","fir","fir","fir","tree","tree","ice","ice","rock","rock","ore","flint","sapling","sticks","grass","berry","cache","nest"],
		["palm","palm","palm","cactus","cactus","cactus","grass","flint","rock","rock","rock","ore","ore","sticks","sapling","cache","nest"],
		["blossom","blossom","blossom","tree","tree","tree","grass","berry","flower","flower","flower","hive","carrot","sapling","rock","sticks","flint","ore"],
		["reed","reed","grass","tree","tree","fir","berry","flower","mush","mush","web","sapling","ore","rock","flint","cache","sticks"]
	]
	for attempt in int(3450*[0.73,1.0,1.33][s.rich]):
		var p=_random_point(BOUND+7)
		if p.x>-8.15 and p.x<8.15 and p.y>-13.4 and p.y<8.25:continue
		var wet=wet_land(p)
		if wet<0.08 or road_dist(p)<0.94:continue
		var k=choose(groups[region(p)])
		if k=="herb": k="flower"
		if k in ["cache","hive","nest","web"] and (p.length()<18 or rng.randf()<0.65 or not closest_kind(["inn","stall","hut","shrine"],p,8).is_empty()):continue
		if wet<0.75: k="reed" if rng.randf()<0.64 else "flower"
		var data=book.places.get(k,book.flora.get(k,{}))
		if occupied(p,maxf(0.53,data.r+0.38)): continue
		var placed=add_fixed(k,p)
		if k in ["nest","web","hive"]:
			var animal={"nest":"wolf","web":"spider","hive":"bee"}[k]
			spawn_mob(animal,p+Vector2.DOWN,{"den":placed.id})
			placed.next=s.time+day_len*1.7

func occupied(p:Vector2,margin:float) -> bool:
	for o in around(p,margin+2.7):
		if p.distance_to(o.p)<margin+maxf(0.4,o.r)+(1.85 if o.k in ["shrine","gate","exit","warp"] else 0.0):return true
	return false

func _populate():
	var pools=[["hen","rabbit","sheep","deer","fox"],["deer","boar","wolf","rabbit","spider"],["wolf","deer","rabbit","sheep"],["boar","rabbit","fox","wolf"],["deer","bee","rabbit","hen","sheep"],["duck","spider","boar","fox"]]
	for i in 152:
		var p=_random_point(BOUND-2)
		if p.length()<17 or wet_land(p)<0.38 or not walkable(p,0.22):continue
		var k=choose(pools[region(p)])
		if book.mobs[k].aggro>0 and not closest_kind(["inn","stall","hut","shrine"],p,9).is_empty():continue
		spawn_mob(k,p)
		if k in ["rabbit","hen","sheep","duck"] and walkable(p+Vector2.ONE,0.2):spawn_mob(k,p+Vector2.ONE)
	for i in 16:
		var x=rng.randf_range(-68,68)
		spawn_mob("duck",Vector2(x,river(x)))
	for p in [Vector2(-14,8),Vector2(-26,12),Vector2(-29,-24),Vector2(24,17),Vector2(15,21)]:
		var o=add_fixed("web",p,{"next":s.time+day_len*2})
		spawn_mob("spider",p+Vector2(1,0),{"den":o.id})

func _underworld():
	add_fixed("exit",CAVE_EXIT)
	add_fixed("lamp",Vector2(-1.9,-1))
	add_fixed("shrine",SHRINES[3],{"boss":3,"state":0})
	for j in range(-4,5):
		for i in range(-4,5):
			var p=Vector2(i*9,j*9)+_random_point(1.65)
			if p.length()<5 or p.distance_to(SHRINES[3])<5: continue
			var angle=rng.randf()*TAU
			for t in rng.randi_range(3,6):
				var loc=p+Vector2.from_angle(angle+0.62*t)*2.24
				if loc.length()>5 and loc.distance_to(SHRINES[3])>4:
					add_fixed("crag",loc,{"r":0.84,"h":rng.randf_range(2.0,4.0)})
	for i in 440:
		var p=_random_point(CAVE_BOUND)
		if p.length()<3.6 or occupied(p,0.70):continue
		add_fixed(choose(["crystal","ore","mush","mush","rock","crystal","sticks","flint","cache","grass","web"]),p,{"next":s.time+day_len*2})
	for i in 59:
		var p=_random_point(CAVE_BOUND-2)
		if p.length()>8 and walkable(p,0.2):spawn_mob(choose(["bat","spider","bat","shade"]),p)

func spawn_mob(k:String,p:Vector2,props:Dictionary={},destination:Dictionary={}) -> Dictionary:
	s.uid+=1
	var d=book.mobs[k]
	var m={"id":s.uid,"k":k,"p":p,"home":p,"hp":float(d.hp),"h":d.h,"move":Vector2.ZERO,"face":Vector2.RIGHT if rng.randf()>0.5 else Vector2.LEFT,
		"mode":"idle","timer":rng.randf()*2,"cd":0.5,"hit":0.0,"cool":0.0,"lock":Vector2.ZERO,"rage":0.0,
		"ready":0.0,"delay":rng.randf_range(35,100),"boss":Book.BOSS.has(k),"rev":0,"v":rng.randi_range(0,9999),"tame":false,"step":0,"slow":0.0}
	m.merge(props,true)
	if destination.is_empty():world.mobs[m.id]=m
	else:destination.mobs[m.id]=m
	world_rev+=1
	return m


func dormant(o:Dictionary)->bool:
	return o.ready>s.time and book.flora.has(o.k)

func walkable(p:Vector2,rad:=PLAYER_R,fly:=false,animal:=false,ignore_id:=-1) -> bool:
	if maxf(absf(p.x),absf(p.y))>boundary()-rad: return false
	if fly: return true
	if not s.level and (animal or not at_sea()) and wet_land(p)<rad*0.57 and bridge_near(p)==1000: return false
	var a=cell(p-Vector2(1.7,1.7))
	var b=cell(p+Vector2(1.7,1.7))
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			var c=Vector2i(x,y)
			if not index.has(c):continue
			for o in index[c]:
				if o.r<=0 or o.id==ignore_id or dormant(o):continue
				if not animal and o.k=="spike": continue
				if p.distance_squared_to(o.p)<(rad+o.r)*(rad+o.r):return false
	return true

func nearest_free(p:Vector2,rad:=PLAYER_R) -> Vector2:
	var q=p.clamp(Vector2.ONE*(-boundary()+rad),Vector2.ONE*(boundary()-rad))
	if walkable(q,rad):return q
	for r in range(1,31):
		for a in 16:
			var at=q+Vector2.from_angle(a*PI/8.0)*r*0.275
			if walkable(at,rad):return at
	return Vector2.ZERO if s.level else LANDING

func slide(p:Vector2,delta:Vector2,rad:=PLAYER_R,fly:=false,beast:=false) -> Vector2:
	if walkable(p+delta,rad,fly,beast):return p+delta
	if delta.length_squared()<0.000001:return p
	if not fly:
		var dest=p+delta
		for o in around(dest,1.76):
			if o.r<=0 or dormant(o) or (not beast and o.k=="spike"): continue
			var d=dest-o.p
			if d.length_squared()<(rad+o.r)*(rad+o.r):
				var shifted=o.p+d.normalized()*(rad+o.r+0.001)
				if walkable(shifted,rad,false,beast) and shifted.distance_to(p)<maxf(delta.length()*1.32,0.08):
					return shifted
	for d in [Vector2(delta.x,0),Vector2(0,delta.y)]:
		if d.length_squared()>0.0000001 and walkable(p+d,rad,fly,beast):return p+d
	if beast:
		for a in [0.68,-0.68,1.21,-1.21]:
			var v=p+delta.rotated(a)
			if walkable(v,rad,fly,true):return v
	return p

func _line_open(a:Vector2,b:Vector2) -> bool:
	# A segment can skim the wet corner of a bridge between two valid
	# samples. Check the exact rail crossings, independent of tick length.
	if not s.level and absf(b.x-a.x)>.0001 and minf(a.y,b.y)<1.3 and maxf(a.y,b.y)>-10.6:
		for bx in world.bridges:
			if bx+1.04<minf(a.x,b.x) or bx-1.04>maxf(a.x,b.x):continue
			for x in [bx-1.04,bx+1.04]:
				var u=(x-a.x)/(b.x-a.x)
				if u>0. and u<1. and absf(lerpf(a.y,b.y,u)-river(x))<RIVER_W+(PLAYER_R+.055)*.57:return false
	var steps=maxi(1,ceili(a.distance_to(b)/0.17))
	for step in range(1,steps+1):
		if not walkable(a.lerp(b,float(step)/steps),PLAYER_R+0.015):return false
	return true

func _block_disk(grid:AStarGrid2D,origin:Vector2,dims:Vector2i,step:float,point:Vector2,r:float):
	var focus=(point-origin)/step
	var radius=r/step
	var a=maxi(0,ceili(focus.x-radius))
	var b=mini(dims.x,floori(focus.x+radius)+1)
	for x in range(a,b):
		var v=radius*radius-(x-focus.x)*(x-focus.x)
		if v<=0:continue
		var edge=sqrt(v)
		var lo=maxi(0,1+floori(focus.y-edge))
		var hi=mini(dims.y,ceili(focus.y+edge))
		if hi>lo:grid.fill_solid_region(Rect2i(x,lo,1,hi-lo))

func _closed_cells(grid:AStarGrid2D,origin:Vector2,dims:Vector2i,step:float,r:float):
	# Rasterize solid footprints once, instead of asking every open cell to
	# scan all its neighbours. Origin is locked to the player's starting cell.
	var end=origin+Vector2(dims-Vector2i.ONE)*step
	var limit=boundary()-r
	var nw=Vector2i(((-Vector2.ONE*limit-origin)/step).ceil()).clamp(Vector2i.ZERO,dims)
	var se=(Vector2i(((Vector2.ONE*limit-origin)/step).floor())+Vector2i.ONE).clamp(Vector2i.ZERO,dims)
	if nw.x>0:grid.fill_solid_region(Rect2i(0,0,nw.x,dims.y))
	if nw.y>0:grid.fill_solid_region(Rect2i(0,0,dims.x,nw.y))
	if se.x<dims.x:grid.fill_solid_region(Rect2i(se.x,0,dims.x-se.x,dims.y))
	if se.y<dims.y:grid.fill_solid_region(Rect2i(0,se.y,dims.x,dims.y-se.y))
	if not s.level and not at_sea():
		var wet=RIVER_W+r*.57
		for x in dims.x:
			var wx=origin.x+step*x
			var row=river(wx)
			var lo=maxi(0,1+floori((row-wet-origin.y)/step))
			var hi=mini(dims.y,ceili((row+wet-origin.y)/step))
			if hi<=lo:continue
			if bridge_near(Vector2(wx,row))==1000:grid.fill_solid_region(Rect2i(x,lo,1,hi-lo))
			else:
				for y in range(lo,hi):
					if bridge_near(Vector2(wx,origin.y+y*step))==1000:grid.set_point_solid(Vector2i(x,y))
		for lake in LAKES:
			_block_disk(grid,origin,dims,step,Vector2(lake.x,lake.y),lake.z+r*.57)
	var a=cell(origin-Vector2.ONE*1.8)
	var b=cell(end+Vector2.ONE*1.8)
	for x in range(a.x,b.x+1):
		for y in range(a.y,b.y+1):
			var cell_id=Vector2i(x,y)
			if not index.has(cell_id):continue
			for o in index[cell_id]:
				if o.r==0 or dormant(o) or o.k=="spike":continue
				_block_disk(grid,origin,dims,step,o.p,r+o.r)

func _bridge_approach(grid:AStarGrid2D,origin:Vector2,dims:Vector2i,spacing:float):
	if s.level:return
	# Dry endpoints on the deck and on the bank can be separated by a
	# sliver of water. A* must cross from a row that is dry at the rail.
	var margin=RIVER_W+(PLAYER_R+.06)*.57
	for bx in world.bridges:
		for side in [-1.,1.]:
			var rail=bx+side*1.04
			var col=(rail-origin.x)/spacing
			var column=floori(col) if side<0 else ceili(col)
			if column<0 or column>=dims.x:continue
			var shore=river(rail)
			var top=maxi(0,1+floori((shore-margin-origin.y)/spacing))
			var bottom=mini(dims.y,ceili((shore+margin-origin.y)/spacing))
			if top<bottom:grid.fill_solid_region(Rect2i(column,top,1,bottom-top))

func path_to(start:Vector2,goal:Vector2,range_end:=0.0,detour:=false) -> PackedVector2Array:
	if start.distance_to(goal)<=range_end: return PackedVector2Array([start])
	var dir=goal.direction_to(start)
	var aim=goal+dir*maxf(0.0,range_end-0.06)
	if _line_open(start,aim):return PackedVector2Array([aim])
	# A river detour may need to include the next bridge.
	var add=17.0 if not s.level and signf(start.y-river(start.x))!=signf(goal.y-river(goal.x)) else 4.5
	if detour:add=28.0
	var step=0.45
	var off=start-((start-start.min(goal)+Vector2.ONE*add)/step).ceil()*step
	var dims=Vector2i(((start.max(goal)-off+Vector2.ONE*add)/step).ceil())+Vector2i.ONE
	var nav=AStarGrid2D.new()
	nav.region=Rect2i(Vector2i.ZERO,dims)
	nav.cell_size=Vector2.ONE*step
	nav.offset=off
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	var from=Vector2i(((start-off)/step).round())
	var best=from
	var low=1e8
	_closed_cells(nav,off,dims,step,PLAYER_R+.02)
	_bridge_approach(nav,off,dims,step)
	var mid=Vector2i(((goal-off)/step).round())
	var scan=ceili(maxf(range_end+.6,3.1)/step)
	for x in range(maxi(0,mid.x-scan),mini(dims.x,mid.x+scan+1)):
		for y in range(maxi(0,mid.y-scan),mini(dims.y,mid.y+scan+1)):
			var v=Vector2i(x,y)
			if v!=from and nav.is_point_solid(v):continue
			var p=off+Vector2(v)*step
			var d=p.distance_to(goal)
			var score=d+absf(d-range_end)*0.16 if d>range_end else range_end-1.0+p.distance_to(start)*0.002
			if score<low:
				best=v
				low=score

	nav.set_point_solid(from,false)
	var route=nav.get_point_path(from,best,true)
	var result=PackedVector2Array()
	var i=0
	while i<route.size()-1:
		var end=i+1
		# Probe progressively longer shortcuts. Rechecking the full prefix for
		# every 45 cm grid cell could spend a visible frame on a long map order.
		# Direct visibility is not monotonic around corners, so only commit to
		# points explicitly checked and leave all subsequent waypoints intact.
		var stride=2
		var limit=route.size()
		while end<route.size()-1:
			var test=mini(i+stride,route.size()-1)
			if not _line_open(route[i],route[test]):
				limit=test
				break
			end=test
			stride*=2
		while limit>end+1:
			var probe=(limit+end)>>1
			if _line_open(route[i],route[probe]):end=probe
			else:limit=probe
		result.append(route[end])
		i=end
	if result.size()>0 and result[-1].distance_to(goal)>range_end+0.09 and _line_open(result[-1],aim): result.append(aim)
	return result

func step_layer(target:int,entry:Vector2,pet_ok:=true):
	if s.level==0 and s.get("leading",-1)>0:
		var guided=world.mobs.get(s.leading,{})
		if not guided.is_empty():
			guided.home=guided.p
			guided.erase("footprint")
			say(book.title(guided.k)+"留在了原处。","warn")
		s.leading=-1
	var dog=world.mobs.get(s.pet,{})
	if pet_ok and not dog.is_empty():world.mobs.erase(s.pet)
	s.level=target
	world=s.levels[target]
	reindex()
	s.pos=nearest_free(entry)
	if not dog.is_empty() and pet_ok:
		dog.p=nearest_free(s.pos+Vector2.RIGHT)
		dog.home=dog.p
		world.mobs[dog.id]=dog
	explore()
	changed_world.emit()

func appearance(o:Dictionary) -> String:
	var k=o.k
	if o.has("print_icon"):return o.print_icon
	if o.get("young",0)>0:return Almanac.YOUNG_SPRITES[Almanac.STOCK.find(k)]
	if k=="door" and o.get("open",false):return "works5"
	if k=="folk":return "folk"+str(o.folk)
	if book.mobs.has(k):return book.mobs[k].icon
	if k=="drop": return book.items[o.item.id].icon
	if k=="crag":return "decor14"
	if k=="tree":
		if season()==1 or region(o.p)==2:return "trees7"
		if season()==2 and o.v%3==0:return "trees6"
		if season()==3 or region(o.p)==1:return "trees4"
		return "trees"+str(o.v%3)
	if k=="fir":return "trees5" if region(o.p)==2 or season()==1 else "trees3"
	if k=="hut" and region(o.p)!=2 and season()!=1:return "village0"
	if k=="shrine" and o.state==2:return "magic"+str(o.boss)
	if book.places.has(k):return book.places[k].icon
	if k=="berry" and o.ready>s.time:return "flora0"
	return book.flora.get(k,{"icon":"flora4"}).icon

func display_name(o:Dictionary) -> String:
	if o.is_empty():return ""
	if o.has("nickname"):return o.nickname
	if o.k=="folk":return Almanac.FOLK[o.folk][0]
	if o.k=="drop": return book.title(o.item.id)+" ×"+str(o.item.n)
	if o.k=="crag":return "石笋"
	if o.k=="shrine":return book.GOALS[o.boss]+"神龛"
	if book.flora.has(o.k):return book.flora[o.k].label
	return book.title(o.k)


func enrich(below:bool):
	# Secondary detail should not change the distribution of the essential terrain.
	var before=rng.state
	for i in Almanac.FOLK.size():
		if (i==11)!=below:continue
		var p=nearest_free(Almanac.FOLK[i][2],.32)
		spawn_mob("folk",p,{"folk":i,"h":1.21 if i==4 else 1.57,"face":Vector2(-1,1).normalized()})
	if below:
		for p in [Vector2(-20,14),Vector2(18,28),Vector2(21,-11),Vector2(-24,-30)]:
			spawn_mob("golem",nearest_free(p,.48))
		rng.state=before
		return
	for d in [["cow",-8.,-10.],["cat",-2.8,-9.54],["goose",4.1,-8.2],["cow",6.28,-12.1],["squirrel",-6.15,2.7],["butterfly",5.2,-.35],["robin",-6.37,-14.95],["peacock",41.,-18.]]:
		spawn_mob(d[0],nearest_free(Vector2(d[1],d[2]),.33))
	var species=[["squirrel","cow","robin","butterfly","goose"],["squirrel","badger","owl","robin"],["badger","owl","goose"],["lizard","lizard","hornet"],["robin","butterfly","cow","squirrel"],["toad","goose","toad","butterfly"]]
	for i in 115:
		var p=_random_point(BOUND-3)
		if p.length()<16.0 or not walkable(p,.32):continue
		var zone=region(p)
		var k=choose(species[zone])
		if book.mobs[k].aggro>0 and not closest_kind(["inn","stall","shrine","warp"],p,10).is_empty():continue
		spawn_mob(k,p)
	for i in 162:
		var p=_random_point(BOUND-2)
		if p.length()<10 or region(p) in [2,3] or wet_land(p)<.8 or road_dist(p)<1.3 or occupied(p,.79):continue
		add_fixed(choose(["appletree","grain","squash"]),p)
	for pair in [["appletree",-14.,-11.],["grain",12.,-10.],["squash",-7.,-17.]]:
		var p=nearest_free(Vector2(pair[1],pair[2]),.58)
		add_fixed(pair[0],p)
	rng.state=before
