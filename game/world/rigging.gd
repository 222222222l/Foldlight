extends Node3D
## Paper hull assembled along five transverse ribs. Its fore-and-aft axis
## is local X. The spar pivots separately, so wind and steering can disagree.
var art
var hull:Node3D
var mast:Node3D
var yard:Node3D
var pennant:Node3D
var wing:Node3D
var line:MeshInstance3D
var kite:Node3D
var ribbon=[]
var direction=Vector2.RIGHT
var amount=0.
var lifting=0.
var heading=0.
var tack=1.
var trailing_angle=0.
var last_wind=Vector2.RIGHT
var boat_color="bb3625"

func setup(palette):
	art=palette
	hull=Node3D.new()
	add_child(hull)
	hull.visible=false
	mast=Node3D.new()
	hull.add_child(mast)
	mast.position=Vector3(-.86,0,0)
	yard=Node3D.new()
	mast.add_child(yard)
	pennant=Node3D.new()
	mast.add_child(pennant)
	wing=Node3D.new()
	add_child(wing)
	kite=Node3D.new()
	wing.add_child(kite)
	wing.visible=false
	skiff()
	sail()
	make_kite()

func fold(parent:Node3D,pts:Array,ink:String):
	var surf=SurfaceTool.new()
	surf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	for j in range(1,pts.size()-1):
		for i in [0,j,j+1]:
			surf.set_uv(uv[i%4])
			surf.add_vertex(pts[i])
	surf.generate_normals()
	var piece=MeshInstance3D.new()
	piece.mesh=surf.commit()
	piece.material_override=art.color(ink,5)
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	parent.add_child(piece)
	return piece

func spar(node:Node3D,a:Vector3,b:Vector3,w:float,col:String):
	var post=art.box(node,a,Vector3(w,1,w),col)
	tie(post,a,b,w)
	return post
func tie(post:Node3D,a:Vector3,b:Vector3,w:float):
	var dir=b-a
	if dir.length()<.00001:return
	post.transform=Transform3D(Basis(Quaternion(Vector3.UP,dir.normalized())).scaled_local(Vector3(w,dir.length(),w)),(a+b)*.5)

func skiff():
	var xs=[-1.77,-1.04,0.,1.12,1.92]
	var widths=[.015,.59,.79,.575,.02]
	var rails=[.81,.57,.51,.58,.93]
	for side in [-1.,1.]:
		for i in 4:
			var a=Vector3(xs[i],rails[i],widths[i]*side)
			var b=Vector3(xs[i+1],rails[i+1],widths[i+1]*side)
			var c=Vector3(xs[i+1]*.69,.016,widths[i+1]*side*.57)
			var d=Vector3(xs[i]*.69,.016,widths[i]*side*.57)
			var e=d.lerp(a,.63)
			var f=c.lerp(b,.63)
			fold(hull,[a,b,f,e],boat_color if i%2==0 else "cc4922")
			fold(hull,[e,f,d],"e7ad63")
			fold(hull,[d,f,c],"f3d18d")
			spar(hull,a,b,.039,"74361d")
			spar(hull,e,f,.031,"fff1bb")
			spar(hull,d,c,.06,"81381b")
			var flat_a=Vector3(d.x,.1,0)
			var flat_b=Vector3(c.x,.1,0)
			fold(hull,[flat_a,flat_b,c,d],"bb7934")
			for j in 3:
				var u=(j+.5)/3.
				var middle=a.lerp(b,u).lerp(e.lerp(f,u),.51)
				art.dot(hull,middle,.089,"ffdd82")
	for i in [-1.,0.,1.]:
		art.box(hull,Vector3(i*.51,.15,0),Vector3(.48,.13,1.-absf(i)*.08),"ce9047")
	art.box(mast,Vector3(0,1.25,0),Vector3(.071,2.33,.071),"813817")
	art.dot(mast,Vector3(0,2.44,0),.137,"ffe186")
	spar(hull,Vector3(-1.7,.79,0),Vector3(-.86,2.33,0),.018,"c69855")
	art.ao(hull,3.68,1.58)
	art.box(hull,Vector3(1.03,.28,0),Vector3(.58,.055,.61),"c87c35")
	art.box(hull,Vector3(-.96,.28,0),Vector3(.59,.055,.64),"c87c35")

func sailpoint(u:float,v:float)->Vector3:
	var x=-.058-1.27*u*(1.-.93*v)
	var y=.77+v*1.46+.064*u
	var z=.225*sin(PI*u)*(1.0-v)
	return Vector3(x,y,z)
func sail():
	for i in 5:
		var lo=float(i)*.2
		var hi=float(i+1)*.2
		for pair in [[0.,.086,"eed29b"],[.086,.139,"cc5632"],[.139,.94,"146458" if i%2==0 else "227166"],[.94,1.,"ffd68c"]]:
			var a=sailpoint(lo,pair[0])
			var b=sailpoint(hi,pair[0])
			var c=sailpoint(hi,pair[1])
			var d=sailpoint(lo,pair[1])
			fold(yard,[a,b,c,d],pair[2])
	spar(yard,sailpoint(1.,0.),sailpoint(0.,0.),.042,"742d1a")
	spar(yard,sailpoint(1.,0.),sailpoint(1.,1.),.028,"f8d491")
	var center=sailpoint(.47,.39)
	for side in [-1.,1.]:
		var flower=center+Vector3(0,0,.026*side)
		for j in 8:
			var a=Vector3(cos(j*PI/4.),sin(j*PI/4.),0)
			var v=Vector3(-a.y,a.x,0)
			fold(yard,[flower,flower+a*.126+v*.05,flower+a*.218,flower+a*.126-v*.05],"ffd777")
		art.dot(yard,flower,.108,"cb3d2b")
	# Split pennant with a fold at the half-way point.
	fold(pennant,[Vector3(0,2.39,0),Vector3(-.33,2.43,.057),Vector3(-.35,2.21,.057),Vector3(0,2.17,0)],"df4e24")
	fold(pennant,[Vector3(-.33,2.43,.057),Vector3(-.78,2.34,-.017),Vector3(-.35,2.21,.057)],"d23221")

func make_kite():
	var middle=Vector3(0,0,.136)
	var corners=[Vector3(0,.61,0),Vector3(.46,.14,0),Vector3(0,-.64,0),Vector3(-.46,.14,0)]
	for i in 4:
		var a=corners[i]
		var b=corners[(i+1)%4]
		fold(kite,[middle,a,b],["cb4121","e5ae37","fcde93","1d7162"][i])
		spar(kite,a,b,.022,"813b17")
		spar(kite,middle,a,.017,"fdf4bc")
	art.dot(kite,middle,.12,"f6e596")
	line=art.box(wing,Vector3.ZERO,Vector3.ONE,"e7be73")
	for i in 9:
		var strip=art.box(kite,Vector3.ZERO,Vector3.ONE,"d94627" if i%3!=0 else "fff5bd")
		ribbon.append(strip)

func update_kite(game,t:float,dt:float,angle:float,hero:Vector3):
	var left=game.s.cooldowns.get("tailwind",0.)-game.s.time
	var active=left>0. and game.s.hero==0
	lifting=move_toward(lifting,clampf(left*2.,0.,1.) if active else 0.,dt*2.5)
	wing.visible=lifting>.025
	if not wing.visible:return
	wing.position=hero+Vector3(.18,.88,0.)
	wing.rotation.y=angle
	var drift=1.65+.31*sin(t*2.2)
	kite.position=Vector3(drift,2.08+.21*sin(t*4.),-.35)*lifting
	kite.rotation=Vector3(-.32-.144*absf(cos(t*2.)),.35*cos(t*2.),-.21+.16*sin(t*2.88))
	kite.scale=Vector3.ONE*maxf(.1,lifting)
	tie(line,Vector3.ZERO,kite.position,.016)
	var p=Vector3(0,-.6,0.)
	for i in ribbon.size():
		var point=p+Vector3(-.09+.081*cos(t*9.2-i*.73),-.064+.069*sin(t*9.2-i*.66),.03*sin(t*6.6-i*.24))
		tie(ribbon[i],p,point,.046)
		p=point

func advance(game,character,floor_mat,t:float,dt:float,angle:float):
	var coastal=game.at_sea()
	var s=game.s
	var active=game.afloat()
	amount=move_toward(amount,float(active),dt*4.6) if coastal else 0.
	hull.visible=amount>.015
	if not hull.visible:
		if coastal:floor_mat.set_shader_parameter("planing",0.)
		update_kite(game,t,dt,angle,character.position)
		return
	var dir=game.motion.normalized() if game.motion.length()>0.9 else direction
	var target= -dir.angle()
	heading=lerp_angle(heading,target,1.-exp(-dt*9.64))
	direction=Vector2.from_angle(-heading)
	var speed=clampf(game.motion.length()/6.0,0.,1.)
	var height=.046+.053*sin(t*3.68)+.018*cos(t*6.9)*speed
	hull.position=Vector3(s.pos.x,height,s.pos.y)
	hull.rotation=Vector3(.042*sin(t*2.6),heading,.034*sin(t*3.8)+.039*speed)
	var wind=game.sea_wind()
	tack=lerpf(tack,direction.cross(wind),1.-exp(-dt*3.5))
	hull.scale=Vector3.ONE*smoothstep(0.,1.,amount)
	mast.rotation.z=.032*sin(t*4.3)+.046*tack
	var aspect=absf(sin(heading-angle))
	yard.rotation.y=tack*.43+aspect*.48+.047*sin(t*5.)
	pennant.rotation.y=lerp_angle(pennant.rotation.y,PI-wind.angle()-heading,1.-exp(-dt*4.))+.018*cos(t*14.)
	character.position.y+=(height+.217)*amount
	floor_mat.set_shader_parameter("hull",s.pos)
	floor_mat.set_shader_parameter("heading",direction)
	floor_mat.set_shader_parameter("planing",amount*speed)
	update_kite(game,t,dt,angle,character.position)
func clear():
	amount=0.
	lifting=0.
	hull.visible=false
	wing.visible=false
