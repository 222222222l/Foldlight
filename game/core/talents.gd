extends "res://core/faraway.gd"
## A personal field skill is ready on the first day. Each valley's own marks
## open new techniques. The separately stored collection cannot buff a new run.
const TALENTS=[
	["纸鸢乘风","放飞纸鸢，照亮地图上 28 米内的迷雾，奔跑速度提高 36%，持续 9 秒。","stock24",52,"顺风捎信","奔跑时间延长到 16 秒。","引萤","萤火伴行 48 秒，照亮身边。"],
	["回旋斧","携带斧头，伐倒 5 米内最近的 3 棵树。每棵仅磨损一次。","tools14",65,"连山","一次最多伐倒 5 棵树。","取脂","每棵树多收 1 份松脂。"],
	["春风过畦","使 7 米内的田圃、温室和采过的野菜、果树与花草提前半天成熟。","stock7",71,"长夏雨","催熟时间提高到整整一天。","留种","每次另收 3 份菜籽。"],
	["山中回音","携带矿镐，开采 6 米内最近的两处矿石或冰脉。每处仅磨损一次。","tools23",68,"开山","一次最多开采 4 处。","拾珍","额外获得 1 粒金，在地下改为 1 枚星晶。"],
	["旅行小灶","按行囊顺序取一份生肉、鲜鱼、鸡蛋或红菇，随手烤出两份熟食。","food8",65,"野餐篮","可再做出一份，共得三份熟食。","慢火","这一次做出的熟食，保鲜期翻倍。"],
	["燕尾三连","向 8 米内的敌人射出 3 枝飞羽，每枝造成 18 点伤害。不消耗箭。","tools6",36,"连珠","多射出 2 枝飞羽。","缚影","命中后让敌人减速 5 秒。"],
	["一叶回春","消耗一份药草，恢复 35 体力和 20 心神。","stock6",48,"厚敷","额外恢复 25 体力。","暖脉","除去潮湿，体温回到 19 度。"],
	["撒网","在 6 米内有鱼群的水边撒网，一次捕获 2 条鲜鱼，无需钓竿。","tools4",61,"满载","一次捕获 4 条鲜鱼。","河底旧物","网起一枚齿轮。"],
	["霜花结界","驱走寒意，保暖 60 秒。6 米内的敌人减速 6 秒。","magic1",58,"冰凌","每个受影响的敌人受到 24 点伤害。","围炉","保暖延长到 110 秒，立即烘干衣物。"],
	["掌心绿洲","消暑 65 秒，并收集一壶清水。","food6",72,"冰井","多取 2 块冰和一壶清水。","海市","用沙尘掩护自己，免受战斗伤害 7 秒。"],
	["上发条","修复已装备且磨损比例最高的一件器具，恢复其最大耐久的 40%。","stock19",90,"巧手联动","修复全部已装备的器具。","精磨","修复比例提高到 75%。"],
	["星落","借来 55 秒星光，恢复 18 心神，震击 5 米内的敌人，造成 18 点伤害。","tools9",66,"银河","星光延长到 105 秒，改为恢复 32 心神。","陨星","震击半径扩至 8 米，伤害提高到 42 点。"]
]
const TALENT_MARKS=[3,8,15]
const KETTLE={"meat":"roast","fish":"trout","egg":"omelet","mush":"skewer"}

func talent_info()->Array:return TALENTS[s.hero]
func talent_wait()->float:return maxf(s.cooldowns.get("next",0.)-s.time,0.)
func talent_cycle()->float:return float(talent_info()[3])*(.75 if s.done.size()>=TALENT_MARKS[1] else 1.)
func talent_perk(i:int)->bool:
	return s.done.size()>=TALENT_MARKS[2] or (s.done.size()>=TALENT_MARKS[0] and s.cooldowns.get("path",-1)==i)

func set_talent(i:int)->bool:
	if i not in [0,1] or s.done.size()<TALENT_MARKS[0] or s.done.size()>=TALENT_MARKS[2] or s.ended:return false
	if s.cooldowns.has("path") and not near_fire:return refuse("在火堆或驿馆旁可以更换专长。")
	s.cooldowns.path=i
	var title=talent_info()[4+i*2]
	journal("习得了"+title+"。")
	say("掌握专长  ·  "+title,"loot",true)
	sound.emit("achieve")
	save_point.emit("talent")
	return true

func cast_talent()->bool:
	if s.ended or ui_lock or s.hp<=0:return false
	if placement!="" or not fishing.is_empty():return refuse("先完成手头的事。")
	if talent_wait()>.001:return refuse("还要稍等  "+time_text(talent_wait()))
	var perk_a=talent_perk(0)
	var perk_b=talent_perk(1)
	var info=talent_info()
	var effect="ward"
	var cue="magic"
	var txt=""
	var category=s.hero
	# Validate and reserve before any direct damage. Killing a guardian writes
	# a save, which must already contain the new cooldown and the cost.
	var victim_list=[]
	var material=""
	var selected=[]
	var gear_list=[]
	var fish={}
	match category:
		1,3:
			material="axe" if category==1 else "pick"
			if tool_id(material)=="":return refuse("需要带上斧头。" if category==1 else "需要带上矿镐。")
			selected=talent_nodes(material)
			if selected.is_empty():return refuse("靠近可砍伐的树木。" if category==1 else "靠近可开采的矿脉。")
		2:
			for o in around(s.pos,7.):
				if o.get("fringe",false) or o.p.distance_squared_to(s.pos)>49:continue
				if (o.k in ["farm","glass"] and o.finish>s.time) or (o.k in ["berry","flower","grass","reed","carrot","cactus","mush","appletree","sapling"] and o.ready>s.time):selected.append(o)
			if selected.is_empty():return refuse("附近没有正在生长的作物。")
		4:
			for stack in s.bag:
				if stack.get("id","") in KETTLE:
					material=stack.id
					break
			if material=="":return refuse("需要一份生肉、鲜鱼、鸡蛋或红菇。")
		5,8,11:
			var r=8.0 if category==5 or (category==11 and perk_b) else (6.0 if category==8 else 5.0)
			for m in world.mobs.values():
				if dangerous(m) and not sheltered(m) and m.p.distance_squared_to(s.pos)<=r*r:victim_list.append(m)
			if category==5 and victim_list.is_empty():return refuse("八米内还没有敌人。")
			victim_list.sort_custom(talent_nearer)
		6:
			if s.hp>=hero[2] and s.mind>=hero[4] and not (perk_b and (s.wet>0 or absf(s.temp-19)>1.)):return refuse("现在不需要治疗。")
			if not spend({"herb":1}):return refuse("需要一份药草。采摘野花可以找到。")
		7:
			fish=closest_kind(["fishspot"],s.pos,6.)
			if fish.is_empty() or fish.ready>s.time:return refuse("先靠近聚集的鱼群。")
		10:
			for id in ["hand","body","light"]:
				var item=s.gear[id]
				if not item.is_empty() and item.dur<book.items[item.id].wear:gear_list.append(item)
			if gear_list.is_empty():return refuse("已装备的器具都很完好。")
			gear_list.sort_custom(func(a,b):return a.dur/float(book.items[a.id].wear)<b.dur/float(book.items[b.id].wear))
	s.cooldowns.length=talent_cycle()
	s.cooldowns.next=s.time+s.cooldowns.length
	s.cooldowns.casts=s.cooldowns.get("casts",0)+1
	match category:
		0:
			var c=map_tile(s.pos)
			for x in range(-8,9):
				for y in range(-8,9):
					if x*x+y*y<=64:world.seen[c+Vector2i(x,y)]=true
			s.cooldowns.tailwind=s.time+(16 if perk_a else 9)
			if perk_b:s.glow=maxf(s.glow,48.)
			effect="wave"
			cue="wind"
			world_rev+=1
			txt="地图展开，顺风而行"
		1,3:
			var amount=0
			var limit=(3 if category==1 else 2)+(2 if perk_a else 0)
			for o in selected:
				var held=tool_id(material)
				if held=="" or amount>=limit:break
				o.hits=book.flora[o.k].hits-1
				harvest(o,held)
				amount+=1
			if perk_b:
				if category==1:give_set({"sap":amount})
				else:give_set({"shard" if s.level else "gold":1})
			effect="leaf" if category==1 else "spark"
			txt="砍倒 %d 棵树"%amount if category==1 else "开采 %d 处矿脉"%amount
		2:
			var span=day_len*(1. if perk_a else .5)
			for o in selected:
				if o.k in ["farm","glass"]:o.finish=s.time if o.finish-span<=s.time+.00001 else o.finish-span
				else:o.ready=s.time if o.ready-span<=s.time+.00001 else o.ready-span
				o.rev+=1
				flash.emit("leaf",o.p,"")
			world_rev+=1
			if perk_b:give_set({"seed":3})
			txt="催熟了 %d 处作物"%selected.size()
			effect="heal"
		4:
			spend({material:1})
			var meal=KETTLE[material]
			var count_meals=3 if perk_a else 2
			var food=new_item(meal,count_meals)
			if perk_b:food.fresh*=2.
			var n=_pack(s.bag,food,size_bag())
			if n<count_meals:
				food.n=count_meals-n
				drop_loot(food,s.pos)
			s.records[meal]=true
			bag_rev+=1
			txt=book.title(meal)+" ×"+str(count_meals)
			cue="craft"
			flash.emit("pickup",s.pos,book.items[meal].icon)
		5:
			var number=5 if perk_a else 3
			for i in number:
				var m=victim_list[i%victim_list.size()]
				var p=s.pos+s.pos.direction_to(m.p).orthogonal()*(i-(number-1)*.5)*.31
				projectiles.append({"p":p,"start":p,"goal":m.p,"elapsed":0.0,"total":maxf(.13,p.distance_to(m.p)/18.)+i*.051,"kind":"arrow","target":m.id,"dmg":18.0,"snare":5. if perk_b else 0.})
			cue="arrow"
			effect="swipe"
			txt="%d 枝飞羽"%number
		6:
			s.hp=minf(hero[2],s.hp+(60 if perk_a else 35))
			s.mind=minf(hero[4],s.mind+20)
			if perk_b:
				s.wet=0
				s.temp=19.
			effect="heal"
			txt="气息平稳了"
		7:
			fish.ready=s.time+day_len*.21
			give_set({"fish":4 if perk_a else 2})
			if perk_b:give_set({"gear":1})
			s.stats.fish+=1
			mark("fish")
			flash.emit("splash",fish.p,"")
			txt="鲜鱼 ×4" if perk_a else "鲜鱼 ×2"
			cue="splash"
		8,11:
			if category==8:
				s.warm=maxf(s.warm,110. if perk_b else 60.)
				s.temp=maxf(s.temp,16.)
				if perk_b:s.wet=0
				effect="frost"
				txt="寒意消散"
			else:
				s.glow=maxf(s.glow,105. if perk_a else 55.)
				s.mind=minf(hero[4],s.mind+(32 if perk_a else 18))
				effect="spark"
				txt="星光照亮了小径"
			for m in victim_list:
				if category==8:
					m.slow=maxf(m.slow,6.)
					flash.emit("frost",m.p,"")
					if perk_a:hit_mob(m,24,s.pos)
				else:
					flash.emit("spark",m.p,"")
					hit_mob(m,42 if perk_b else 18,s.pos)
		9:
			s.chill=maxf(s.chill,65.)
			s.temp=minf(s.temp,21.)
			give_set({"water":2,"ice":2} if perk_a else {"water":1})
			if perk_b:s.cooldowns.mirage=s.time+7.
			effect="splash"
			txt="清凉如初"
		10:
			var count_fixed=0
			for itm in gear_list:
				var spec=book.items[itm.id]
				itm.dur=minf(spec.wear,itm.dur+ceilf(spec.wear*(.75 if perk_b else .4)))
				count_fixed+=1
				if not perk_a:break
			bag_rev+=1
			cue="craft"
			effect="spark"
			txt="修好了 %d 件器具"%count_fixed
	flash.emit(effect,s.pos,"")
	flash.emit("talent",s.pos,str(category))
	sound.emit(cue)
	say(info[0]+"  ·  "+txt,"loot",true)
	return true

func talent_nearer(a:Dictionary,b:Dictionary)->bool:
	return a.p.distance_squared_to(s.pos)<b.p.distance_squared_to(s.pos)
func talent_nodes(tool:String)->Array:
	var radius=5. if tool=="axe" else 6.
	var group=[]
	for o in around(s.pos,radius):
		if o.get("fringe",false) or o.p.distance_squared_to(s.pos)>radius*radius:continue
		if o.ready>s.time or not book.flora.has(o.k) or o.k=="web" or book.flora[o.k].tool!=tool:continue
		group.append(o)
	group.sort_custom(talent_nearer)
	return group
