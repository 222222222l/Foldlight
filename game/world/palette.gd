extends RefCounted
## All textures use clamped atlas regions. No duplicate texture memory for individual cards.
var rects:Dictionary
var atlases:={}
var stamps:={}
var cards:={}
var hinges:={}
var colors:={}
var plane:QuadMesh
var ball:SphereMesh
var footprint:PlaneMesh
var wood:BoxMesh
var noise:Texture2D
var shade:ShaderMaterial
var paper_shader=preload("res://shaders/paper.gdshader")
var grain_shader=preload("res://shaders/wood.gdshader")
var blob_shader=preload("res://shaders/blob.gdshader")
var title:Font
var font:Font
var bold:Font
var icon:Texture2D
var global_tint=Color.WHITE
var digits:Font
func _init():
	rects=JSON.parse_string(FileAccess.get_file_as_string("res://art/rects.json"))
	for sheet in ["trees","cast","backs","flora","animals","stock","tools","food","sites","village","magic","decor","folk","wilder","works","larder","pasture","tide"]:
		atlases[sheet]=load("res://art/atlas/"+sheet+".png")
	for id in rects:
		var key=id.rstrip("0123456789")
		var a=rects[id]
		var u=AtlasTexture.new()
		u.atlas=atlases[key]
		u.region=Rect2(a[0],a[1],a[2],a[3])
		u.filter_clip=true
		stamps[id]=u
	icon=load("res://art/lantern.svg")
	font=weight("Sans",510)
	bold=weight("Sans",760)
	title=weight("Serif",850)
	digits=weight("Serif",690)
	plane=QuadMesh.new()
	plane.size=Vector2.ONE
	plane.center_offset=Vector3(0,0.5,0)
	ball=SphereMesh.new()
	ball.radius=0.5
	ball.height=1.0
	ball.radial_segments=10
	ball.rings=5
	footprint=PlaneMesh.new()
	footprint.size=Vector2.ONE
	wood=BoxMesh.new()
	wood.size=Vector3.ONE
	shade=ShaderMaterial.new()
	shade.shader=blob_shader
	noise=make_grain()

func weight(family:String,w:int)->FontVariation:
	var f=FontVariation.new()
	f.base_font=load("res://art/fonts/"+family+".ttf")
	f.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):w}
	return f

func make_grain()->ImageTexture:
	var r=RandomNumberGenerator.new()
	r.seed=815
	var b=PackedByteArray()
	b.resize(512*512*2)
	for i in 512*512:
		b[2*i]=r.randi_range(0,255)
		b[2*i+1]=r.randi_range(0,255)
	var img=Image.create_from_data(512,512,false,Image.FORMAT_RG8,b)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func img(id:String)->Texture2D:
	return stamps.get(id,icon)
func aspect(id:String)->float:
	var a=rects[id]
	return a[2]/a[3]

func color(c:String,kind:=0)->ShaderMaterial:
	var key=c+str(kind)
	if colors.has(key):return colors[key]
	var mat=ShaderMaterial.new()
	mat.shader=grain_shader
	mat.set_shader_parameter("tint",Color(c))
	mat.set_shader_parameter("kind",kind)
	mat.set_shader_parameter("grain",noise)
	colors[key]=mat
	return mat

func mat(id:String)->ShaderMaterial:
	if cards.has(id):return cards[id]
	var a=rects[id]
	var tex=atlases[id.rstrip("0123456789")]
	var m=ShaderMaterial.new()
	m.shader=paper_shader
	m.set_shader_parameter("sheet",tex)
	m.set_shader_parameter("region",Vector4(a[0]/tex.get_width(),a[1]/tex.get_height(),a[2]/tex.get_width(),a[3]/tex.get_height()))
	cards[id]=m
	return m

func cutout(id:String,height:float,parent:Node3D,pos:=Vector3.ZERO,yaw:=0.0,ratio:=1.0) -> MeshInstance3D:
	var m=MeshInstance3D.new()
	m.mesh=plane
	m.material_override=mat(id)
	m.scale=Vector3(height*aspect(id)*ratio,height,1)
	m.position=pos
	m.rotation.y=yaw
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(m)
	return m

func ao(parent:Node3D,w:float,d:float,p:=Vector3.ZERO)->MeshInstance3D:
	var m=MeshInstance3D.new()
	m.mesh=footprint
	m.material_override=shade
	m.position=p+Vector3(0,0.016,0)
	m.scale=Vector3(w,1,d)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func box(parent:Node3D,pos:Vector3,size:Vector3,c:String,kind:=0,rot:=Vector3.ZERO)->MeshInstance3D:
	var m=MeshInstance3D.new()
	m.mesh=wood
	m.material_override=color(c,kind)
	m.position=pos
	m.scale=size
	m.rotation=rot
	parent.add_child(m)
	return m

func dot(parent:Node3D,pos:Vector3,size:float,c:String,kind:=0)->MeshInstance3D:
	var m=MeshInstance3D.new()
	m.mesh=ball
	m.material_override=color(c,kind)
	m.position=pos
	m.scale=Vector3.ONE*size
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m
