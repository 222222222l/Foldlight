extends "res://ui/atlas.gd"
var far_pos:=0
func far_page():
	var here=game.traveling()
	var entries=game.s.journeys
	var active=game.s.voyage.chapter if here else far_pos
	var page=game.LETTERS[active]
	if not here:
		for i in game.LETTERS.size():
			var info=game.LETTERS[i]
			var r=Rect2(206,261+86*i,354,79)
			var on=add_area("destination:"+str(i),r)
			var sel=i==active
			slab(r,PINE if sel else (CREAM if on else INSET),7,BRASS,1)
			stamp(info[5],251,r.get_center().y,63)
			text(info[0],305,r.get_center().y-15,21,IVORY if sel else INK,-1,LEFT,2)
			var status="最快  "+game.time_text(entries[i].time) if entries.has(i) else Book.SEASONS[info[6]]+"   ·   "+game.time_text(info[8])
			text(status,305,r.get_center().y+19,16,HONEY if sel else MUTE)
		center("已回信  %d / %d"%[entries.size(),game.LETTERS.size()],379,721,20,RED,1)
		rule(261,750,236)
	else:
		stamp(page[5],380,380,192)
		center("还剩  "+game.time_text(game.remaining_time()),380,517,25,RED,2)
		rule(259,556,242)
		var trip=game.s.voyage
		var lines=[]
		if active==0:
			for id in trip.targets:
				var o=game.obj(id)
				lines.append([o.nickname,"已点亮" if trip.delivered.has(id) else "未点亮"])
		elif active==1:
			for id in trip.targets:
				var o=game.obj(id)
				lines.append([o.nickname,"已归栏" if o.safe else ("跟随中" if o.joined else "未找到")])
		elif active==2:
			for dish in game.SOUP_MENU:lines.append([game.book.title(dish),"已上桌" if trip.delivered.has(dish) else ("待上桌" if game.has(dish) else "未烹饪")])
		elif active==4:
			for id in trip.targets:
				var o=game.obj(id)
				lines.append([o.nickname,"已取信" if trip.delivered.has(id) else ("待取信" if o.route==2 and trip.defeated else "待帮忙")])
		else:
			lines=[["守住塔灯",str(game.obj(trip.tower).hp)+" / 260"],["当前波次","%d / 4"%trip.wave]]
			if trip.wave<4:lines.append(["下次来袭",game.WIND_NAMES[trip.wave]+"   "+game.time_text(game.WAVE_TIMES[trip.wave]+trip.start-game.s.time)])
		for i in lines.size():
			text(lines[i][0],241,609+51*i,19,INK,-1,LEFT,1)
			text(lines[i][1],393,609+51*i,18,TEAL,136,RIGHT,1)
	draw_line(Vector2(589,265),Vector2(589,767),LINE,1.4,true)
	text(page[0],646,299,31,PINE,-1,LEFT,2)
	text(page[1],1016,299,19,RED,311,RIGHT,1)
	para(page[2],648,371,683,21,INK,33,2)
	line(650,441,680)
	para(page[3],648,479,683,19,INK,30)
	if here:
		var notice=[
			"行囊里备有斧子。可从背包直接借用工具，不必先卸下武器。",
			"靠近小羊后它就会跟随。下一个路标指向还没有找到的羊，地图中可手动选择羊舍。",
			"玉米羹用玉米、牛乳和两份药草。南瓜浓汤用南瓜、牛乳和两份药草。果酱用两份红莓、蜂蜜和苹果。",
			"靠近木工台制作地刺，放在来袭方向。敌人被引开时，留意塔灯旁是否还有别的威胁。",
			"下水自动展开纸船，靠岸时收起。漂流箱里有木材和干草，可用木材修船。卷须和涌浪落下前避开预警圈。"
		][active]
		para(notice,648,597,679,18,TEAL,30)
		button("retreat","结束这次远行",Rect2(647,701,211,55),2,true,18)
		button("map","查看远行地图",Rect2(1069,699,265,58),1,true,19,"magic13")
	else:
		text("首封回信礼    "+game.book.material_text(page[9]),649,584,18,TEAL,-1,LEFT,1)
		para("出发时会领到远行物资。原山谷的时间和行囊会保留。可中途存档或退出，首次完成会把礼物带回家。",649,635,690,17,MUTE,27)
		if game.at_lighthouse():
			button("depart:"+str(active),"再度出发" if entries.has(active) else "出发",Rect2(1081,706,249,55),1,true,21,"stock23")
		else:
			text("到河湾长灯塔附近出发。",647,733,18,RED)
			button("mark_tower","标出长灯塔",Rect2(1081,706,249,55),0,true,19,"magic13")

func draw_report():
	warm_fade(.71)
	var trip=game.s.voyage
	var page=game.LETTERS[trip.chapter]
	var won=trip.outcome==1
	paper(Rect2(368,109,864,682))
	center("一封回信" if won else "折返山谷",800,184,38,PINE,2)
	rule(584,228,432)
	stamp(page[5],800,325,147)
	center(page[0]+"   ·   "+game.time_text(trip.spent),800,441,24,RED,2)
	para(trip.msg,487,504,623,21,INK,34,2,CENTER)
	var line_text="山谷的时间没有流逝。"
	if won:line_text="已完成重游，保留最快成绩。" if game.s.journeys.has(trip.chapter) else "随信附上    "+game.book.material_text(page[9])
	center(line_text,800,622,18,TEAL,1)
	button("homeward","带着回信归来" if won else "返回长灯塔",Rect2(639,679,322,63),1,true,22,"stock23")
