extends Node3D
## Rigid paper hinges. The cut lines follow the printed joints on each plate.
## cut height, leg boundaries, leg pivots (fractions of the printed dimensions).
const GAITS={
	"sheep":[.113,[0.,.235,.44,.633,1.],[.17,.30,.565,.68]],
	"hen":[.12,[0.,.45,1.],[.34,.55]],
	"dog":[.183,[0.,.438,1.],[.22,.66]],
	"deer":[.231,[0.,.18,.44,.625,1.],[.10,.264,.566,.687]],
	"fox":[.144,[0.,.35,.572,.704,1.],[.28,.44,.65,.766]],
	"wolf":[.182,[0.,.26,.489,.677,1.],[.179,.335,.571,.716]],
	"boar":[.14,[0.,.188,.393,.58,1.],[.12,.248,.50,.658]],
	"stag":[.217,[0.,.177,.412,.615,.89],[.104,.245,.547,.654]],
	"bear":[.137,[0.,.396,1.],[.23,.61]],
	"badger":[.13,[0.,.19,.492,1.],[.078,.339,.715]],
	"goose":[.169,[0.,.45,1.],[.359,.54]],
	"cow":[.174,[0.,.225,.455,.625,1.],[.14,.326,.561,.693]],
	"cat":[.145,[0.,.19,.50,.723,1.],[.075,.33,.62,.83]],
	"golem":[.13,[.14,.431,.79],[.32,.57]],
	"crab":[.16,[.016,.34,.648,.99],[.274,.51,.735]]
}
const FOLK_SPLIT=[.47,.441,.468,.483,.512,.483,.465,.453,.50,.482,.465,.492]
var pal
var kind:String
var height:float
var width:float
var nameplate:String
var parts:=[]
var legs:=[]
var wings:=[]
var cadence:=0.0
var travel:=0.0
var facing:=1.0
var last_hit:=-1.0
var last_wind:=false
var last_mark:=false
var last_frost:=false
var last_phase:=""
var launch_left:=0.0
var airborne=false
var weight=1.0

func setup(palette,m:Dictionary,picture:String,fly:bool):
	pal=palette
	nameplate=picture
	kind=m.k
	height=m.h
	width=height*pal.aspect(picture)
	airborne=fly
	weight=clampf(height,0.65,2.3)
	cadence=float(m.v)*.2
	var gait=GAITS.get(kind,[])
	if m.get("young",0)>0:
		gait={
			"sheep":[.135,[0.,.19,.458,.64,1.],[.104,.287,.581,.707]],
			"cow":[.144,[0.,.235,.477,.67,1.],[.166,.327,.59,.742]],
			"hen":[.101,[0.,.471,1.],[.35,.607]],
			"duck":[.114,[0.,.438,1.],[.327,.562]]
		}[kind]
	if kind=="folk":
		var cut=FOLK_SPLIT[m.folk]
		gait=[.071,[0.,cut,.778 if m.folk==0 else 1.],[cut-.13,cut+.13]]
		if m.folk==0:leaf(self,.778,.91,.222,.09)
	if not gait.is_empty():
		# Adjacent stag antlers and polar bear paws interleave in the original
		# atlas. Two rectangles per torso exclude the neighboring corner.
		if kind=="stag":
			leaf(self,0,0,1,.56,.009)
			leaf(self,0,.56,.9,.44-gait[0],.009)
		elif kind=="bear":
			leaf(self,.067,0,.933,.20,.009)
			leaf(self,0,.20,1,.80-gait[0],.009)
		else:leaf(self,0,0,1,1.-gait[0],0.009)
		var overlap=.055 if kind=="bear" else (.018 if kind=="folk" else .033)
		for i in gait[2].size():
			var joint=Node3D.new()
			joint.position=Vector3((gait[2][i]-.5)*width,gait[0]*height,0)
			add_child(joint)
			legs.append(joint)
			var side=gait[1][i]
			leaf(joint,side,1.-gait[0]-overlap,gait[1][i+1]-side,gait[0]+overlap,-.002*float(i))
	elif kind in ["bat","butterfly"]:
		var cuts=[.459,.751] if kind=="bat" else [.487,.54]
		leaf(self,cuts[0],0,cuts[1]-cuts[0],1,.003)
		for i in 2:
			var x=cuts[i]
			var joint=Node3D.new()
			joint.position=Vector3(width*(x-.5),height*.5,0)
			add_child(joint)
			wings.append(joint)
			leaf(joint,0 if i==0 else x,0,x if i==0 else 1.-x,1.)
	elif kind in ["dragon","raven","hornet","robin","bee","scorpion","gull"]:
		folded_wing()
	else:
		leaf(self,0,0,1,1)

func leaf(joint:Node3D,x:float,y:float,w:float,h:float,z:=0.0):
	var piece=pal.cutout(nameplate,height,joint)
	piece.position=Vector3((x+.5*w-.5)*width,height*(1-y-h),z)-(joint.position if joint!=self else Vector3.ZERO)
	piece.scale=Vector3(w*width,height*h,1)
	piece.set_instance_shader_parameter("trim",Vector4(x,y,w,h))
	parts.append(piece)

func folded_wing():
	# The wing occupies the upper left area above this line. Each endpoint
	# touches a paper edge, so the two resulting solid leaves cannot overlap.
	var seam=[]
	match kind:
		"dragon":seam=[Vector2(0,.515),Vector2(.215,.472),Vector2(.276,.571),Vector2(.345,.565),
			Vector2(.39,.637),Vector2(.43,.603),Vector2(.495,.573),Vector2(.55,.574),Vector2(.664,.564),
			Vector2(.674,.407),Vector2(.603,.33),Vector2(.572,.258),Vector2(.583,.116),Vector2(.54,.078),Vector2(.52,0)]
		"raven":seam=[Vector2(0,.63),Vector2(.309,.607),Vector2(.56,.452),Vector2(.5,.348),Vector2(.444,0)]
		"hornet":seam=[Vector2(0,.485),Vector2(.235,.446),Vector2(.452,.417),Vector2(.583,.342),Vector2(.523,.25),Vector2(.544,0)]
		"bee":seam=[Vector2(0,.559),Vector2(.232,.45),Vector2(.543,.464),Vector2(.627,.37),Vector2(.666,0)]
		"robin":seam=[Vector2(0,.79),Vector2(.24,.711),Vector2(.54,.524),Vector2(.624,.414),Vector2(.698,0)]
		"gull":seam=[Vector2(0,.70),Vector2(.22,.66),Vector2(.56,.553),Vector2(.449,.35),Vector2(.54,0)]
		"scorpion":seam=[Vector2(0,.575),Vector2(.15,.563),Vector2(.316,.467),Vector2(.757,.437),Vector2(.765,0)]
	var joint=Node3D.new()
	var center=seam[8] if kind=="dragon" else (seam[2] if kind!="scorpion" else seam[1])
	joint.position=Vector3((center.x-.5)*width,(1.-center.y)*height,0)
	add_child(joint)
	wings.append(joint)
	var skirt=seam.duplicate()
	skirt.reverse()
	skirt.append_array([Vector2(0,1),Vector2(1,1),Vector2(1,0)])
	panel(self,skirt,Vector2(.5,1))
	seam.append(Vector2.ZERO)
	panel(joint,seam,center)

func panel(node:Node3D,points:Array,center:Vector2):
	var key=nameplate+"_"+str(parts.size())
	if not pal.hinges.has(key):
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		var vertices=PackedVector3Array()
		var normals=PackedVector3Array()
		for xy in points:
			vertices.append(Vector3((xy.x-center.x)*pal.aspect(nameplate),center.y-xy.y,0))
			normals.append(Vector3.BACK)
		var coords=PackedVector2Array(points)
		data[Mesh.ARRAY_VERTEX]=vertices
		data[Mesh.ARRAY_TEX_UV]=coords
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_INDEX]=Geometry2D.triangulate_polygon(coords)
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		pal.hinges[key]=mesh
	var instance=MeshInstance3D.new()
	instance.mesh=pal.hinges[key]
	instance.scale=Vector3.ONE*height
	instance.material_override=pal.mat(nameplate)
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	node.add_child(instance)
	parts.append(instance)

func advance(m:Dictionary,dt:float,t:float,angle:float,mark:bool):
	var speed=m.move.length()
	var attack=m.mode=="wind"
	var frosted=m.slow>0
	var dir=m.face.rotated(angle)
	if absf(dir.x)>.112:facing=signf(dir.x)
	if last_phase=="wind" and m.mode=="rest":launch_left=.285
	last_phase=m.mode
	launch_left=maxf(0,launch_left-dt)
	var rush=sin(PI*launch_left/.285)
	travel=move_toward(travel,clampf(speed*.77,0,1),dt*9)
	cadence+=speed*dt*(4.9 if kind!="folk" else 7.8)/sqrt(weight)
	var air=sin(t*2.32+float(m.v))
	var lean=.019*air+sin(cadence)*travel*.044
	var windup=0.0
	if attack:windup=1.-clampf(m.timer/(.77 if m.boss else .51),0.,1.)
	var high=absf(sin(cadence))*travel
	var bob=high*(.19 if kind in ["rabbit","toad"] else .016)*weight
	if kind in ["seal","kraken"]:
		bob=.06+sin(t*2.41+m.v)*.067*weight
		lean+=.039*sin(t*2.41+m.v)
	elif airborne:
		bob=.57+.147*weight*sin(t*3.62+float(m.v))+.055*high
		if kind in ["peacock","owl"] and travel<.65:bob*=maxf(.15,travel/.65)
	elif kind=="duck":bob=.021+.02*air
	lean+=windup*.134-.198*rush+.09*m.hit
	# A separate basis preserves the paper's hinge axes during a direction change.
	var basis_now=Basis.from_euler(Vector3(-.24,.062*dir.y,lean*facing))*Basis.from_scale(Vector3(facing,1,1))
	transform=Transform3D(basis_now,Vector3(facing*(rush*.205-.074*windup)*weight,bob,0))
	for i in legs.size():
		var side=-1.0 if i==1 or (i==2 and legs.size()==4) else 1.0
		var limb=legs[i]
		var contact=cos(cadence)*side
		var phase=sin(cadence)*side*travel
		limb.rotation.z=phase*(.44 if kind=="folk" else (.114 if kind=="bear" else .292))
		limb.rotation.x=.12*travel*maxf(0.0,contact)
		limb.position.y=GAITS[kind][0]*height-bob+travel*maxf(0.,contact)*.043*weight if kind!="folk" else .071*height-bob+travel*maxf(0.,contact)*.042
	if wings.size()==2:
		var lift=.15+sin(t*(16.4 if kind=="bat" else 12.8)+m.v)*.82
		wings[0].rotation.y=lift
		wings[1].rotation.y=-lift
	elif not wings.is_empty():
		var joint=wings[0]
		if kind=="scorpion":joint.rotation.z=-.237*rush+.123*windup+.037*air
		else:
			var small=kind in ["bee","hornet"]
			var hz=23.0 if small else (5.2 if kind in ["dragon","raven"] else 11.0)
			var flap=sin(t*hz+m.v)
			var amplitude=.49 if small else .34
			joint.rotation.y=amplitude*flap
			joint.rotation.x=amplitude*flap*.48
			joint.rotation.z=amplitude*flap*.108
	if mark!=last_mark or attack!=last_wind or m.hit!=last_hit or frosted!=last_frost:
		var dye=Vector4(1,0.68 if attack else 1.0,0.43 if attack else 1.0,clampf(m.hit*5.6,0,1))
		if frosted and not attack:dye=Vector4(.59,.93,1.28,dye.w)
		for piece in parts:
			if last_mark!=mark or last_hit<0:piece.set_instance_shader_parameter("detail",Vector4(0.0,float(mark)*0.76,1.0,0.07))
			piece.set_instance_shader_parameter("dye",dye)
		last_hit=m.hit
		last_mark=mark
		last_wind=attack
		last_frost=frosted
