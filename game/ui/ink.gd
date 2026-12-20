extends Control
## Immediate-mode illustrated book. All pointer regions come from the same rectangles that are painted.
const Book=preload("res://core/book.gd")
const INK=Color("34271e")
const MUTE=Color("755d44")
const RED=Color("a83a24")
const DEEP=Color("182f2b")
const PINE=Color("244c43")
const TEAL=Color("316b57")
const HONEY=Color("f1b658")
const BRASS=Color("bd8b46")
const BEIGE=Color("f4ddb2")
const IVORY=Color("fff1ce")
const CREAM=Color("ffefd0")
const DIM=Color("cab690")
const PAPER=Color("f7e5bc")
const PANEL=Color("142d29f5")
const CRIMSON=Color("a34529")
const LINE=Color("ae8259")
const INSET=Color("eed4a1")
const DARKSHADOW=Color("180e0a66")
const VIEW=Rect2(0,0,1600,900)
const LEFT=HORIZONTAL_ALIGNMENT_LEFT
const CENTER=HORIZONTAL_ALIGNMENT_CENTER
const RIGHT=HORIZONTAL_ALIGNMENT_RIGHT
var art
var game
var stage
var app
var cfg
var store
var atlas:Texture2D
var crest:Texture2D
var maps:=[]
var broken_slots:=[]
var grit:Texture2D
var shade:Texture2D
var gradients:={}
var style:={}
var para_cache:={}
var clickable:Array=[]
var over:=""
var cursor=Vector2.ZERO
var pressed:=""
var origin_mouse=Vector2.ZERO
var dragging:=false
var thumb:=""
var tip:=""
var screen:="cover"
var back_to:=""
var prevview:=""
var selected:=0
var bag_index:=0
var selection:=""
var category:=0
var page_idx:=0
var subpage:=0
var hero_index:=0
var target:=0
var save_index:=1
var new_game:={"seed":2026,"pace":1,"length":1,"mode":1,"first":0,"rich":1,"raids":true,"seasonal":true}
var seed_text:=""
var field_seed:=false
var rebind:=""
var upload_prompt:=""
var prompt_return:=""
var accept_action:=""
var t:=0.0
var entered:=0.0
var hud_hidden:=false
var hovered_tip:=""
var msgs:=[]
var floating:=[]
var banner:={}
var autosave:=""
var saved_at:=-50.0
var pinned:=""
var last_k:=""
var last_t:=-10.0
var village_tab:=0
var book_tab:=0
var hovered_recipe:=""
var prefs_tab:=0
var filter_available:=false
var map_zoom:=1.0
var map_pos:=Vector2.ZERO
var map_start:=Vector2.ZERO
var chart:Texture2D
var chart_rev:=-1
var chart_key:=""
var show_hover:=true
var menu_page:=0
var key_focus:=""
var focus_index:=-1
var last_mouse:=-1.0
var key_nav:=false
var panel_back:=""
var max_width_debug:=0
var map_marker:={}
var season_title:=""
var hint_clock:=0.0
var scroller:=0
var map_origin:=Vector2.ZERO
var theme_map:={}
var tab_return:=""
var time_art:=0.0

func initialize(owner_node,pal,sim,st,fs):
	app=owner_node
	game=sim
	stage=st
	store=fs
	cfg=store.prefs
	art=pal
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	crest=load("res://art/atlas/crest.png")
	grit=paper_noise()
	shade=gradient(Color("0a211de8"),Color("1a1e0e00"),Vector2.RIGHT)
	game.message.connect(note)
	game.leveled.connect(milestone)
	game.flash.connect(popup)
	game.changed_world.connect(clear_map_labels)
	game.panel.connect(open_event)
	refresh_slots()

func refresh_slots():
	maps.clear()
	broken_slots.clear()
	for i in range(1,4):
		var info=store.summary(i)
		maps.append(info)
		if info.is_empty() and store.occupied(i):broken_slots.append(i)

func paper_noise()->Texture2D:
	var rng=RandomNumberGenerator.new()
	rng.seed=843
	var arr=PackedByteArray()
	arr.resize(256*256*4)
	for i in 256*256:
		var p=i*4
		var v=255 if rng.randf()<0.54 else 0
		arr[p]=v
		arr[p+1]=v
		arr[p+2]=v
		arr[p+3]=rng.randi_range(1,17)
	var im=Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,arr)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
func gradient(a:Color,b:Color,axis:Vector2) -> GradientTexture2D:
	var key=str(a,b,axis)
	if gradients.has(key):return gradients[key]
	var texture=GradientTexture2D.new()
	texture.gradient=Gradient.new()
	texture.gradient.set_color(0,a)
	texture.gradient.set_color(1,b)
	texture.width=256
	texture.height=256
	texture.fill_from=Vector2.ZERO
	texture.fill_to=axis
	gradients[key]=texture
	return texture

func note(msg:String,kind:String):
	msg=app.convert_guide(msg)
	if kind=="region":
		banner={"text":msg,"time":t,"img":"","kind":"region"}
		return
	msgs.push_front({"text":msg,"kind":kind,"time":t})
	if msgs.size()>5:msgs.resize(5)
func milestone(id:String):
	if not game.book.achievements.has(id):return
	var d=game.book.achievements[id]
	if app.playing and game.s.done.size() in game.TALENT_MARKS:
		var n=game.TALENT_MARKS.find(game.s.done.size())
		note(["已解锁专长，按 K 选择。","本领间隔缩短了 25%。","两门专长同时生效。"][n],"loot")
	if not store.history.has(id) and app.playing:
		store.history[id]=true
		store.write_prefs()
		banner={"text":d[0],"time":t,"img":d[2],"kind":"award"}
func clear_map_labels():
	floating.clear()

func popup(k:String,p:Vector2,v:String):
	if not app.playing:return
	if k in ["hit","pain","pickup","win"]:floating.append({"k":k,"p":p,"val":v,"at":t})

func face(mode:int)->Font:
	match mode:
		1:return art.bold
		2:return art.title
		3:return art.digits
	return art.font

func measure(s:String,n:int,f:=0)->float:
	return face(f).get_string_size(s,LEFT,-1,n).x

func text(v,x:float,y:float,n:int,col:Color=INK,w:float=-1,align:int=LEFT,f:=0,stroke:=0):
	var strg=str(v)
	if strg=="":return
	var font=face(f)
	var pos=Vector2(round(x),round(y+(font.get_ascent(n)-font.get_descent(n))*0.5))
	if stroke>0:draw_string_outline(font,pos,strg,align,w,n,stroke,Color("1e1814c0"))
	draw_string(font,pos,strg,align,w,n,col)
func center(v,x:float,y:float,n:int,col:Color=INK,f:=0,stroke:=0):
	text(v,x-470,y,n,col,940,CENTER,f,stroke)
func lines(msg:String,w:float,n:int,f:int=0) -> PackedStringArray:
	var key=str(msg,"|",w,"|",n,"|",f)
	if para_cache.has(key):return para_cache[key]
	var out=PackedStringArray()
	for para in msg.split("\n"):
		var line=""
		for c in para:
			if line!="" and measure(line+c,n,f)>w and not c in ["。","，","、","！","？","」","）"]:
				out.append(line)
				line=""
			line+=c
		out.append(line)
	if para_cache.size()>2048:para_cache.clear()
	para_cache[key]=out
	return out
func para(msg:String,x:float,y:float,w:float,n:int,col:Color=MUTE,step:=0,f:=0,align:int=LEFT)->float:
	var row=lines(msg,w,n,f)
	for v in row:
		text(v,x,y,n,col,w+n+2,align,f)
		y+=step if step>0 else n*1.6
	return y

func slab(r:Rect2,c:Color,radius:=6,border:Color=Color.TRANSPARENT,thick:=0):
	var key=str(c,"/",radius,"/",border,"/",thick)
	if not style.has(key):
		var st=StyleBoxFlat.new()
		st.bg_color=c
		st.set_corner_radius_all(radius)
		st.set_border_width_all(thick)
		st.border_color=border
		st.anti_aliasing=true
		style[key]=st
	draw_style_box(style[key],r)
func fill_poly(points:Array,c:Color):
	draw_colored_polygon(PackedVector2Array(points),c)
func paper(r:Rect2,c:=PAPER,rad:=9,shadowed:=true):
	if shadowed:
		slab(Rect2(r.position+Vector2(0,7),r.size).grow(4),Color("170f0d58"),rad+3)
		slab(Rect2(r.position+Vector2(0,5),r.size),Color("734932"),rad,Color("422c1c"),2)
	slab(r,c,rad,Color("623f28"),2)
	slab(r.grow(-5),Color.TRANSPARENT,maxi(2,rad-3),Color("c19a61"),1)
	texture_grain(r.grow(-3))
func texture_grain(r:Rect2,a:=0.85):
	draw_texture_rect(grit,r,true,Color(1,1,1,a))
func diamond(x:float,y:float,r:float,c:=BRASS):
	if r<0.7:return
	fill_poly([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)],c)
func line(x:float,y:float,w:float,col:Color=LINE):
	draw_line(Vector2(x,y),Vector2(x+w,y),col,1.4,true)
func rule(x:float,y:float,w:float,col:Color=BRASS):
	line(x,y,w*0.5-12,col)
	line(x+w*0.5+12,y,w*0.5-12,col)
	diamond(x+w*0.5,y,5.5,col)
	diamond(x+w*0.5-10,y,2.3,col)
	diamond(x+w*0.5+10,y,2.3,col)
func dot(p:Vector2,r:float,c:Color,outline:=Color.TRANSPARENT,width:=0.0):
	draw_circle(p,r,c,true,-1,true)
	if width>0:draw_circle(p,r,outline,false,width,true)
func bookleaf(p:Vector2,v:Vector2,sz:float,c:Color):
	var mid=p+v*(sz*0.5)
	var side=v.orthogonal()*sz*0.195
	fill_poly([p,mid-side,p+v*sz,mid+side],c)
	draw_line(p,p+v*(sz*0.75),Color(c.darkened(.4),.45),0.95,true)
func sprig(p:Vector2,dir:float,size:float,col:Color=BRASS):
	var v=Vector2.from_angle(dir)
	for i in range(1,5):
		var root=p+v*i*size*0.159
		for side in [-1,1]:bookleaf(root,v.rotated(0.72*side),size*(0.25-i*.018),col)
	draw_line(p,p+v*size*0.80,col,1.8,true)
	bookleaf(p+v*size*0.77,v,size*0.25,col)
func picture(tex:Texture2D,box:Rect2,c:=Color.WHITE):
	if not tex:return
	var wh=tex.get_size()
	var fit=wh*minf(box.size.x/wh.x,box.size.y/wh.y)
	var pos=box.get_center()-fit*0.5
	draw_texture_rect(tex,Rect2(pos.round(),fit.round()),false,c)
func stamp(icon:String,x:float,y:float,diam:float,c:=Color.WHITE):
	if icon!="":picture(art.img(icon),Rect2(x-diam*0.5,y-diam*0.5,diam,diam),c)
func mark_icon(id:String,p:Vector2,r:float,chosen:=false):
	dot(p+Vector2.DOWN*3,r+3,DARKSHADOW)
	dot(p,r+1.4,Color("62402c"),Color("261e18"),1.5)
	dot(p,r,Color("f2cc84") if chosen else Color("edd5a6"),HONEY if chosen else BRASS,2.2)
	dot(p,r-3.5,Color("fff1ca"),Color("734828"),1.1)
	stamp(id,p.x,p.y,1.54*r)
func chip(label:String,x:float,y:float,w:float=26.0,h:float=24.0,col:=IVORY,bg:=PINE,n:=15):
	slab(Rect2(x-w*0.5,y-h*0.5,w,h),bg,4,Color("b2844f"),1)
	center(label,x,y-0.5,n,col,1)
func add_area(key:String,r:Rect2,explain:="")->bool:
	if key=="":return false
	clickable.append([key,r,explain])
	var on=key==key_focus if key_nav else r.has_point(cursor)
	if on:
		over=key
		tip=explain
	return on
func touch(p:Vector2)->String:
	for i in range(clickable.size()-1,-1,-1):
		if clickable[i][1].has_point(p):return clickable[i][0]
	return ""
func button(key:String,label:String,r:Rect2,type:=0,available:=true,n:=21,icon:="",explain:="")->bool:
	var on=add_area(key,r,explain)
	var fg=IVORY
	var bg=PINE
	var border=Color("60381f")
	match type:
		1:bg=CRIMSON
		2:
			bg=Color("efd299")
			fg=INK
		3:
			bg=Color("e0b56a")
			fg=INK
		4:
			bg=DEEP
			border=Color("bf8b45")
	if not available:
		bg=Color("ad9771")
		fg=Color("f1dfb9")
	if on:bg=bg.lightened(0.105) if available else bg.lightened(0.05)
	if on and pressed==key:r.position.y+=2
	var shadow=Rect2(r.position+Vector2(0,3),r.size)
	slab(shadow,border.darkened(0.25),7)
	slab(r,bg,7,HONEY if on else border,2)
	slab(r.grow(-4),Color.TRANSPARENT,4,Color(fg,0.33),1)
	texture_grain(r.grow(-4),0.6)
	var mid=r.get_center()
	if icon!="":
		var w=measure(label,n,1)+r.size.y*.66+7
		stamp(icon,mid.x-w/2+r.size.y*.32,mid.y,r.size.y*.68)
		center(label,mid.x+r.size.y*.36+3,mid.y,n,fg,1)
	else:center(label,mid.x,mid.y,n,fg,1)
	return on
func link(key:String,label:String,r:Rect2,chosen:=false,dark:=false,n:=19):
	var on=add_area(key,r)
	var fg=IVORY if dark else MUTE
	if on:fg=HONEY if dark else RED
	if chosen:
		slab(r,RED if not dark else HONEY,6)
		fg=INK if dark else IVORY
	text(label,r.position.x,r.get_center().y,n,fg,r.size.x,CENTER,1)
func topbar(r:Rect2,caption:String,tagline:String="",icon:String="",close_key:="close"):
	paper(r)
	var band=Rect2(r.position+Vector2(8,8),Vector2(r.size.x-16,76))
	slab(band,PINE,6)
	texture_grain(band)
	line(band.position.x+12,band.end.y-6,band.size.x-24,Color("d39c55"))
	var x=r.position.x+34
	if icon!="":
		stamp(icon,x+22,band.get_center().y,51)
		x+=66
	text(caption,x,band.get_center().y-1,32,IVORY,-1,LEFT,2)
	if tagline!="":text(tagline,x+measure(caption,32,2)+28,band.get_center().y+1,17,Color("edd5a6"))
	if close_key!="":cross_btn(close_key,r.end.x-50,band.get_center().y-1)

func cross_btn(key:String,x:float,y:float):
	var on=add_area(key,Rect2(x-25,y-25,50,50),"返回   Esc")
	var pos=Vector2(x,y)
	dot(pos,18,CRIMSON if on else DEEP,HONEY if on else BRASS,1.7)
	draw_line(pos-Vector2(6,6),pos+Vector2(6,6),IVORY,2.2,true)
	draw_line(pos-Vector2(-6,6),pos+Vector2(-6,6),IVORY,2.2,true)

func progress_bar(r:Rect2,fraction:float,c:Color,bg:=Color("533b2c"),stroke:=false):
	slab(r,bg,ceili(r.size.y*.5))
	if fraction>0:
		var q=r.grow(-1.5)
		q.size.x*=clampf(fraction,0,1)
		slab(q,c,ceili(q.size.y*.5))
	if stroke:slab(r,Color.TRANSPARENT,ceili(r.size.y*.5),Color("ac8250"),1)
func warm_fade(strength:=0.58):
	draw_rect(VIEW,Color(0.028,0.069,0.054,strength))
func open_event(_what:String,_idx:int):pass
