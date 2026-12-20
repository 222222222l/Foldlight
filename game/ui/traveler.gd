extends "res://ui/letters.gd"
## Compact status dial and a full page in the traveler's own hand.
func draw_skill_dial():
	var spec=game.talent_info()
	var name=spec[0]
	var remaining=game.talent_wait()
	var p=Vector2(263,825)
	var details=name+"   ·   "+app.key_name("talent")+"\n"+spec[1]+"\n右键查看专长  "+app.key_name("profile")
	var on=add_area("talent",Rect2(217,782,91,102),details)
	var key=app.key_name("talent")
	var ready=remaining<=.001
	dot(p+Vector2.DOWN*4,39,DARKSHADOW)
	dot(p,38,PINE if not on else RED,Color("512b19"),2.)
	dot(p,35,Color.TRANSPARENT,HONEY if ready else Color("977250"),2)
	if ready:
		stamp(spec[2],p.x,p.y,52 if not on else 56)
	else:
		stamp(spec[2],p.x,p.y,45,Color(1.,.94,.8,.37))
		var prog=clampf(1.-remaining/game.s.cooldowns.get("length",game.talent_cycle()),.002,1.)
		draw_arc(p,33,-PI*.5,TAU*prog-PI*.5,45,HONEY,3.6,true)
		center(str(ceili(remaining)),p.x,p.y,24,IVORY,1,4)
	chip(key,p.x+28,p.y-26,maxf(25.,measure(key,13)+10),23,IVORY,RED if on else PINE,13)
	center(name,p.x,p.y+48,16,IVORY,1,4)

func draw_profile():
	warm_fade(.66)
	var s=game.s
	var hero=game.hero
	var spec=game.talent_info()
	var num=s.done.size()
	var both=num>=game.TALENT_MARKS[2]
	var can_learn=num>=game.TALENT_MARKS[0]
	var pick=not s.cooldowns.has("path") or game.near_fire
	var status="随时可以施展" if game.talent_wait()<=.001 else "还需 "+game.time_text(game.talent_wait())
	var c=game.talent_cycle()
	var cycle="%d 秒"%c if c==floorf(c) else "%.2f 秒"%c
	topbar(Rect2(183,69,1234,762),"旅人小传","此次旅途中的本领与专长","stock23")
	slab(Rect2(217,182,363,617),Color("ebcf97"),8,Color("b28243"),1)
	slab(Rect2(226,191,345,599),Color.TRANSPARENT,6,Color("c79a58"),1)
	texture_grain(Rect2(227,192,343,597))
	center(hero[1],399,231,21,RED,2)
	var p=Vector2(399,368)
	dot(p,108,Color("f4dbac"),Color("ba8845"),2)
	draw_arc(p,99,0,TAU,100,Color("cc9d61"),1.3,true)
	sprig(Vector2(315,454),-2.18,72,TEAL)
	sprig(Vector2(483,454),-.98,72,TEAL)
	stamp("cast"+str(s.hero),p.x,p.y,229)
	center(hero[0],399,515,33,INK,2)
	center("“"+hero[8]+"”",399,556,16,MUTE,2)
	rule(298,589,202)
	center(hero[5],399,624,22,RED,2)
	para(hero[6],250,658,299,17,INK,27,0,CENTER)
	center("本领已使用  %d  次"%s.cooldowns.get("casts",0),399,755,16,MUTE)
	dot(Vector2(670,234),44,Color("f7dfaf"),BRASS,2)
	stamp(spec[2],670,234,70)
	text(spec[0],738,218,29,PINE,-1,LEFT,2)
	text("间隔 "+cycle+"    ·    "+status,739,259,17,MUTE)
	button("talent","按 "+app.key_name("talent")+" 施展",Rect2(1190,202,171,47),0,true,18,"","返回原地，施展本领")
	para(spec[1],624,311,729,20,INK,32)
	line(622,379,738)
	text("两门专长",623,416,23,PINE,-1,LEFT,2)
	var note="达到 3 枚印记时，可以任选一门。"
	if both:note="两门专长同时生效。"
	elif can_learn:
		note="首次学习可以在任何地方完成。" if not s.cooldowns.has("path") else ("在火边，可以更换专长。" if pick else "去火堆或驿馆旁更换专长。")
	text(note,837,416,17,MUTE,519,RIGHT)
	for i in 2:
		var x=623+i*376
		var selected=game.talent_perk(i)
		var r=Rect2(x,451,358,189)
		slab(r,Color("f7d695") if selected else Color("f7e4be"),7,RED if selected else Color("bb9259"),2 if selected else 1)
		diamond(x+30,484,6,RED if selected else BRASS)
		text(spec[4+i*2],x+50,484,22,RED if selected else PINE,-1,LEFT,2)
		para(spec[5+i*2],x+22,527,314,17,INK,26)
		var word="尚未解锁" if not can_learn else ("已掌握" if selected else ("学习" if not s.cooldowns.has("path") else "换成这一门"))
		if selected or not pick or not can_learn:
			line(x+23,578,312)
			center(word if selected or not can_learn else "在火边更换",x+179,605,18,TEAL if selected else MUTE,1)
		else:button("learn:"+str(i),word,Rect2(x+63,579,232,44),0,true,18)
	text("本次旅途   ·   %d 枚印记"%num,624,686,19,INK,-1,LEFT,1)
	text("查看印记   →",1160,686,17,TEAL if over!="show_marks" else RED,195,RIGHT,1)
	add_area("show_marks",Rect2(1177,663,181,42),"查看本次获得的旅途印记")
	for j in 3:
		var reached=num>=game.TALENT_MARKS[j]
		var x=626+j*248
		dot(Vector2(x+16,747),17,TEAL if reached else Color("d7b77e"),BRASS,1)
		center(str(game.TALENT_MARKS[j]),x+16,746,16,IVORY if reached else INK,1)
		text(["选择专长","间隔缩短 25%","兼得两门专长"][j],x+42,746,17,TEAL if reached else MUTE,-1,LEFT,1)
