extends "res://ui/traveler.gd"
## Screen-space ink sits above the 3D scene, so atmospheric blur never blurs text.
var weather_motes:=[]
var hovers:={}
var selected_object:={}
var toast:=""
var toast_clock:=-100.0
var hover_started:=0.0
var last_hover_id:=""
var show_controls:=true
var tip_tick:=0
var last_hour:=-1

func set_up_motes():
	var rng=RandomNumberGenerator.new()
	rng.seed=11497
	for i in 230:
		weather_motes.append(Vector4(rng.randf_range(0,1780),rng.randf_range(0,1030),rng.randf_range(0.56,1.34),rng.randf_range(0,TAU)))

func draw_atmosphere():
	if weather_motes.is_empty():set_up_motes()
	var s=game.s
	var clock=stage.now
	var type=s.weather if not stage.menu and not s.level else 0
	var snow=type==2 or (game.region(s.pos)==2 and type in [0,5])
	var wind=type==4
	var rain=type in [1,3] and not s.level and not snow
	var night=not stage.menu and (game.night() or s.level)
	var leaves=(game.season() in [0,2] and not snow and not s.level and game.region(s.pos) in [0,1,4])
	var tint=Color("be5427") if game.season()==0 else Color("ffbdb0")
	if rain or wind:
		draw_rect(VIEW,Color("31496620") if rain else Color("d4821a26"))
	if not s.level:
		if snow or rain or wind:
			for i in (218 if rain else 108):
				var mot=weather_motes[i]
				var px=fposmod(mot.x-clock*(180 if rain else (290 if wind else 18))*mot.z,1780.0)-90
				var py=fposmod(mot.y+clock*(900 if rain else (67 if wind else 55))*mot.z,1030.0)-65
				if rain:
					draw_line(Vector2(px,py),Vector2(px-4*mot.z,py+22*mot.z),Color(0.78,0.88,0.97,0.23*mot.z),1.3,true)
				elif snow:
					draw_circle(Vector2(px+cos(clock+mot.w)*21,py),2.45*mot.z,Color(1,.99,.93,.52*mot.z),true,-1,true)
				elif wind:draw_line(Vector2(px,py),Vector2(px-24*mot.z,py+5*mot.z),Color("fcd98563"),1.5,true)
		elif leaves:
			for i in 16:
				var mot=weather_motes[i+2]
				var px=fposmod(mot.x-clock*34*mot.z+sin(clock*.7+mot.w)*40,1780.0)-90
				var py=fposmod(mot.y+clock*37*mot.z+cos(clock*1.8+mot.w)*7,1030.0)-65
				var v=Vector2.from_angle(clock*1.8+mot.w)
				bookleaf(Vector2(px,py),v,12*mot.z,Color(tint,0.65))
	if night:
		for i in 16:
			var mot=weather_motes[i]
			var p=Vector2(mot.x+cos(clock*0.38+mot.w)*48,mot.y+sin(clock*0.75+mot.w)*28)
			var a=maxf(0.0,sin(clock*2+mot.w)*0.55+0.33)
			var c=Color("82d9f7" if s.level else "ffe577")
			draw_circle(p,6.8*mot.z,Color(c,0.17*a),true,-1,true)
			draw_circle(p,2.5*mot.z,Color(c,a),true,-1,true)
	for o in stage.visible_lights:
		if not o.smoke:continue
		var heat=o.k in game.FIRES
		var start=o.o.p if heat else o.o.p+Vector2(o.h*.222,0).rotated(-o.root.rotation.y)
		for i in range(6):
			var q=fposmod(clock*(0.82 if heat else 0.32)+i/6.0,1.0)
			var top=stage.project(start+Vector2(0.46*q*q+.096*sin(i*8+q*3.5),0),o.h*.90+q*(1.33 if heat else 1.75))
			var a=1.0-q
			if heat:
				draw_circle(top,2.65*a,Color(1,0.58+q*.32,0.16,a),true,-1,true)
			else:
				dot(top,3.0+q*8.9,Color(1.0,.93,.76,.34*a),Color(.69,.51,.34,.42*a),1.25)
	for d in stage.fixed.values():
		var o=d.o
		if o.get("burn",0)>0:
			var p=stage.project(o.p,o.h*.78)
			stamp("magic7",p.x,p.y,53+sin(clock*12)*9)
	if stage.menu and not app.playing:return
	if game.s.dark>0:
		var v=minf(1.0,game.s.dark/6.0)
		var col=Color(0.045,0.025,0.105,v*0.63)
		draw_texture_rect(gradient(Color("05001bd3"),Color("05001b00"),Vector2.DOWN),Rect2(0,0,1600,441),false,Color(1,1,1,v))
		draw_texture_rect(gradient(Color("05001b00"),Color("05001bd3"),Vector2.DOWN),Rect2(0,470,1600,430),false,Color(1,1,1,v))
		draw_rect(VIEW,Color(0.01,0.005,0.03,v*0.33))
	draw_effects()

func circle_world(p:Vector2,r:float,col:Color,edge:Color,thick:=1.8,arc_end:=1.0):
	if r<.002:return
	var pts=PackedVector2Array()
	var height=game.ground_height(p)+.03
	if not stage.in_front(p,height,r):return
	var total=maxi(1,int(40*arc_end))
	for i in range(total+1):
		pts.append(stage.project(p+Vector2.from_angle(-PI*0.5+float(i)/40.0*TAU)*r,height))
	if arc_end==1.0 and col.a>0 and r>0.05:draw_colored_polygon(pts.slice(0,40),col)
	draw_polyline(pts,edge,thick,true)

func draw_effects():
	for h in game.dangers:
		var f=1.0-h.timer/h.duration
		circle_world(h.p,h.r,Color(.7,0.055,.025,.09+.14*f),Color("a73224"),2.6)
		circle_world(h.p,h.r*f,Color.TRANSPARENT,Color("ffda77"),2.3)
	for m in stage.beasts.values():
		var o=m.o
		if o.mode=="wind":
			var radius=game.book.mobs[o.k].reach*0.66+0.43
			circle_world(o.lock,radius,Color("e54a2844"),Color("bd281b"),2.6)
			circle_world(o.lock,radius,Color.TRANSPARENT,Color("ffdda6"),3.0,clampf(1.0-o.timer/(0.77 if o.boss else 0.51),0.05,1))
			var warning=stage.project(o.p,o.h+0.48)
			center("!",warning.x,warning.y-21,36,Color("ffca55"),1,6)
	for shot in game.projectiles:
		var p=stage.project(shot.p,.88+.52*sin(shot.elapsed/shot.total*PI))
		var delta=p.direction_to(stage.project(shot.goal,0.99))
		var c=Color("fee074") if shot.kind=="arrow" else (Color("9ee3ff") if shot.kind=="star" else Color("d46bc3"))
		draw_line(p-delta*25,p,Color(c,0.6),4.6,true)
		dot(p,4.5,c,Color("ffebbd"),1.2)
	for fx in stage.fx_air:
		var q=fx.t
		if fx.k=="talent":
			if not stage.in_front(fx.p,2.38+q*.74):continue
			var centerpoint=stage.project(fx.p,2.38+q*.74)
			var spec=game.TALENTS[int(fx.value)]
			var alpha=clampf(1.6-q*1.34,0.,1.)
			if q<1.2:
				dot(centerpoint,30,Color(0.09,.18,.16,.82*alpha),Color(HONEY,alpha),1.7)
				stamp(spec[2],centerpoint.x,centerpoint.y,45,Color(1.,1.,1.,alpha))
			continue
		if fx.k=="dawn":
			draw_rect(VIEW,Color(1,.9,.67,0.64*maxf(0,1.0-q)))
			continue
		if q>.60:continue
		var h=game.ground_height(fx.p)+.56
		if not stage.in_front(fx.p,h):continue
		var base=stage.project(fx.p,h)
		if not VIEW.grow(720.).has_point(base):continue
		var factor=1.0-q/.68
		if fx.k in ["swipe","dash"]:
			if q<.22:draw_arc(base,28+q*83,-2.75,-0.06,16,Color(1,.88,.57,.72-q*3),5.5-q*18,true)
			continue
		var c=Color("f3ad3e")
		match fx.k:
			"hit","pain":c=Color("bd2713")
			"harvest","heal","leaf":c=Color("99b946")
			"splash","frost":c=Color("7bcde4")
			"chop":c=Color("c68047")
			"shade":c=Color("9063be")
			"build","win","ward","blink":c=Color("fff093")
		for i in 9:
			var a=i*2.4
			var p=base+Vector2(cos(a)*q*(45+i*12),sin(a)*q*(70+i*12)-160*q+310*q*q)
			diamond(p.x,p.y,factor*(4+i%4),Color(c,factor))
		if fx.k in ["frost","spark","win","ward","blink","wave"]:
			circle_world(fx.p,0.5+q*(9.0 if fx.k in ["frost","spark"] else 4.0),Color.TRANSPARENT,Color(c,factor),4.2*factor)
	for d in floating:
		var age=t-d.at
		if age>0.9 or not stage.in_front(d.p,1.4):continue
		var p=stage.project(d.p,1.4)
		p.y-=age*75
		if d.k=="pickup":
			p=p.lerp(Vector2(400,840),pow(age/0.9,2.6))
			stamp(d.val,p.x,p.y,37*(1-age*0.44),Color(1,1,1,1-age*0.75))
		elif d.k=="win":center(d.val,p.x,p.y,27,HONEY,2,7)
		else:
			var color=Color("ff7c67") if d.k=="pain" else Color("ffde8f")
			center(d.val,p.x,p.y,26,color,1,5)

func draw_player_meters():
	var s=game.s
	var p=Vector2(85,84)
	var r=Rect2(54,33,264,112)
	slab(r.grow(3),Color("2a190f75"),23)
	slab(r,PANEL,19,Color("b78443"),2)
	texture_grain(r.grow(-9))
	dot(p+Vector2.DOWN*5,60,DARKSHADOW)
	dot(p,59,DEEP,Color("edb45a"),2.2)
	dot(p,54,Color("f2cb8b"),Color("804927"),2)
	dot(p,48,Color("f5dbad"),Color("bd8c45"),1)
	stamp("cast"+str(s.hero),p.x,p.y+1,94)
	add_area("bio",Rect2(27,25,116,116),game.hero[0]+" · "+game.hero[1]+"\n"+game.hero[6]+"\n查看旅人专长  "+app.key_name("profile"))
	var open_path=s.done.size()>=3 and s.done.size()<15 and not s.cooldowns.has("path")
	chip("!" if open_path else app.key_name("profile"),124,44,25,23,IVORY,RED if open_path else PINE,13)
	for i in 3:
		var y=55+i*33
		var val=[s.hp,s.food,s.mind][i]
		var col=[Color("c54331"),Color("d39226"),Color("769eae")][i]
		var ratio=val/float(game.hero[i+2])
		var meter=Rect2(178,y-11,125,22)
		progress_bar(meter,ratio,col,Color("382c22"),true)
		stamp("magic"+str(9+i),160,y,31)
		center("%d / %d"%[ceili(val),game.hero[i+2]],240,y-0.5,15,IVORY,1,3)
		add_area("meter:"+str(i),Rect2(143,y-15,165,30),["体力   ·   受伤后可用药膏治疗","饱腹   ·   吃东西以免挨饿","心神   ·   赏花或在火边休息"][i])
	var wet="  ·  湿度 %d%%"%roundi(s.wet) if s.wet>=3 else ""
	var status="%d°C"%roundi(s.temp)+wet
	var color=HONEY if s.temp<3 or s.temp>38 else IVORY
	slab(Rect2(49,148,103+(75 if wet!="" else 0),31),Color("162a25da"),9,BRASS,1)
	center(status,100.5+(37.5 if wet!="" else 0),163,16,color,1)
	add_area("weather_info",Rect2(47,146,145,34),"体温过低或过高会受伤。\n当前气温 %d°C"%roundi(game.air_temp))
	var lit_lamp=game.lamp_lit()
	if lit_lamp or s.glow>0:
		var x=247 if wet!="" else 185
		var duration=s.gear.light.dur if lit_lamp else s.glow
		slab(Rect2(x-18,148,105,31),Color("162a25da"),9,BRASS,1)
		stamp(game.book.items[s.gear.light.id].icon if lit_lamp else "magic5",x+2,163,25)
		center(game.time_text(duration),x+49,163,15,HONEY,1)
	if game.feeling!="":
		slab(Rect2(48,193,103,34),Color("7f2c20ed"),6,HONEY,1)
		center(game.feeling,99,210,17,IVORY,1)
	var active=maxf(s.cooldowns.get("mirage",0.),s.cooldowns.get("tailwind",0.))-s.time
	if active>0.:
		var x=165 if game.feeling!="" else 49
		slab(Rect2(x,193,126,33),Color("193b32eb"),7,BRASS,1)
		center(("顺风 " if s.hero==0 else "海市 ")+game.time_text(active),x+63,209,16,HONEY,1)

func clock_segment(pos:Vector2,rad:float,from:float,to:float,col:Color):
	var points=PackedVector2Array([pos])
	for j in 37:
		points.append(pos+Vector2.from_angle(lerpf(from,to,j/36.0)*TAU-PI*0.5)*rad)
	draw_colored_polygon(points,col)
func draw_dial():
	var s=game.s
	var p=Vector2(1495,101)
	var r=Rect2(1265,48,227,104)
	slab(r.grow(2),DARKSHADOW,17)
	slab(r,PANEL,16,BRASS,2)
	texture_grain(r.grow(-10))
	center("第 %d 天"%game.day(),1347,75,26,IVORY,2)
	center(Book.SEASONS[game.season()]+"  ·  "+game.phase(),1347,110,17,HONEY,1)
	center("地下" if s.level else Book.WEATHER[s.weather],1347,135,14,BEIGE)
	dot(p+Vector2.DOWN*3,75,DARKSHADOW)
	dot(p,75,Color("452e21"),HONEY,2.5)
	dot(p,69,Color("946138"),BRASS,1.2)
	clock_segment(p,64,0,game.dusk_at(),Color("eeb957"))
	clock_segment(p,64,game.dusk_at(),game.night_at(),Color("b95429"))
	clock_segment(p,64,game.night_at(),1,Color("273958"))
	for i in 24:
		var v=Vector2.from_angle(float(i)*TAU/24)
		draw_line(p+v*56,p+v*64,Color("622f24") if i%6 else Color("ffde8c"),1.2 if i%6 else 2.1,true)
	dot(p,50,Color("193932"),Color("653c24"),2)
	dot(p,46,Color("ffe7b3") if not game.night() else Color("1e344a"),Color("ce924f"),2.0)
	stamp("magic11" if game.night() or s.level else "magic8",p.x,p.y,78)
	var v=Vector2.from_angle(game.hour()*TAU-PI/2)
	var tangent=v.orthogonal()
	fill_poly([p+v*48,p+v*72+tangent*8,p+v*76,p+v*72-tangent*8],Color("5c2a1b"))
	fill_poly([p+v*52,p+v*71+tangent*5,p+v*73,p+v*71-tangent*5],IVORY)
	add_area("clock",Rect2(1264,27,305,148),"本季第 %d / %d 天\n距离下一天  %s"%[game.season_day(),game.season_len,game.time_text((1.0-game.hour())*game.day_len)])
	var on=add_area("pause",Rect2(1197,45,57,58),"暂停   Esc")
	mark_icon("magic15",Vector2(1225,74),24 if not on else 26,on)

func draw_goal():
	var tracking=game.tracked_recipe()
	if tracking!="" and not game.traveling():
		draw_checklist(tracking,202)
		if cfg.hints:draw_pin()
		return
	if not cfg.hints and not game.traveling():return
	var hint=game.next_goal()
	var r=Rect2(1218,202,353,94)
	var help="查看相关配方或旅途线索"
	if hint[3].begins_with("nav_"):help="打开地图并标记目标"
	var active=add_area("hint:"+hint[3],r,help)
	slab(Rect2(r.position+Vector2(1,4),r.size),DARKSHADOW,6)
	slab(r,Color("ffebbbf4") if active else Color("f7e0b1ec"),7,Color("895a30"),1.7)
	slab(r.grow(-5),Color.TRANSPARENT,3,Color("bf9558"),1)
	texture_grain(r.grow(-4))
	stamp(hint[2],1264,250,56)
	text(hint[0],1304,232,19,PINE,-1,LEFT,2)
	var hint_key=app.convert_guide(hint[1])
	text(hint_key,1304,267,15,INK,254)
	if tracking!="":draw_checklist(tracking,307)
	if game.s.pins[game.s.level]!=game.NO_POINT:draw_pin()

func draw_checklist(id:String,y:float):
	var plan=game.book.recipes[id]
	var times=game.s.get("tracked_count",1)
	var amounts=game.order_cost(id,times)
	var reason=game.reason(id,times)
	var aux=PackedStringArray(["左键查看配方，右键取消追踪"])
	for k in amounts:
		aux.append(game.book.title(k)+"   %d / %d"%[game.count(k),amounts[k]]+("   ·   "+game.book.items[k].note if game.count(k)<amounts[k] else ""))
	var r=Rect2(1218,y,353,125)
	var on=add_area("revisit:"+id,r,"\n".join(aux))
	slab(Rect2(r.position+Vector2(1,4),r.size),DARKSHADOW,6)
	slab(r,Color("fff0c5f4") if on else Color("f7e0b1f2"),7,Color("895a30"),1.7)
	slab(r.grow(-5),Color.TRANSPARENT,3,Color("bf9558"),1)
	texture_grain(r.grow(-4))
	stamp(game.book.spec(id).icon,1252,y+32,43)
	var qty=plan.qty*times
	text(game.book.title(id)+(" ×%d"%qty if qty>1 else ""),1281,y+32,18,PINE,154,LEFT,2)
	text("可以制作" if reason=="" else reason,1425,y+32,15,TEAL if reason=="" else RED,125,HORIZONTAL_ALIGNMENT_RIGHT,1)
	line(1237,y+57,315)
	var dx=316./float(amounts.size())
	var index=0
	for k in amounts:
		var x=1237+dx*(float(index)+.5)
		var got=mini(game.count(k),amounts[k])
		stamp(game.book.items[k].icon,x-19,y+88,32)
		text("%d/%d"%[got,amounts[k]],x,y+87,14,TEAL if got==amounts[k] else RED,56,LEFT,1)
		index+=1

func draw_pin():
	var s=game.s
	var p=s.pins[s.level]
	if p==game.NO_POINT:return
	var distance=roundi(p.distance_to(s.pos))
	if distance<2:return
	var player=stage.project(s.pos) if stage.in_front(s.pos,0.) else VIEW.get_center()
	if not VIEW.has_point(player):player=VIEW.get_center()
	var d=Vector2.ZERO
	if p.distance_to(s.pos)<=17.*stage.zoom and stage.in_front(p,0.):
		d=stage.project(p)-player
	if not d.is_finite() or d.length_squared()<1.:
		# A far mark can be behind the lens. During a camera cut the new
		# world may also be present one frame before the camera catches up.
		var local=(p-s.pos).rotated(stage.angle)
		d=Vector2(local.x,local.y*.53)*90
	var clampv=maxf(absf(d.x)/620.,absf(d.y)/286.)
	var q=player+d/maxf(1,clampv)
	var dir=d.normalized()
	dot(q,18,RED,IVORY,2)
	var wing=dir.orthogonal()*7
	var tip=q+dir*12
	var notch=q-dir*3
	fill_poly([tip,q-dir*7+wing,notch],IVORY)
	fill_poly([tip,notch,q-dir*7-wing],IVORY)
	center(str(distance)+" 米",q.x,q.y+34,16,IVORY,1,4)


func hud_medallion(key:String,icon:String,name:String,shortcut:String,x:float):
	var p=Vector2(x,825)
	var on=add_area(key,Rect2(x-45,782,91,102),name+"   "+shortcut)
	dot(p+Vector2.DOWN*4,39,DARKSHADOW)
	dot(p,38,PINE if not on else RED,Color("512b19"),2.0)
	dot(p,35,Color.TRANSPARENT,Color("efbc66"),2)
	stamp(icon,x,p.y,51 if not on else 55)
	chip(shortcut,x+28,p.y-26,maxf(25.,measure(shortcut,13)+10),23,IVORY,RED if on else PINE,13)
	center(name,x,p.y+48,17,IVORY,1,4)

func draw_hudbar():
	var r=Rect2(426,798,748,86)
	slab(Rect2(425,805,750,86),DARKSHADOW,14)
	slab(r,PANEL,12,Color("d7a154"),2)
	slab(r.grow(-4),Color.TRANSPARENT,10,Color("ce995373"),1)
	for i in 10:
		var it=game.s.bag[i]
		item_cell(Rect2(439+i*73.3,809,62,63),it,"hot:"+str(i),false,str((i+1)%10),false,"",true)
	hud_medallion("craft","tools3","手作",app.key_name("craft"),63)
	hud_medallion("bag","tools12","行囊",app.key_name("bag"),168)
	draw_skill_dial()
	hud_medallion("map","magic13","地图",app.key_name("map"),1432)
	hud_medallion("guide","magic12","手记",app.key_name("guide"),1537)
	var slots=[["hand","tools5","手持"],["light","tools11","灯火"]]
	for j in 2:
		var it=game.s.gear[slots[j][0]]
		var p=Vector2(353 if j==0 else 1247,840)
		var on=add_area("equip_view:"+str([0,3][j]),Rect2(p.x-36,p.y-38,72,76),describe(it) if it else slots[j][2]+"  ·  未装备")
		dot(p+Vector2.DOWN*3,34,DARKSHADOW)
		dot(p,34,Color("23443b") if not on else RED,BRASS,2.0)
		stamp(game.book.items[it.id].icon if it else slots[j][1],p.x,p.y,46,Color.WHITE if it else Color(1,1,1,.48))
		if it and game.book.items[it.id].wear:
			var f=it.dur/float(game.book.items[it.id].wear)
			draw_arc(p,29.5,-PI*.5,TAU*f-PI*.5,42,Color("86cb94") if f>.24 else Color("fc6240"),3.1,true)
		chip(app.key_name("fight" if j==0 else "light"),p.x+22,p.y-25,23,21,IVORY,PINE,12)
	if game.dodge_cd>0.0:
		progress_bar(Rect2(749,556,102,7),1.0-game.dodge_cd/1.1,HONEY)

func draw_activity():
	var s=game.s
	var hovered=game.obj(stage.hovered)
	if game.placement!="":
		var pos=stage.world_point(cursor)
		var reason=game.place_reason(pos)
		var d=game.book.places[game.placement]
		var ok=reason=="" and touch(cursor)==""
		var col=Color("87d295") if ok else Color("ff8561")
		circle_world(s.pos,5.4,Color.TRANSPARENT,Color(1,.97,.80,.53),1.9)
		circle_world(pos,d.r+0.32,Color(col,.31),col,2)
		var p=stage.project(pos)
		var h=clampf(d.h*(70/stage.zoom),56,181)
		stamp(d.icon,p.x,p.y-h*.45,h,Color(1,1,1,.82))
		var dir=Vector2.from_angle(game.place_angle*PI*.25+stage.angle)
		draw_line(p,p+dir*22,col,3.0,true)
		var txt="安放"+d.label+"    ·    左键确认    T 旋转    右键取消" if ok else (reason if reason!="" else "移到空地上确认")
		bottom_prompt(app.convert_guide(txt),ok)
		return
	if game.aim_point!=game.NO_POINT:
		var last=stage.project(s.pos,game.ground_height(s.pos))
		for wp in game.route:
			var visible_end=s.pos+(wp-s.pos).limit_length(20*stage.zoom)
			var next=stage.project(visible_end,game.ground_height(visible_end))
			draw_dashed_line(last,next,Color(1.0,.96,.75,.73),1.9,6)
			last=next
			if wp.distance_to(s.pos)>20*stage.zoom:break
		if game.aim_point.distance_to(s.pos)<20*stage.zoom:circle_world(game.aim_point,0.31+0.035*sin(t*6),Color.TRANSPARENT,IVORY)
	if not game.fishing.is_empty():
		var a=stage.project(s.pos,1.1)
		var end=stage.project(game.fishing.p,.15)
		var floats=game.fishing.bite
		draw_line(a,end,Color("ffebc0"),1.2,true)
		dot(end,6 if floats else 4,RED,IVORY,1)
		bottom_prompt(app.convert_guide("咬钩了！   按空格或点击收线") if floats else "等待浮漂下沉……",floats)
		if floats:progress_bar(Rect2(687,687,226,9),game.fishing.timer/(2.1 if s.hero==7 else 1.5),HONEY)
		return
	var near=hovered
	if near.is_empty() and game.target_id!=0:near=game.obj(game.target_id)
	if near.is_empty() and cfg.labels and game.motion.length()<=.12 and not game.boss_close:near=selected_object
	if not near.is_empty() and cfg.labels and game.action_name(near)!="" and touch(cursor)=="" and (not game.boss_close or (near.k!="shrine" and near.id!=game.boss_close)):
		var y=near.h if not near.get("ready",0.0)>s.time else minf(near.h,0.87)
		var p=stage.project(near.p,y+game.ground_height(near.p))
		var fact=game.action_name(near)
		var name=game.display_name(near)
		var msg=name+"  ·  "+fact
		if fact=="攻击" and not game.dangerous(near):msg="右键狩猎  ·  "+name
		var w=measure(msg,17,1)+31
		var x=clampf(p.x-w*.5,15,1585-w)
		var top=clampf(p.y-56,43,720)
		if x<1080 and x+w>520 and (game.boss_close or t-saved_at<2.7 or (not banner.is_empty() and t-banner.time<3.)):top=maxf(top,173)
		if x<326:top=maxf(top,372 if game.at_sea() else 196)
		if x+w>1224:top=maxf(top,310)
		if absf(p.x-800)<120 and top>306 and top<540:top=292
		var a=Rect2(x,top,w,35)
		slab(a,PANEL,6,Color("efb963"),1)
		center(msg,a.get_center().x,a.get_center().y,17,IVORY,1)
		var n=a.get_center().x
		fill_poly([Vector2(n-6,a.end.y),Vector2(n+6,a.end.y),Vector2(n,a.end.y+7)],HONEY)
	if not game.working.is_empty():
		var o=game.obj(game.working.id)
		if o and game.book.flora.has(o.k):
			var spec=game.book.flora[o.k]
			var frac=(o.hits+1.0-game.working.time/game.working.duration)/spec.hits
			progress_bar(Rect2(751,536,98,9),frac,HONEY,DEEP,true)
	for m in stage.beasts.values():
		var o=m.o
		if o.boss or o.id==game.boss_close:continue
		if (o.k=="folk" or o.has("lost")) and cfg.labels and o.p.distance_to(s.pos)<8.2 and o.id!=stage.hovered and o.id!=near.get("id",0):
			var name_pos=stage.project(o.p,o.h+.40)
			if name_pos.x>60 and name_pos.x<1540 and name_pos.y>160 and name_pos.y<680:
				var who=game.display_name(o)
				var tw=measure(who,15,1)+22
				slab(Rect2(name_pos.x-tw*.5,name_pos.y-14,tw,29),Color("12332cce"),6,BRASS,1)
				center(who,name_pos.x,name_pos.y,15,IVORY,1)
			continue
		if o.hp<game.book.mobs[o.k].hp and (o.p.distance_to(s.pos)<8.0 or m.o.id==stage.hovered):
			var p=stage.project(o.p,o.h+.24+(.55 if o.k in ["bat","shade","bee"] else 0.))
			progress_bar(Rect2(p.x-32,p.y,64,7),o.hp/game.book.mobs[o.k].hp,TEAL if o.tame else Color("e85a41"))
	if game.boss_close and game.world.mobs.has(game.boss_close):
		var m=game.obj(game.boss_close)
		var d=game.book.mobs[m.k]
		center(d.label,800,52,26,IVORY,2,6)
		progress_bar(Rect2(559,78,482,21),m.hp/d.hp,Color("bc432b"),DEEP,true)
		center("%d  /  %d"%[ceili(m.hp),d.hp],800,88,15,IVORY,1,3)
	elif game.traveling() and game.s.voyage.chapter==3:
		var watch=game.s.voyage
		var tower=game.obj(watch.tower)
		var p=stage.project(tower.p,tower.h+.43)
		if p.x>80 and p.x<1510 and p.y>90 and p.y<755:
			progress_bar(Rect2(p.x-85,p.y,170,14),tower.hp/260.,TEAL if tower.hp>85 else RED,DEEP,true)
			center("渡口塔灯    %d / 260"%tower.hp,p.x,p.y-16,16,IVORY,1,3)
		if watch.wave<4:
			var until=game.WAVE_TIMES[watch.wave]+watch.start-game.s.time
			var next=game.WIND_NAMES[watch.wave]
			bottom_prompt("第 %d 波从%s方来袭    %s"%[watch.wave+1,next,game.time_text(until)],until>6,730)
	elif game.following_marker:
		bottom_prompt("沿路前往   ·   按方向键或 Esc 停下",true,730)
	elif show_controls and not game.traveling() and hint_clock<23.0 and cfg.hints and game.s.stats.harvest<4:
		bottom_prompt(app.convert_guide("WASD 移动    空格 互动    F 攻击    滚轮 缩放    Q E 转向"),true,732)

func bottom_prompt(label:String,good:bool=true,y:=647):
	var width=measure(label,17,1)+50
	slab(Rect2(800-width*.5,y-21,width,42),Color("142921df") if good else Color("762f22ed"),8,Color("dca963"),1)
	center(label,800,y,17,IVORY,1)

func draw_messages():
	for i in range(msgs.size()-1,-1,-1):
		var timeout=4.8 if msgs[i].kind=="warn" else 3.4
		if t-msgs[i].time>timeout:msgs.remove_at(i)
	if screen!="play":
		if msgs.size() and t-msgs[0].time<2.8:
			var d=msgs[0]
			bottom_prompt(d.text,d.kind!="warn",861)
	else:
		for j in mini(3,msgs.size()):
			var m=msgs[j]
			var y=704-j*43
			var age=t-m.time
			var x=35-maxf(0,1.0-age*9.0)*26
			var txt=m.text
			var w=measure(txt,17,1)+35
			var bg=Color("142c28dd") if m.kind!="warn" else Color("872b22e8")
			slab(Rect2(x,y-18,w,36),bg,5)
			slab(Rect2(x,y-16,3.5,32),HONEY,1)
			text(txt,x+17,y-1,17,IVORY,-1,LEFT,1)
		if not banner.is_empty() and t-banner.time<3.25 and not game.boss_close:
			var d=banner
			var age=t-d.time
			var y=64+23*maxf(0,1.0-age*5.8)
			var award=d.kind=="award"
			var message="新印记   ·   "+d.text if award else d.text
			var w=measure(message,22,2)+100
			var m=Rect2(800-w*.5,y-29,w,58)
			slab(m,PANEL,22,HONEY,2)
			texture_grain(m.grow(-8))
			if d.img!="":stamp(d.img,m.position.x+37,y,39)
			else:diamond(m.position.x+24,y,5,HONEY)
			diamond(m.end.x-24,y,5,HONEY)
			center(message,812 if award else 800,y,22,IVORY,2)
	if t-saved_at<2.7:
		var pos=Vector2(793,140 if screen=="play" else 37)
		slab(Rect2(pos.x-112,pos.y-17,224,34),PANEL,7)
		center(autosave,pos.x,pos.y,16,IVORY,1)
func draw_tooltip():
	if dragging and pressed!="":
		var keys=pressed.split(":")
		if keys.size()==2 and keys[0] in ["item","hot"]:
			var it=game.s.bag[keys[1].to_int()]
			if not it.is_empty():stamp(game.book.items[it.id].icon,cursor.x,cursor.y,58)
		return
	if tip=="" or t-hover_started<.26:return
	var y=cursor.y+28
	var items=lines(tip,288,17)
	var w=0.
	for s in items:w=maxf(w,measure(s,17))
	w+=38
	var h=items.size()*26+22
	var x=clampf(cursor.x+15,12,1588-w)
	if y+h>885:y=cursor.y-h-21
	slab(Rect2(x,y,w,h),Color("162926fb"),7,Color("ecc17e"),1)
	for i in items.size():text(items[i],x+18,y+23+i*26,17,IVORY if i==0 else BEIGE)
func draw_field():
	if hud_hidden:return
	draw_player_meters()
	draw_dial()
	draw_hudbar()
	if game.at_sea():draw_sailing()
	draw_goal()
	if not cfg.hints and not game.traveling():draw_pin()
	draw_activity()
	draw_messages()
	if cfg.showfps:text(str(Engine.get_frames_per_second())+" FPS",346,54,16,IVORY,-1,LEFT,1,3)

func draw_sailing():
	var trip=game.s.voyage
	var r=Rect2(40,252,278,106)
	var on=add_area("mend",r,"点此修船    ·    需要 1 份木材，修复 42 点耐久\n箭头指向顺风方向。船身低于 25% 会减速。")
	slab(r,Color("294d42") if on else PANEL,11,BRASS,2)
	texture_grain(r.grow(-5))
	var p=Vector2(91,304)
	dot(p,35,Color("eed5a4"),BRASS,2)
	dot(p,29,Color("f3dfa6"),MUTE,1)
	var wind=game.sea_wind().rotated(stage.angle)
	var side=wind.orthogonal()
	fill_poly([p+wind*27,p-wind*17+side*12,p-wind*10,p-wind*17-side*12],RED)
	for i in 8:
		var v=Vector2.from_angle(TAU*i/8.)
		draw_line(p+v*29,p+v*34,INK,1.75,true)
	var title="航行中" if game.afloat() else "已靠岸"
	text(title,144,278,18,IVORY,-1,LEFT,1)
	text("%d%%"%ceili(trip.hull),212,278,19,HONEY,74,RIGHT,1)
	progress_bar(Rect2(145,300,142,10),trip.hull*.01,Color("89c08a") if trip.hull>25 else Color("fa7549"),DEEP)
	stamp("stock3",156,331,25)
	text("×1  修理船身" if trip.hull<99.99 else "顺风航行更快",175,331,16,HONEY if on else IVORY)
