extends Node3D
## The boots and tunic are printed on separate rigid leaves and hinge at the hip.
var art
var game
var rig:Node3D
var coat:MeshInstance3D
var boots:=[]
var held:MeshInstance3D
var lamp:MeshInstance3D
var shadow:MeshInstance3D
var visible_id:=""
var hand_id:=""
var glow_id:=""
var footline:=0.109
var step:=0.0
var turn:=1.0
var back:=false
var height:=1.69
var width:=1.0
var lens:OmniLight3D
var blink:=0.0
var heading:=Vector2.DOWN
var body_color=Color.WHITE
const CUT=[0.108,0.122,0.073,0.098,0.098,0.095,0.092,0.102,0.084,0.077,0.105,0.079]
const SPLITS=[0.539,0.512,0.51,0.50,0.512,0.51,0.52,0.515,0.49,0.506,0.53,0.538]
func setup(pal,sim):
	art=pal
	game=sim
	shadow=art.ao(self,1.52,0.82)
	rig=Node3D.new()
	add_child(rig)
	coat=art.cutout("cast0",height,rig)
	for i in 2:
		var leg=art.cutout("cast0",height,rig)
		boots.append(leg)
	held=art.cutout("tools0",0.73,rig)
	lamp=art.cutout("tools11",0.46,rig)
	lens=OmniLight3D.new()
	lens.light_color=Color("ffa849")
	lens.omni_range=6.6
	lens.omni_attenuation=1.3
	lens.shadow_enabled=false
	add_child(lens)
	change_skin(false)

func change_skin(away:bool):
	visible_id=("backs" if away else "cast")+str(game.s.hero)
	back=away
	width=art.aspect(visible_id)*height
	footline=CUT[game.s.hero]
	var split=SPLITS[game.s.hero] if not away else 0.50
	coat.material_override=art.mat(visible_id)
	coat.scale=Vector3(width,height*(1.0-footline),1)
	coat.set_instance_shader_parameter("trim",Vector4(0,0,1.0,1.0-footline))
	coat.position=Vector3(0,footline*height-0.003,0.012)
	for i in 2:
		var b=boots[i]
		b.material_override=art.mat(visible_id)
		var w=split if i==0 else 1.0-split
		b.set_instance_shader_parameter("trim",Vector4(0 if i==0 else split,1.0-footline-0.032,w,footline+0.032))
		b.scale=Vector3(w*width,height*(footline+0.032),1)

func update_frame(delta:float,time:float,angle:float,menu:bool):
	var s=game.s
	var loc=s.pos
	position=Vector3(loc.x,game.ground_height(loc)+0.018,loc.y)
	rotation.y=angle
	var direction=s.face.rotated(angle)
	if direction.length()>0.01:heading=direction
	if absf(heading.x)>0.09: turn=signf(heading.x)
	var from_back=heading.y< -0.36
	if back!=from_back or visible_id!=("backs" if from_back else "cast")+str(s.hero):change_skin(from_back)
	var speed=clampf(game.motion.length()/4.25,0,1)
	if menu or game.afloat():speed=0
	step=move_toward(step,speed,delta*10)
	var phase=game.walk_cycle
	var bob=absf(sin(phase))*0.049*step
	var action=1.0-clampf(game.swing/0.43,0,1)
	var arc=sin(action*PI)
	var shift=arc*arc
	rig.position=Vector3(turn*shift*0.116,0.004+bob+game.dodge*0.4,0.0)
	rig.rotation=Vector3(-0.24,0.0,-0.058*sin(phase)*step-0.109*turn*shift-game.dodge*turn*1.1+0.012*sin(time*2.14))
	rig.scale.x=turn
	coat.position.y=footline*height-0.003+0.012*sin(time*2.14)*(1-step)
	var lit_lamp=game.lamp_lit()
	var detail=Vector4(0,0,1,0.10+0.13*float(lit_lamp))
	coat.set_instance_shader_parameter("detail",detail)
	var white=clampf(game.hurt*2.1,0,0.65)
	coat.set_instance_shader_parameter("dye",Vector4(1,1,1,white))
	var split=SPLITS[s.hero] if not back else 0.5
	for i in 2:
		var f=boots[i]
		var side=-1 if i==0 else 1
		var stride=sin(phase+i*PI)*step
		f.position=Vector3(width*(split-1.0 if i==0 else split)*0.5+stride*0.078,-bob*0.64+maxf(0.0,cos(phase+i*PI))*0.085*step,side*0.008)
		f.rotation.z=-stride*0.26
		f.set_instance_shader_parameter("detail",detail)
	var w=game.weapon if (game.swing>0 or not game.fishing.is_empty()) else game.equip_id("hand")
	if w=="":held.visible=false
	else:
		held.visible=true
		if hand_id!=w:
			hand_id=w
			var stamp=game.book.items[w].icon
			held.material_override=art.mat(stamp)
			var h=1.09 if w in ["rod","spear","staff","bow","sword"] else 0.82
			held.scale=Vector3(h*art.aspect(stamp),h,1)
		held.position=Vector3(0.445+0.20*shift,0.36-0.075*shift,0.049 if back else 0.076)
		held.rotation.z=-0.20+0.085*sin(phase)*step+sin(action*TAU)*arc*.93
	lamp.visible=lit_lamp
	if lit_lamp:
		var light=game.equip_id("light")
		if glow_id!=light:
			glow_id=light
			var stamp=game.book.items[light].icon
			var h=0.54 if light=="lantern" else 0.93
			lamp.material_override=art.mat(stamp)
			lamp.scale=Vector3(art.aspect(stamp)*h,h,1)
		lamp.position=Vector3(-width*0.40,0.24,0.095)
		lamp.rotation.z=0.13*sin(phase)*step
		lamp.set_instance_shader_parameter("detail",Vector4(0,0,1,0.91))
	var has_glow=s.glow>0
	lens.visible=lit_lamp or has_glow or (s.hero==11 and not s.level and game.night())
	if lens.visible:
		lens.position=Vector3(-0.35*turn,1.43,0.58)
		lens.light_color=Color("91dfff" if has_glow or not lit_lamp else "ffad55")
		lens.omni_range=7.5 if glow_id=="lantern" or has_glow else 5.8
		lens.light_energy=2.35+0.115*sin(time*8.3)
