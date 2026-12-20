extends SceneTree
## Isolated fixtures exercise interaction timing, combat, talents and durability.
const Simulation=preload("res://core/simulation.gd")
var g=Simulation.new()
var passes=0
var failures=0
const START=Vector2(0,.8)
func check(ok:bool,why:String):
	if not ok:
		failures+=1
		push_error("CHECK FAILED | "+why)
	else:passes+=1
func reset(person:=0):
	g.setup(person,2026)
	g.world.mobs.clear()
	g.s.pos=START
	g.immune=0.0
	g.s.time=50
	g.s.weather_until=1e8
func advance(n:int,fight:=false):
	for i in n:g.tick(.05,Vector2.ZERO,false,fight)
func equip(id:String):
	g.give(id)
	check(g.equip(g.find_item(id)),"equip "+id)
func _init():
	fish_test()
	animals()
	fight_test()
	gear_test()
	specials()
	cast_test()
	print("ENCOUNTERS | ",passes," checks, ",failures," errors")
	quit(int(failures>0))

func fish_test():
	reset(7)
	var school=g.add_fixed("fishspot",START+Vector2.RIGHT*1.8)
	var start_count=g.count("fish")
	g.interact("use",school.id)
	check(not g.fishing.is_empty() and g.fishing.timer<1.8,"fast cast")
	g.interact()
	check(g.count("fish")==start_count and g.fishing.is_empty(),"reel too soon")
	g.interact("use",school.id)
	advance(83)
	check(g.fishing.is_empty() and g.s.gear.hand.dur==20,"too late, no tool charge")
	g.interact("use",school.id)
	g.tick(.05,Vector2.LEFT)
	check(g.fishing.is_empty(),"move to cancel")
	g.interact("use",school.id)
	advance(38)
	check(g.fishing.get("bite",false),"prompt active")
	g.interact()
	check(g.count("fish")==start_count+2 and g.s.stats.fish==1 and g.s.gear.hand.dur==19,"double catch")
	g.interact("use",school.id)
	check(g.fishing.is_empty() and school.ready>g.s.time,"pond depletion")
	reset()
	var pond=g.add_fixed("fishspot",START+Vector2.LEFT*1.7)
	g.interact("use",pond.id)
	check(g.fishing.is_empty(),"no rod")
	equip("rod")
	g.interact("use",pond.id)
	for n in 80:
		g.tick(.05)
		if g.fishing.bite:break
	g.reel()
	check(g.count("fish")==1,"single catch")
func animals():
	reset()
	var chicken=g.spawn_mob("hen",START+Vector2.LEFT)
	g.interact("use",chicken.id)
	g.interact("use",chicken.id)
	check(g.count("egg")==1,"one egg per cooldown")
	var ram=g.spawn_mob("sheep",START+Vector2.RIGHT)
	g.interact("use",ram.id)
	check(not g.has("wool"),"no shears")
	g.give("shears")
	g.interact("use",ram.id)
	check(g.count("wool")==3 and g.s.bag[g.find_item("shears")].dur==21,"shear and consume wear")
	check(g.nearby(true).is_empty(),"auto target ignores livestock")
	var dog=g.spawn_mob("dog",START+Vector2.UP)
	g.interact("attack",dog.id)
	check(not dog.tame and dog.hp==g.book.mobs.dog.hp,"dog protected")
	g.give("meat")
	g.interact("use",dog.id)
	check(dog.tame and g.s.pet==dog.id and not g.has("meat"),"tame companion")
	var wolf=g.spawn_mob("wolf",dog.p+Vector2.RIGHT)
	dog.cd=0
	g.animal_step(dog,.05)
	check(wolf.hp<g.book.mobs.wolf.hp,"companion attacks")
	g.step_layer(1,Vector2.ZERO)
	check(g.world.mobs.has(dog.id) and not g.s.levels[0].mobs.has(dog.id) and dog.p.distance_to(g.s.pos)<3,"companion follows underground")
	g.step_layer(0,START)
	check(g.world.mobs.has(dog.id) and not g.s.levels[1].mobs.has(dog.id),"returns without duplicate")
	dog.ready=0
	dog.hp=3
	g.s.mind=12
	g.interact("use",dog.id)
	check(dog.hp>28 and g.s.mind==19,"pet recovery")

func fight_test():
	reset(5)
	var wolf=g.spawn_mob("wolf",START+Vector2.RIGHT*5)
	g.interact("attack",wolf.id)
	advance(6)
	check(g.count("arrow")==11 and g.projectiles.size()==1,"arrow release")
	advance(7)
	check(wolf.hp<g.book.mobs.wolf.hp-39,"hunter damage")
	advance(25)
	check(not g.world.mobs.has(wolf.id) and g.has("meat") and g.has("hide") and g.s.stats.kills==1,"kill and loot")
	g.spend({"arrow":g.count("arrow")})
	check(g.attack_reach()<2.0,"empty quiver")
	reset(11)
	wolf=g.spawn_mob("wolf",START+Vector2.RIGHT*5.5)
	g.interact("attack",wolf.id)
	advance(13)
	check(wolf.slow>1.7 and wolf.hp<12,"frost projectile buff and slow")
	reset()
	equip("armor")
	var hp=g.s.hp
	g.injure(20,"test",g.NO_POINT,true)
	check(g.s.hp==hp-10 and g.s.gear.body.dur==37,"armor absorption")
	g.injure(20,"test",g.NO_POINT,true)
	check(g.s.hp==hp-10 and g.s.gear.body.dur==37,"hurt immunity")
	advance(14)
	hp=g.s.hp
	g.start_dodge(Vector2.DOWN)
	g.injure(30,"test",START,true)
	check(g.s.hp==hp and g.dodge_cd>0,"evade")
	advance(6)
	check(g.s.pos.distance_to(START)>1.9 and g.dodge_cd>0,"roll distance")
	g.start_dodge(Vector2.UP)
	check(g.dodge<=0,"cannot chain during cooldown")
	reset()
	var spike=g.add_fixed("spike",START+Vector2.RIGHT*1.8,{"uses":2})
	wolf=g.spawn_mob("wolf",spike.p+Vector2.LEFT*.65)
	g.animal_step(wolf,.05)
	check(spike.uses==1 and wolf.hp==g.book.mobs.wolf.hp-25,"spike trap")
	var w=g.add_fixed("well",START+Vector2.LEFT*2.1)
	check(g.manage(w.id,"drink") and not g.walkable(w.p),"cooling well retains collision")
	var mine=g.add_fixed("ore",START+Vector2.DOWN*2.7,{"ready":g.s.time+9999})
	g.placement="fire"
	check(g.walkable(mine.p) and g.place_reason(mine.p)=="此处已有东西","do not build on regrowing deposit")

func gear_test():
	reset()
	equip("sword")
	g.give("sword")
	g.s.gear.hand.dur=29
	g.wear_tool("sword")
	check(g.message_log[0][0].contains("磨刀架"),"alert at 20 percent")
	g.wear_tool("sword",28)
	check(g.equip_id("hand")=="sword" and g.s.gear.hand.dur==140 and not g.has("sword"),"auto replacement")
	g.s.autoequip=false
	g.give("sword")
	g.damage_gear("hand",141)
	check(g.has("sword") and g.equip_id("hand")=="","respect manual gear")
	g.s.autoequip=true
	g.give("lantern")
	g.toggle_light()
	g.damage_gear("light",304)
	check(g.s.light and g.s.gear.light.dur==300 and g.s.bag[g.find_item("lantern")].dur==0,"empty lamp retained")
	g.damage_gear("light",307)
	g.give("sap")
	g.toggle_light()
	check(g.s.light and g.s.gear.light.dur==160 and not g.has("sap"),"refuel lamp")
	equip("boots")
	var thorn=g.add_fixed("cactus",START+Vector2.DOWN)
	var healthy=g.s.hp
	g.harvest(thorn,"")
	check(g.has("cactus") and g.s.hp==healthy,"boots prevent prick")
	g.unequip("charm")
	thorn.ready=0
	g.harvest(thorn,"")
	check(g.s.hp<healthy,"prick damage")
	g.s.mind=4
	g.shadow_cd=0
	advance(6)
	check(g.closest_shade()<10,"low mind illusion")
	g.s.mind=100
	g.on_dawn()
	check(g.closest_shade()>15,"recovered by dawn")

func specials():
	for i in 4:
		reset()
		var kind=g.Book.BOSS[i]
		var foe=g.spawn_mob(kind,START+Vector2.RIGHT*3)
		g.special_attack(foe)
		check(g.dangers.size()==[5,6,3,5][i],"pattern "+kind)
		if i==3:check(g.projectiles.size()==5 and g.world.mobs.size()==2,"raven bolts and minion")
		g.hit_mob(foe,2000,START)
		check(g.s.bosses.has(kind) and g.has(g.Book.RELICS[i]),"relic "+kind)
		g.projectiles.clear()
		var hp=g.s.hp
		g.shots_step(3)
		check(g.dangers.is_empty() and g.s.hp==hp,"hazard cancellation "+kind)
	reset()
	g.s.pos=g.TOWER+Vector2.DOWN*1.8
	var tower=g.closest_kind(["tower"],g.s.pos,4)
	g.give("shard",8)
	check(not g.manage(tower.id,"dragon"),"victory gate")
	g.s.won=true
	check(g.manage(tower.id,"dragon") and g.count("shard")==5,"dragon tribute")
	var drake=g.obj(g.s.red_dragon)
	check(drake.get("boss",false) and not g.manage(tower.id,"dragon"),"single dragon")
	check(g.manage(tower.id,"dragon_track") and g.s.pins[0]==drake.p,"dragon tracking")
	g.special_attack(drake)
	check(g.dangers.size()==10,"dragon first circle")
	g.dangers.clear()
	g.special_attack(drake)
	check(g.dangers.size()==13,"dragon second circle")
	g.hit_mob(drake,10000,g.s.pos)
	check(g.s.red_dragon==0 and g.s.done.has("dragon") and g.has("amulet"),"dragon down")
	check(not g.manage(tower.id,"dragon"),"no same-day repeat")
	g.s.time+=g.day_len
	check(g.manage(tower.id,"dragon"),"next day challenge")

func cast_test():
	var people={}
	var base_view=0
	var base_speed=0.0
	for i in 12:
		reset(i)
		people[g.hero[0]]=true
		check(g.s.hp==g.hero[2] and g.s.food==g.hero[3] and g.s.mind==g.hero[4],"base stats "+str(i))
		for item in g.hero[7]:
			var n=g.count(item)
			for slot in g.s.gear:
				if g.equip_id(slot)==item:n+=1
			check(n>=g.hero[7][item],"starting gift "+str(i)+" "+item)
		if i<=1:
			g.tick(.05,Vector2.DOWN)
			if i==0:
				base_speed=g.motion.length()
				base_view=g.world.seen.size()
			else:
				check(base_view>g.world.seen.size() and base_speed>g.motion.length()*1.14,"courier")
		match i:
			1:
				var oak=g.add_fixed("tree",g.s.pos+Vector2.RIGHT)
				var n=g.count("log")
				for q in 2:g.harvest(oak,"axe")
				check(g.count("log")==n+4,"lumberjack")
			2:
				var garden=g.add_fixed("farm",START+Vector2.DOWN,{"built":true,"work":"","finish":0.0})
				check(g.manage(garden.id,"seed") and garden.finish-g.s.time<.54*g.day_len,"gardener")
				garden.finish=g.s.time
				check(g.manage(garden.id,"collect") and g.count("veg")==5,"gardener yield")
			3:
				var deposit=g.add_fixed("ore",START+Vector2.RIGHT)
				for q in 2:g.harvest(deposit,"pick")
				check(g.count("gold")==3,"miner")
			4:
				g.s.food=10
				g.s.hp=65
				g.use_item(g.find_item("bread"))
				check(g.s.food==57 and g.s.hp==76,"cook")
			5:
				var trap=g.add_fixed("trap",START+Vector2.RIGHT)
				g.reset_trap(trap)
				check(trap.finish-g.s.time<g.day_len*.2,"trap speed")
			6:
				g.s.hp=9.0
				g.use_item(g.find_item("salve"))
				check(g.s.hp==69,"healer")
			7:
				g.s.weather=1
				g.survive(2.0)
				check(is_equal_approx(g.s.wet,.88),"sailor")
			8:
				g.unequip("body")
				g.air_temp=-13
				g.survive(35.0)
				check(g.s.temp>=4.9,"guide resists cold")
			9:
				g.air_temp=49
				g.survive(35.0)
				check(g.s.temp<32 and g.trade_cost(8)<g.book.trades[8][2] and g.trade_cost(22)<g.book.trades[22][2],"merchant")
			10:
				var durability=g.s.gear.hand.dur
				for w in 24:g.wear_tool("hammer")
				check(g.near_station("bench") and g.s.gear.hand.dur>durability-24,"clockmaker")
			11:
				g.s.time=g.day_len*.83
				g.inspect_air()
				advance(177)
				check(g.s.hp==g.hero[2] and g.s.dark>8,"stargazer night grace")
	check(people.size()==12,"twelve distinct travelers")
