extends RefCounted
## Folded structures, placed at measured height on the same x/z plane as movement.
var art
var game
const WOODS=["c78c4f","dea462","cb854b","cd9452","dda363","d89d58"]
const TILES=["b73823","d6502c","c33a25","c94726","d4572f"]
const SNOW=["fcf0d6","e4ecf2","d5e2ec","faf7ed"]
func _init(a,g):
	art=a
	game=g

func rail(root:Node3D,p:Vector3,q:Vector3,w:float,h:float,c:String):
	var v=q-p
	return art.box(root,(p+q)*0.5,Vector3(w,h,v.length()+0.016),c,0,Vector3(-atan2(v.y,absf(v.z)),0,0))

func bridge(x:float,root:Node3D):
	var arch=Node3D.new()
	root.add_child(arch)
	arch.position=Vector3(x,0,game.river(x))
	var last=Vector3.ZERO
	for i in 16:
		var z=float(i)/15*5.3-2.65
		var v=Vector3(0.0,0.54*(1.0-pow(z/2.65,2)),z)
		if i>0:
			var plank=rail(arch,last-Vector3(0,0.058,0),v-Vector3(0,0.058,0),2.21,0.127,WOODS[i%WOODS.size()])
			plank.scale.z-=0.028
			for sign_x in [-1,1]:
				var offset=Vector3(1.088*sign_x,0.031,0)
				rail(arch,last+offset,v+offset,0.11,0.24,"99371e")
				rail(arch,last+offset+Vector3.UP*0.54,v+offset+Vector3.UP*0.54,0.116,0.12,"e4b869")
				rail(arch,last+offset+Vector3.UP*0.43,v+offset+Vector3.UP*0.43,0.075,0.117,"ac311c")
				if i%3==0:
					art.dot(arch,v+Vector3(0.85*sign_x,0.0075,0),0.058,"664127")
		if i%3==0:
			for sign_x in [-1,1]:
				art.box(arch,v+Vector3(1.08*sign_x,0.27,0),Vector3(.14,.84,.17),"ab321e")
				art.box(arch,v+Vector3(1.08*sign_x,0.696,0),Vector3(.19,.108,.22),"ffcd72")
		last=v
	art.ao(arch,3.15,6.0)

func cottage(root:Node3D,o:Dictionary,face:String) -> Array:
	var h=o.h
	var w=art.aspect(face)*h
	var half=w*0.5
	var d=h*0.56
	var snow=face=="village1"
	var list=[]
	var ochre="935132" if snow else "f3c986"
	# A thicker folded back for the facade, with separate layered eaves and corner beams.
	art.box(root,Vector3(0,0.239*h,0),Vector3(w*0.826,h*0.475,d*0.99),ochre)
	for side in [-1,1]:
		var panel=art.cutout(face,h,root,Vector3(0,0,side*(0.5*d+0.018)),0 if side>0 else PI)
		list.append(panel)
		for end in [-1,1]:
			art.box(root,Vector3(side*w*0.416,h*0.237,end*d*0.425),Vector3(0.065,h*0.47,0.08),"693b25")
		art.box(root,Vector3(side*w*0.42,h*0.268,0),Vector3(0.07,h*0.195,d*0.33),"542f24")
		var glass=art.box(root,Vector3(side*w*0.435,h*0.268,0),Vector3(0.047,h*0.147,d*0.26),"ffba46",3)
		art.box(root,Vector3(side*w*0.45,h*0.268,0),Vector3(0.014,0.038,d*0.31),"723521")
		art.box(root,Vector3(side*w*0.45,h*0.268,0),Vector3(0.014,h*0.16,0.039),"723521")
		var rise=h*(0.355 if snow else 0.423)
		var span=half*0.97
		var pitch=atan2(rise,span)
		var len=sqrt(span*span+rise*rise)
		var edge=0.475*h
		var center=Vector3(side*span*0.5,edge+rise*0.5,0)
		art.box(root,center,Vector3(len,0.095,d*1.04),"523222",0,Vector3(0,0,-side*pitch))
		for i in 6:
			var t=(i+0.5)/6.0
			var a=Vector3(side*t*span,edge+rise*(1.0-t)+0.072,0)
			art.box(root,a,Vector3(len/5.88,0.058,d*1.055),SNOW[i%4] if snow else TILES[i%5],0,Vector3(0,0,-side*pitch))
			if i%2==0:
				art.box(root,a+Vector3(side*0.052,0.024,0),Vector3(0.037,0.02,d*1.057),"ef9560" if not snow else "fdf8ee",0,Vector3(0,0,-side*pitch))
	art.box(root,Vector3(w*0.225,h*0.754,0.0),Vector3(w*0.14,h*0.34,w*0.12),"98472b")
	art.box(root,Vector3(w*0.225,h*0.934,0.0),Vector3(w*0.18,h*0.053,w*0.17),"c58955" if not snow else "fffcf7")
	art.box(root,Vector3(0,0.05,d*0.56),Vector3(w*0.4,0.1,0.34),"764126")
	return list

func folded(root:Node3D,icon:String,h:float,angle:float,cross:float=1.0,base:=0.0) -> Array:
	var a=art.cutout(icon,h,root,Vector3(0,base,0),angle)
	var b=art.cutout(icon,h*0.985,root,Vector3(0,base+0.005,0),angle+PI*0.5,cross)
	return [a,b]

func wall(root:Node3D,o:Dictionary):
	for x in [-0.53,0.53]:
		art.box(root,Vector3(x,0.505,0),Vector3(.125,1.04,.13),"8f4928")
		art.box(root,Vector3(x,1.06,0),Vector3(.16,.08,.16),"d79048")
	for y in [0.32,0.78]:
		art.box(root,Vector3(0,y,0.03),Vector3(1.19,0.16,0.105),"c07137")

func static_piece(o:Dictionary,root:Node3D) -> Dictionary:
	var name=game.appearance(o)
	var k=o.k
	var h=o.h
	var inactive=o.ready>game.s.time and game.book.flora.has(k)
	var tint=Color.WHITE
	var yaw=rand_angle(o.v)
	var wind=0.0
	var glow=0.0
	var wide=1.0
	var faces=[]
	var base=0.0
	var turn=o.get("turn",0)*PI*0.25
	var facing=false
	var smoke=false
	var light=false
	var is_tree=k in ["tree","fir","blossom","palm","appletree"]
	var jitter=0.88+(o.v%100)/450.0
	if is_tree:h*=jitter
	if inactive and k=="appletree":name="trees4"
	elif inactive and k!="berry":
		if k in ["ore","rock","crystal","ice"]:name="flora8"
		elif k=="hive":name="village10"
		else:name="flora4"
		h=minf(0.33,h*0.33)
		tint=Color(0.73,0.63,0.55)
	if k in ["beaconhouse","boathouse","shipbell","buoy","flotsam","reef","lifering"]:
		if k in ["beaconhouse","reef","flotsam","buoy"]:faces=folded(root,name,h,yaw*.44,.68)
		else:
			facing=true
			faces=[art.cutout(name,h,root)]
		light=k in ["beaconhouse","boathouse","shipbell","buoy"]
		glow=.21 if light else 0.
	elif k in ["inn","hut","homehut","barn"]:
		root.rotation.y=turn if k in ["homehut","barn"] else sin(o.v*7.1)*0.33
		faces=cottage(root,o,name)
		smoke=k!="barn"
		light=k!="barn"
	elif is_tree:
		wind=0.008
		faces=folded(root,name,h,yaw,0.83)
	elif k in ["rock","ore","crystal","ice","crag","gate","exit"]:
		faces=folded(root,name,h,yaw,0.71)
		glow=0.21 if k=="crystal" else 0.0
	elif k in ["tower","tent","shrine","forge","pot","stall","warp","well","nest"]:
		root.rotation.y=turn
		if k in ["tower","shrine"]:
			faces=folded(root,name,h,yaw*0.4,0.72)
		else:faces=[art.cutout(name,h,root,Vector3.ZERO,yaw*0.58)]
		if k=="tower":light=game.s.won or o.has("watch")
		if k=="warp":glow=0.26
	elif k in ["fire","hearth"]:
		root.rotation.y=turn
		if o.fuel>0:
			faces=folded(root,name,h,yaw,0.82)
			light=true
			glow=0.72
			smoke=true
		else:
			faces=[art.cutout("stock3" if k=="fire" else "flora8",h*0.48,root)]
			tint=Color(0.58,0.49,0.48)
		if k=="hearth":
			for i in 9:
				var p=Vector3(cos(i*TAU/9.0)*.52,0.10,sin(i*TAU/9.0)*.52)
				var b=art.dot(root,p,.33,["776452","9e856b","786c5e"][i%3])
				b.scale.y*=.75
	elif k=="fishspot":
		facing=true
		base=0.07
		h=0.46
		faces=[art.cutout(name,h,root,Vector3(0,base,0))]
	elif k=="drop":
		facing=true
		faces=[art.cutout(name,h,root,Vector3(0,0.085,0))]
		glow=0.09
	elif k=="wall":
		root.rotation.y=turn
		wall(root,o)
	elif k=="farm":
		root.rotation.y=turn
		art.box(root,Vector3(0,.065,0),Vector3(1.4,.15,1.16),"694126")
		for i in [-1,1]:
			art.box(root,Vector3(i*.72,.12,0),Vector3(.10,.24,1.31),"925031")
			art.box(root,Vector3(0,.12,i*.61),Vector3(1.4,.24,.08),"b76833")
		if o.finish>0:
			for i in 4:faces.append(art.cutout(game.book.items[o.work].icon if o.finish<=game.s.time and game.book.items.has(o.work) else "flora7",0.58,root,Vector3((i%2-.5)*.62,.15,(-.5+floor(i/2.0))*.48)))
	elif k in ["door","masonry"]:
		root.rotation.y=turn
		for z in [-.056,.056]:
			faces.append(art.cutout(name,h,root,Vector3(0,0,z),0))
		if k=="door":
			for side in [-1,1]:art.box(root,Vector3(side*.72,.73,0),Vector3(.14,1.46,.17),"8b482b")
	elif k in ["rodpole","fountain","scarecrow","mill","apiary","glass","aviary"]:
		root.rotation.y=turn
		faces=folded(root,name,h,0,.72 if k in ["apiary","glass","fountain"] else .45)
		if k in ["rodpole","fountain"]:glow=.22
	elif k=="lamp":
		faces=[art.cutout(name,h,root,Vector3.ZERO,turn)]
		glow=0.19
		light=true
	elif k in ["grass","sapling","berry","flower","carrot","mush","cactus","reed","sprout","squash","grain"]:
		wind=0.041 if k in ["grass","reed","flower","sapling"] else 0.013
		h*=jitter
		if k in ["grass","reed","berry","mush"]:faces=folded(root,name,h,yaw,0.72)
		else:faces=[art.cutout(name,h,root,Vector3.ZERO,yaw)]
	elif k in ["sticks","flint"]:
		var face=art.cutout(name,h*1.06,root,Vector3.ZERO,yaw)
		face.rotation.x=-0.38
		faces=[face]
	else:
		root.rotation.y=turn
		faces=[art.cutout(name,h,root,Vector3.ZERO,yaw*0.45)]
		if k=="sign":faces[0].rotation.z=-0.06
	if k in ["warp","shrine","tower"] and not game.s.level:art.ao(root,2.9,1.6)
	var diameter=clampf(art.aspect(name)*h,0.3,4.0)
	if k!="fishspot":art.ao(root,diameter*(1.12 if is_tree else 1.28),diameter*(0.58 if is_tree else 0.72))
	if k in ["inn","hut","homehut","barn"]:art.ao(root,h*1.68,h*1.39)
	for face in faces:
		face.set_instance_shader_parameter("detail",Vector4(wind,0.0,1.0,glow))
		face.set_instance_shader_parameter("dye",Vector4(tint.r,tint.g,tint.b,0))
	return {"root":root,"faces":faces,"h":h,"w":diameter,"wind":wind,"glow":glow,"smoke":smoke,"light":light,"facing":facing,"rev":o.rev,"inactive":inactive,"name":name,"k":k,"shade":false,"enlarge":false,"tilt":0.0}

func rand_angle(v:int)->float:
	return sin(float(v)*35.68)*0.64
