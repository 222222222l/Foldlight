extends "res://core/land.gd"
## Friendly encounters, trust, and renewable produce from animals.

func bond(i:int)->Dictionary:
	if not s.bonds.has(i):s.bonds[i]={"met":false,"day":-1,"count":0,"paid":false}
	return s.bonds[i]

func meet(o:Dictionary):
	var i=o.folk
	var d=Almanac.FOLK[i]
	var b=bond(i)
	if not b.met:
		b.met=true
		b.count=mini(Almanac.COST_GIFT,b.count+1)
		journal("结识了"+d[1]+d[0]+"。")
		if s.bonds.values().filter(func(entry):return entry.met).size()==Almanac.FOLK.size():mark("friends")
	sound.emit("page")
	panel.emit("talk",o.id)

func resident_text(i:int)->String:
	var d=Almanac.FOLK[i]
	var b=bond(i)
	if b.paid:return d[7]
	if b.day==day():return "谢谢你，"+hero[0]+"。我把它收好了。明天过来时，我们再多说几句。"
	if i==2 and s.won:return "你看，那边的崖顶亮起来了。有一盏灯在回答我们。"
	if i<8 and s.jobs.get(i,0)==2:return Almanac.JOB_REPLY[i]
	return d[5]

func offer(id:int)->bool:
	var m=world.mobs.get(id,{})
	if m.get("k","")!="folk" or s.pos.distance_to(m.p)>3.2:return false
	var i=m.folk
	var b=bond(i)
	var d=Almanac.FOLK[i]
	if b.count>=Almanac.COST_GIFT:
		if b.paid:return false
		b.paid=true
		give_set(d[4])
		s.mind=minf(s.mind+18,hero[4])
		journal(d[0]+"送了我一份留念。")
		sound.emit("achieve")
		save_point.emit("friendship")
		return true
	if b.day==day():
		say("明天再来送礼吧。","info")
		return false
	if not spend({d[3]:1}):
		say("需要一份"+book.title(d[3])+"。","warn")
		return false
	b.day=day()
	b.count+=1
	s.mind=minf(hero[4],s.mind+6)
	sound.emit("coin")
	say("送出了"+book.title(d[3])+"，心神 +6。","loot",true)
	return true

func nearby_resident(index:=-1)->bool:
	for m in world.mobs.values():
		if m.k=="folk" and (index<0 or m.folk==index) and m.p.distance_to(s.pos)<3.2:return true
	return false

func nurture(m:Dictionary):
	if m.k=="folk":
		meet(m)
		return
	var rewards={"cow":{"milk":2},"goose":{"egg":1,"feather":1},"squirrel":{"nut":3},"owl":{"feather":2},"robin":{"feather":2},"peacock":{"feather":3,"shard":1}}
	var foods={"cow":"grass","squirrel":"seed","robin":"seed","owl":"meat","peacock":"apple"}
	if foods.has(m.k) and not spend({foods[m.k]:1}):
		say("带一份"+book.title(foods[m.k])+"来喂它。","warn")
		sound.emit("deny")
		return
	if rewards.has(m.k):give_set(rewards[m.k])
	if m.k in ["butterfly","cat","peacock"]:
		s.mind=minf(hero[4],s.mind+8)
		say("见到"+display_name(m)+"，心神 +8。","loot")
	m.ready=s.time+day_len*(.75 if m.k!="butterfly" else .42)
	sound.emit("bird" if m.k in ["robin","owl","peacock","goose"] else "pickup")
	flash.emit("heal",m.p,"")

func friendly_word(o:Dictionary)->String:
	if o.k=="folk":return "交谈"
	if o.ready>s.time:return "休息中"
	return {"cow":"喂草取奶","squirrel":"喂菜籽","cat":"抚摸","goose":"拾羽毛","butterfly":"观赏","peacock":"喂苹果","robin":"喂菜籽","owl":"喂生肉","sheep":"剪毛","hen":"拾蛋","dog":"喂食"}.get(o.k,"靠近")


func post_near()->bool:
	return not closest_kind(["postbox","inn","stall"],s.pos,4.6,false).is_empty()
func courier()->bool:
	return s.mail.done.size()==Almanac.MAIL.size()
func recipient()->int:
	return -1 if s.mail.active<0 else Almanac.MAIL[s.mail.active][1]
func map_delivery()->bool:
	var i=recipient()
	if i<0:return false
	var destination=Almanac.FOLK[i][2]
	if i==11:
		s.pins[0]=CAVE_MOUTH
		s.pins[1]=destination
	else:
		s.pins[0]=destination
		if s.level:s.pins[1]=Vector2(0,-2)
	return true
func clear_mail_pin():
	var i=recipient()
	if i<0:return
	var goal=Almanac.FOLK[i][2]
	if s.pins[0]==(CAVE_MOUTH if i==11 else goal):s.pins[0]=NO_POINT
	if s.pins[1]==(Vector2(0,-2) if i!=11 else goal):s.pins[1]=NO_POINT
func take_mail(i:int)->bool:
	if i<0 or i>=Almanac.MAIL.size() or s.mail.done.has(i) or s.mail.active!=-1:return false
	if not post_near():
		say("去驿馆、行商摊位或自己的信筒取信。","warn")
		return false
	s.mail.active=i
	s.mail.since=day()
	map_delivery()
	var who=Almanac.FOLK[recipient()][0]
	journal("接过一封寄给"+who+"的信。")
	sound.emit("page")
	say("已标出"+who+"的住处。","loot",true)
	save_point.emit("mail")
	return true
func return_mail()->bool:
	if recipient()<0 or not post_near():return false
	clear_mail_pin()
	s.mail.active=-1
	sound.emit("tap")
	say("信件已交回，可再次领取。","info")
	return true
func deliver_mail(id:int)->bool:
	var m=world.mobs.get(id,{})
	var i=s.mail.active
	if i<0 or m.get("k","")!="folk" or recipient()!=m.folk or m.p.distance_to(s.pos)>3.15:return false
	if s.mail.done.has(i):return false
	var who=Almanac.FOLK[m.folk][0]
	var mail=Almanac.MAIL[i]
	clear_mail_pin()
	s.mail.done[i]=day()
	s.mail.active=-1
	var b=bond(m.folk)
	b.count=mini(Almanac.COST_GIFT,b.count+1)
	s.mind=minf(hero[4],s.mind+12)
	give_set(mail[5])
	journal("将「"+mail[2]+"」送到了"+who+"手中。")
	if courier():
		journal("走过了完整的邮路。此后，白天在地面行走会更快。")
		say("十二封信都已送达  ·  白天在地表赶路加快 12%","region",true)
	sound.emit("achieve")
	save_point.emit("delivery")
	return true
