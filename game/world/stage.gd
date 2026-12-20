extends Node3D
## Live game stage, also used as the cover. No background capture is used in gameplay.
const Scenery=preload("res://world/scenery.gd")
const Fauna=preload("res://world/fauna.gd")
const Puppet=preload("res://world/puppet.gd")
const Rigging=preload("res://world/rigging.gd")
const GroundShader=preload("res://shaders/meadow.gdshader")
const FocusShader=preload("res://shaders/tilt.gdshader")
var game
var art
var settings
var scenery
var floor_mat:ShaderMaterial
var env:Environment
var lens:Camera3D
var sun:DirectionalLight3D
var character
var rigging
var fixed:={}
var beasts:={}
var patches:={}
var light_pool:=[]
var visible_lights:=[]
var worldroot:Node3D
var layer:CanvasLayer
var focus:ShaderMaterial
var rendered_at=Vector2.INF
var clean_rev:=-1
var anchor:=Vector2.ZERO
var zoom:=1.0
var angle:=0.0
var now:=0.0
var shade_time:=0.0
var dirty:=true
var hovered:=0
var menu:=false
var cover_time:=0.0
var day_strength:=1.0
var fx_air:=[]
var lightning:=0.0
var check_stream:=0.0
var hero_center:=Vector2.ZERO
var origin:=Vector2.ZERO
var shadow_budget:=22
var refresh:=0.0
var smooth_range:=0.0
var muted:=false
var framing:=0
var last_flash:={}

func setup(a,g,config:Dictionary):
	art=a
	game=g
	settings=config
	scenery=Scenery.new(a,g)
	lens=Camera3D.new()
	add_child(lens)
	lens.near=0.14
	lens.far=155
	lens.fov=23
	lens.current=true
	env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("efd99f")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ffe8d0")
	env.ambient_light_energy=0.75
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=1.0
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=35.0
	env.fog_depth_end=64.0
	env.fog_depth_curve=1.48
	env.fog_density=0.72
	env.fog_light_energy=0.94
	env.fog_sky_affect=0.0
	env.glow_enabled=true
	env.glow_intensity=0.32
	env.glow_bloom=0.0
	env.glow_hdr_threshold=1.08
	lens.environment=env
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.shadow_enabled=true
	sun.shadow_opacity=0.90
	sun.light_angular_distance=0.0
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=55
	sun.shadow_bias=0.07
	sun.shadow_normal_bias=0.36
	sun.shadow_blur=1.65
	sun.light_color=Color("ffe7bb")
	sun.rotation_degrees=Vector3(-51,-37,0)
	var ground=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(270,270)
	ground.mesh=plane
	floor_mat=ShaderMaterial.new()
	floor_mat.shader=GroundShader
	floor_mat.set_shader_parameter("grain",art.noise)
	ground.material_override=floor_mat
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	character=Puppet.new()
	add_child(character)
	character.setup(art,game)
	rigging=Rigging.new()
	add_child(rigging)
	rigging.setup(art)
	for i in 11:
		var point=OmniLight3D.new()
		point.light_color=Color("ffb456")
		point.omni_range=5.6
		point.omni_attenuation=1.29
		point.shadow_enabled=false
		point.visible=false
		add_child(point)
		light_pool.append(point)
	layer=CanvasLayer.new()
	layer.layer=2
	add_child(layer)
	var screen=ColorRect.new()
	screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(screen)
	focus=ShaderMaterial.new()
	focus.shader=FocusShader
	screen.material=focus
	game.changed_world.connect(invalidate)
	game.flash.connect(flash)
	invalidate()
	quality()
	reset_stage()

func quality():
	var rank=settings.quality
	if get_viewport()!=null:
		get_viewport().msaa_3d=[0,1,2][rank]
		get_viewport().scaling_3d_scale=[0.80,1.0,1.0][rank]
		get_viewport().positional_shadow_atlas_size=2048
	env.glow_enabled=rank>0
	sun.shadow_enabled=true
	sun.shadow_blur=1.45 if rank==0 else 2.05
	focus.set_shader_parameter("amount",settings.tilt)
	RenderingServer.directional_shadow_atlas_set_size([2048,4096,4096][rank],true)

func invalidate():
	# Old map coordinates can fall behind the new camera on a layer change.
	fx_air.clear()
	lightning=0.
	dirty=true

func reset_stage():
	if is_instance_valid(worldroot):
		remove_child(worldroot)
		worldroot.queue_free()
	worldroot=Node3D.new()
	add_child(worldroot)
	fixed.clear()
	beasts.clear()
	patches.clear()
	visible_lights.clear()
	for l in light_pool:l.visible=false
	floor_mat.set_shader_parameter("cave",bool(game.s.level))
	floor_mat.set_shader_parameter("ocean",game.at_sea())
	floor_mat.set_shader_parameter("islands",PackedVector3Array(game.ISLANDS))
	floor_mat.set_shader_parameter("planing",0.)
	rigging.clear()
	floor_mat.set_shader_parameter("seed_offset",game.phase_seed)
	floor_mat.set_shader_parameter("frost",float(game.season()==1))
	floor_mat.set_shader_parameter("summer",float(game.season()==3))
	floor_mat.set_shader_parameter("spring",float(game.season()==2))
	for x in game.world.bridges:scenery.bridge(x,worldroot)
	character.change_skin(false)
	dirty=false
	anchor=game.s.pos
	angle=game.s.angle
	zoom=game.s.zoom
	rendered_at=Vector2.INF
	clean_rev=-1
	refresh=0
	check_stream=0
	lightning=0

func flash(kind:String,p:Vector2,value:String):
	if kind=="thunder":lightning=1.0
	if kind=="build":
		for patch in patches.keys():
			if (Vector2(patch)+Vector2.ONE*.5).distance_to(p/6.)<1.38:
				patches[patch].queue_free()
				patches.erase(patch)
	if kind in ["chop","harvest","build"]:
		for o in game.around(p,0.22):
			if fixed.has(o.id):fixed[o.id].tilt=0.24
	if kind in ["chop","pain","hit","mine","build","spark","frost","win","dash","swipe","heal","harvest","leaf","vanish","splash","wave","ward","blink","thunder","shade","dawn","talent"]:
		fx_air.append({"k":kind,"p":p,"value":value,"t":0.0})

func _light_scene(dt:float):
	var s=game.s
	var sunlit=game.daylight() if not s.level else 0.0
	if menu:sunlit=0.98
	day_strength=sunlit
	var sunset=(1.0-absf(2.0*sunlit-1.0))*float(not s.level)
	var wet=float(not s.level and s.weather in [1,3] and not menu)
	var snow=float(not s.level and (game.region(s.pos)==2 or game.season()==1))
	var bright=Color("fff1d9").lerp(Color("dce8fa"),snow)
	if game.region(s.pos)==3 and not s.level: bright=Color("ffdda4")
	var night=Color("64649a") if s.level else Color("697eb0")
	env.ambient_light_color=night.lerp(bright.lerp(Color("e2ada0"),sunset*0.54),sunlit)
	env.ambient_light_energy=lerpf(0.28 if s.level else 0.36,0.49-0.05*wet,sunlit)
	sun.light_color=Color("8eabec").lerp(Color("ffeacb").lerp(Color("ff9a46"),sunset),sunlit)
	sun.light_energy=lerpf(0.16 if s.level else 0.25,1.28-0.79*wet,sunlit)
	sun.rotation_degrees=Vector3(-46+sunset*15,-38+game.hour()*18,0)
	var fog_day=Color("ebcc98").lerp(Color("e4f1ff"),snow)
	fog_day=fog_day.lerp(Color("8faaa6"),wet)
	fog_day=fog_day.lerp(Color("e8a36f"),sunset*0.66)
	env.fog_light_color=Color("201b35" if s.level else "23304e").lerp(fog_day,sunlit)
	env.fog_depth_begin=lerpf(30.0,35.2,sunlit)*zoom
	env.fog_depth_end=(53.0 if s.weather==5 or s.level else 63.0)*zoom
	env.fog_density=0.82 if s.weather==5 else 0.74
	env.fog_light_energy=0.95
	env.background_color=env.fog_light_color
	floor_mat.set_shader_parameter("damp",wet)
	focus.set_shader_parameter("hit",game.hurt*2.1)
	focus.set_shader_parameter("fear",maxf(0.0,1.0-s.mind/(game.hero[4]*0.35)))
	focus.set_shader_parameter("cold",clampf((6-s.temp)/10,0,1))
	focus.set_shader_parameter("night",1.-sunlit)
	focus.set_shader_parameter("throb",lightning)
	lightning=move_toward(lightning,0.0,dt*1.95)

func camera_move(dt:float,immediate:=false):
	var s=game.s
	var center=s.pos
	var yaw=s.angle
	var magnify=s.zoom
	if menu:
		magnify=0.85
		yaw=-0.32+0.075*sin(now*0.12)
		center=s.pos+Vector2(-3.95,-0.32).rotated(-yaw)
	elif game.boss_close and game.world.mobs.has(game.boss_close):
		var b=game.world.mobs[game.boss_close]
		var gap=b.p-s.pos
		var weight=1.0-smoothstep(10.5,18.0,gap.length())
		center+=gap.limit_length(6.0)*.31*weight
		magnify+=.092*weight
	if immediate:
		angle=yaw
		zoom=magnify
		anchor=center
	else:
		angle=lerp_angle(angle,yaw,1.0-exp(-dt*8.6))
		zoom=lerpf(zoom,magnify,1.-exp(-dt*7.8))
		anchor=anchor.lerp(center,1.-exp(-dt*9.25))
	var shake=game.hurt*settings.shake*0.42
	var rad=deg_to_rad(32.0)+(zoom-1)*0.12
	var target=Vector3(anchor.x+shake*sin(now*111),0.63+game.ground_height(anchor)*0.47,anchor.y+shake*cos(now*140))
	var distance=29.4*zoom
	lens.position=target+Vector3(sin(angle)*cos(rad),sin(rad),cos(angle)*cos(rad))*distance
	lens.look_at(target)
	origin=anchor
	hero_center=project(s.pos,1.0)

func project(p:Vector2,h:=0.0)->Vector2:
	return lens.unproject_position(Vector3(p.x,h,p.y))
func in_front(p:Vector2,h:float,radius:=0.)->bool:
	var camera=lens.global_transform
	return (camera.origin-Vector3(p.x,h,p.y)).dot(camera.basis.z)>lens.near+radius+.02
func world_point(cursor:Vector2) -> Vector2:
	var r=lens.project_ray_origin(cursor)
	var d=lens.project_ray_normal(cursor)
	var w=r+d*(-r.y/d.y)
	var loc=Vector2(w.x,w.z)
	if game.bridge_near(loc)!=1000:
		w=r+d*((game.ground_height(loc)-r.y)/d.y)
		loc=Vector2(w.x,w.z)
	return loc

func draw_frame(dt:float):
	now+=dt
	var was_dirty=dirty
	if dirty:reset_stage()
	camera_move(dt,was_dirty or clean_rev<0)
	_light_scene(dt)
	check_stream-=dt
	refresh-=dt
	if rendered_at.distance_squared_to(anchor)>1.44 or check_stream<=0.0 or clean_rev!=game.world_rev:
		var full=refresh<=0 or clean_rev!=game.world_rev or rendered_at.distance_squared_to(anchor)>1.44
		update_visibility(full)
		check_stream=0.2
		if full:refresh=0.68
	animate_fixed(dt)
	advance_mobs(dt)
	character.update_frame(dt,now,angle,menu)
	rigging.advance(game,character,floor_mat,now,dt,angle)
	for i in range(fx_air.size()-1,-1,-1):
		fx_air[i].t+=dt
		if fx_air[i].t>1.45:fx_air.remove_at(i)

func update_visibility(full:bool):
	var vis={}
	var origin3=Vector3(anchor.x,0,anchor.y)
	if full:
		visible_lights.clear()
		for o in game.around(anchor,27.6*zoom+2.5):
			if not in_frustum(o.p,o.h):continue
			if o.k=="fishspot" and o.ready>game.s.time:continue
			vis[o.id]=true
			if fixed.has(o.id):
				var old=fixed[o.id]
				var update=old.rev!=o.rev or old.k!=o.k or (old.inactive and o.ready<=game.s.time)
				if o.k=="farm" and o.finish>0 and old.get("ripe",false)!=(o.finish<=game.s.time):update=true
				if update:
					old.root.queue_free()
					fixed.erase(o.id)
			if not fixed.has(o.id):
				var root=Node3D.new()
				worldroot.add_child(root)
				root.position=Vector3(o.p.x,0.006,o.p.y)
				var look=scenery.static_piece(o,root)
				look.o=o
				look.ripe=o.get("finish",1e15)<=game.s.time
				fixed[o.id]=look
			var data=fixed[o.id]
			if data.light or o.get("burn",0)>0:visible_lights.append(data)
		for key in fixed.keys():
			if not vis.has(key):
				fixed[key].root.queue_free()
				fixed.erase(key)
		visible_lights.sort_custom(func(a,b):return a.o.p.distance_squared_to(anchor)<b.o.p.distance_squared_to(anchor))
		update_decor()
		rendered_at=anchor
		clean_rev=game.world_rev
	vis.clear()
	for m in game.world.mobs.values():
		if m.p.distance_squared_to(anchor)>pow(29*zoom+2,2) or not in_frustum(m.p,m.h): continue
		vis[m.id]=true
		if beasts.has(m.id):
			if is_equal_approx(beasts[m.id].h,m.h):continue
			beasts[m.id].root.queue_free()
			beasts.erase(m.id)
		var n=Node3D.new()
		worldroot.add_child(n)
		n.position=Vector3(m.p.x,0,m.p.y)
		var picture=game.appearance(m)
		var shape=Fauna.new()
		n.add_child(shape)
		shape.setup(art,m,picture,m.k in game.Almanac.FLY)
		var w=art.aspect(picture)*m.h
		var pad=art.ao(n,w*1.13,w*0.54)
		beasts[m.id]={"root":n,"shape":shape,"shadow":pad,"o":m,"name":picture,"h":m.h,"w":w,"stride":0.0}
	for id in beasts.keys():
		if not vis.has(id):
			beasts[id].root.queue_free()
			beasts.erase(id)

func in_frustum(p:Vector2,h:float)->bool:
	var pixel=project(p)
	var m=clampf(78.0*h,216,495)
	return pixel.x>=-m and pixel.x<=1600+m and pixel.y>=-180 and pixel.y<=900+m+70

func animate_fixed(dt:float):
	var middle=hero_center
	var boss=game.world.mobs.get(game.boss_close,{})
	var boss_xy=project(boss.p,boss.h*.45) if not boss.is_empty() else Vector2.ZERO
	for id in fixed:
		var look=fixed[id]
		var root=look.root
		var o=look.o
		if look.facing:root.rotation.y=angle
		if look.tilt>0:
			look.tilt=maxf(0.0,look.tilt-dt)
			root.rotation.z=sin(look.tilt*28)*0.44*look.tilt
		if o.k in ["drop","fishspot","buoy","flotsam"]:root.position.y=0.065+sin(now*2.7+o.v)*0.051
		if o.k in ["buoy","flotsam"]:root.rotation.z=.072*sin(now*2.46+o.v)
		var mark=id==hovered or (id==game.target_id and not menu)
		var hide=false
		if not menu and look.h>1.08 and o.p.distance_squared_to(game.s.pos)<72.:
			var a=project(o.p)
			var b=project(o.p,look.h)
			var across=absf(middle.x-lerpf(a.x,b.x,0.5))<look.w*28.5/zoom+30
			hide=across and a.y>middle.y+38/zoom and b.y<middle.y+38
		if not hide and not boss.is_empty() and look.h>1.04 and o.p.distance_squared_to(boss.p)<58:
			var foot=project(o.p)
			var top=project(o.p,look.h)
			hide=absf(foot.x-boss_xy.x)<look.w*31.0/zoom+65 and foot.y>boss_xy.y+12 and top.y<boss_xy.y+54
		if look.shade!=hide or look.enlarge!=mark:
			look.shade=hide
			look.enlarge=mark
			for f in look.faces:f.set_instance_shader_parameter("detail",Vector4(look.wind,0.82 if mark else 0.0,1.0,look.glow))
		if hide or look.get("veil",0.0)>0:
			look.veil=move_toward(look.get("veil",0.0),0.84 if hide else 0.0,dt*7.5)
			for m in root.get_children():
				if m is MeshInstance3D and m.mesh!=art.footprint:m.transparency=look.veil
	for i in light_pool.size():
		var l=light_pool[i]
		l.visible=i<visible_lights.size()
		if not l.visible:continue
		var look=visible_lights[i]
		var k=look.k
		var fp=k in game.FIRES
		var cottage=k in ["inn","hut","homehut"]
		var energy=3.65 if fp else (2.7 if cottage else 2.1)
		l.position=look.root.position+Vector3(0,1.18 if fp else 1.58,look.h*0.45 if cottage else 0.24)
		l.omni_range=7.3 if k in ["hearth","tower"] else 5.5
		l.light_energy=energy*(1.0-day_strength*(0.79 if fp else 0.93))*(1.+(0.08 if fp else 0.025)*sin(now*8.6+i*0.45))
		l.light_color=Color("ff9a3d") if fp else Color("ffb556")

func advance_mobs(dt:float):
	for id in beasts:
		var data=beasts[id]
		var m=data.o
		var n=data.root
		n.position=n.position.lerp(Vector3(m.p.x,game.ground_height(m.p)+0.014,m.p.y),1.0-exp(-dt*21))
		n.rotation.y=angle
		data.shape.advance(m,dt,now,angle,hovered==id)

func update_decor():
	const PATCH=6.0
	var c=Vector2i((anchor/PATCH).floor())
	var radius=ceili(zoom*4.2)
	var stay={}
	for cx in range(c.x-radius,c.x+radius+1):
		for cy in range(c.y-radius,c.y+radius+1):
			var index=Vector2i(cx,cy)
			var p=Vector2(cx+0.5,cy+0.5)*PATCH
			if not in_frustum(p,5):continue
			stay[index]=1
			if patches.has(index):continue
			var n=Node3D.new()
			worldroot.add_child(n)
			patches[index]=n
			var rnd=RandomNumberGenerator.new()
			rnd.seed=game.s.seed+524287*cx+399173*cy
			for j in (6 if not game.s.level else 4):
				var at=p+Vector2(rnd.randf_range(-3,3),rnd.randf_range(-3,3))
				var zone=game.region(at)
				if game.traveling() and at.distance_to(game.s.voyage.base)<6.2:continue
				var d=game.wet_land(at)
				var road=game.road_dist(at)
				if road<0.92 or d<0.04 or game.bridge_near(at)!=1000 or at.distance_to(Vector2(0,0.8))<2.05:continue
				if not game.closest_kind(["inn","hut","tower","gate","warp","homehut","mill","glass"],at,1.8,false).is_empty():continue
				if not game.closest_kind(["shrine"],at,5.8,false).is_empty():continue
				var too_close=false
				for o in game.around(at,1.41):
					if o.built and at.distance_to(o.p)<maxf(.91,o.r+.56):
						too_close=true
						break
				if too_close:continue
				var h=rnd.randf_range(0.41,0.93)
				var index_id=rnd.randi_range(4,7)
				var roll=rnd.randf()
				var cross=false
				var special=""
				if zone==7:
					if d<1.42:special="tide10" if roll<.58 else "tide11"
					else:special="tide9" if roll<.72 else "tide10"
					h*=.89
					cross=roll<.38
				elif zone==6:
					index_id=14
					h*=rnd.randf_range(0.25,0.81)
					cross=true
				elif at.y < -7.3 and at.y>-18.7 and abs(at.x)<12.8 and roll<0.24:
					index_id=rnd.randi_range(8,11)
					h=rnd.randf_range(0.63,1.21)
				elif zone==3:
					if roll<0.32:
						index_id=0
						h=rnd.randf_range(0.72,2.24)
						cross=true
					elif roll<0.55:
						special="flora13"
						h=rnd.randf_range(1.15,2.75)
					else:index_id=7
				elif zone==2 or game.season()==1:
					if roll<0.15:
						index_id=2
						cross=true
						h*=1.7
					elif roll<0.18:
						index_id=13
						h=1.5
					else:
						special="flora8"
						h*=0.64
				elif d<1.23 and roll<0.61:special="flora5"
				elif zone==1 and roll<0.17:
					index_id=12
					h=rnd.randf_range(1.2,3.1)
					cross=true
				elif roll<0.145:
					index_id=[1,3][rnd.randi()%2]
					h*=1.63
					cross=true
				elif roll>0.96 and at.length()>20:
					index_id=3
					h=.97
				if index_id in [4,5,6,7] and special=="":
					h*=0.82
				if at.distance_to(Vector2.ZERO)<6.0:h*=0.73
				var uid=special if special!="" else "decor"+str(index_id)
				var pt=Vector3(at.x,0.003,at.y)
				var rot=rnd.randf_range(-0.84,0.84)
				var stamp=art.cutout(uid,h,n,pt,rot)
				if cross:art.cutout(uid,h*0.96,n,pt,rot+PI*0.5,0.84)
				stamp.set_instance_shader_parameter("detail",Vector4(0.013 if not cross else 0.0,0,1,0))
				if h>0.47:art.ao(n,h*art.aspect(uid)*1.27,h*0.89,pt)
	for index in patches.keys():
		if not stay.has(index):
			patches[index].queue_free()
			patches.erase(index)

func hit_test(cursor:Vector2) -> int:
	var winner=0
	var best=10000.
	for group in [fixed,beasts]:
		for id in group:
			var item=group[id]
			if item.get("k","")=="crag":continue
			var o=item.o
			if o.get("fringe",false):continue
			if item.get("inactive",false) and o.k not in ["berry","appletree"]:continue
			if not item.root.visible:continue
			var p=o.p
			var elevation=game.ground_height(p)
			if item.has("shape"):elevation+=item.shape.position.y
			var floor_point=project(p,elevation)
			var top=project(p,elevation+item.h)
			var h=maxf(14.0,floor_point.y-top.y)
			var w=maxf(22,item.w*65/zoom)
			var mx=lerpf(top.x,floor_point.x,0.52)
			var dy=absf(cursor.y-(floor_point.y-h*0.46))
			var dx=absf(mx-cursor.x)
			if dx>w*0.5+7 or dy>h*0.56+9:continue
			var score=dx/(w+0.1)+dy/(h+0.1)+maxf(0,h-95)*0.001+o.p.distance_to(game.s.pos)*0.012
			if dx<20 and abs(cursor.y-floor_point.y)<22:score-=0.24
			if item.get("shade",false):score+=0.26
			if item.has("shape") and game.dangerous(o):score-=0.25
			if score<best:
				best=score
				winner=id
	return winner
