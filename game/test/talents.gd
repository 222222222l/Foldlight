extends SceneTree
const Sim=preload("res://core/simulation.gd")
const Storage=preload("res://core/saves.gd")
var g=Sim.new()
var saves=Storage.new("user://checks/skills/")
var checks=0
var errors=0
var tag=""
const P=Vector2(2,17)
func check(cond:bool,label:String):
	checks+=1
	if not cond:
		errors+=1
		print("CHECK FAILED | ",tag," ",label)
func clean_start(i:int):
	g.setup(i,2026)
	g.s.pos=P
	g.world.mobs.clear()
	for o in g.around(P,10.):g.erase_fixed(o)
	g.inspect_air()
func stamps(n:int):
	for k in g.book.achievements.keys().slice(0,n):g.s.done[k]=1
func try_hero(i:int,path:int):
	tag=str(i)+"/"+str(path)
	clean_start(i)
	check(g.talent_wait()<=0 and not g.set_talent(0),"new save")
	if path>=0:
		stamps(3)
		check(g.set_talent(path%2) and not g.set_talent(1-path%2),"first choice and switch guard")
		g.add_fixed("fire",P+Vector2.RIGHT,{"fuel":20.})
		g.inspect_air()
		check(g.set_talent(1-path%2) and g.set_talent(path%2),"switch near fire")
	if path==2:stamps(15)
	var a=path in [0,2]
	var b=path in [1,2]
	check(g.talent_perk(0)==a and g.talent_perk(1)==b,"skill availability")
	g.ui_lock=true
	check(not g.cast_talent(),"no paused casting")
	g.ui_lock=false
	if i in [1,2,3,4,5,6,7,10]:
		check(not g.cast_talent() and g.talent_wait()<=0 and not g.s.cooldowns.has("casts"),"failed cast free")
	var before=g.world.seen.size()
	var m={}
	var patch={}
	var shielded=g.spawn_mob("sheep",P+Vector2.DOWN*2)
	var hp=shielded.hp
	var old_gear=0
	var sap=g.count("sap")
	match i:
		1,3:
			for j in 6:
				g.add_fixed("fir" if i==1 else "rock",P+Vector2.from_angle(j*1.047)*(1.8+j*.37))
			old_gear=g.s.gear.hand.dur
		2:
			patch=g.add_fixed("glass",P+Vector2.LEFT,{"work":"corn","finish":g.s.time+g.day_len,"built":true})
			m=g.add_fixed("grass",P+Vector2.UP,{"ready":g.s.time+g.day_len})
			before=g.count("seed")
		4:g.give("mush",2)
		5,8,11:
			m=g.spawn_mob("wolf",P+Vector2.LEFT*3,{"hound":true,"hp":250.})
			g.s.mind=55.
			if i==8:
				g.s.wet=86.
				g.s.temp=-14.
		6:
			g.s.hp=20.
			g.s.mind=48.
			g.s.temp=42.
			g.s.wet=78.
			before=g.count("herb")
		7:
			patch=g.add_fixed("fishspot",P+Vector2.RIGHT*3.)
			before=g.count("fish")
		9:g.s.temp=45.
		10:
			g.s.gear.hand.dur=1
			g.s.gear.body=g.new_item("coat")
			g.s.gear.body.dur=30
			g.s.gear.light=g.new_item("lantern")
			g.s.gear.light.dur=270
	check(g.cast_talent(),"cast")
	var cd=g.talent_info()[3]*(.75 if path==2 else 1.)
	check(is_equal_approx(g.talent_wait(),cd) and g.s.cooldowns.get("casts",0)==1,"duration")
	check(not g.cast_talent() and g.s.cooldowns.get("casts",0)==1,"double-cast denied")
	match i:
		0:
			check(g.world.seen.size()>before+100 and is_equal_approx(g.s.cooldowns.tailwind-g.s.time,16. if a else 9.),"wind and exploration")
			check(g.s.glow==(48. if b else 0.),"fireflies")
			g.player_step(.05,Vector2.UP,false,false)
			check(g.s.pos.distance_to(P)>.33,"quick running")
		1:
			var n=5 if a else 3
			check(g.s.stats.harvest==n and g.s.gear.hand.dur==old_gear-n,"axe wear")
			check(g.count("sap")==sap+n*(2 if b else 1),"sap")
		2:
			var t=g.s.time+(0 if a else g.day_len*.5)
			check(is_equal_approx(patch.finish,t) and is_equal_approx(m.ready,t) and g.count("seed")==before+(3 if b else 0),"spring")
		3:
			var n=4 if a else 2
			check(g.s.stats.harvest==n and g.s.gear.hand.dur==old_gear-n,"pick wear")
			check(g.count("gold")==int(b),"bonus gold")
		4:
			check(g.count("mush")==1 and g.count("skewer")==2+int(a),"meal")
			check(g.s.bag[g.find_item("skewer")].fresh==g.day_len*g.book.items.skewer.life*(2 if b else 1),"meal lifespan")
		5:
			check(g.projectiles.size()==(5 if a else 3),"volley")
			g.shots_step(.91)
			check(m.hp==250.-(90. if a else 54.) and m.slow==(5. if b else 0.) and g.count("arrow")==12,"impact")
		6:
			check(g.count("herb")==before-1 and g.s.hp==(80. if a else 55.) and g.s.mind==68.,"healing")
			check(g.s.temp==(19. if b else 42.) and g.s.wet==(0 if b else 78),"dry")
		7:
			check(g.count("fish")==before+(4 if a else 2) and patch.ready>g.s.time and g.count("gear")==int(b),"fish")
			check(g.s.stats.fish==1 and g.s.done.has("fish"),"catch recorded")
		8:
			check(m.slow==6. and m.hp==250.-(24 if a else 0) and g.s.temp>=16.,"freeze")
			check(g.s.warm==(110. if b else 60.) and g.s.wet==(0 if b else 86),"warm")
		9:
			check(g.s.chill==65. and g.s.temp==21. and g.count("water")==1+int(a) and g.count("ice")==2*int(a),"oasis")
			g.immune=0
			g.injure(30,"test",g.NO_POINT,true)
			check(g.s.hp==g.hero[2]-(0 if b else 30),"physical immunity")
			g.injure(5,"hunger")
			check(g.s.hp==g.hero[2]-(5 if b else 35),"still hungry")
		10:
			check(g.s.gear.hand.dur==1+ceili(32*(.75 if b else .4)),"most worn")
			check(g.s.gear.body.dur==(minf(60.,30.+ceilf(60.*(.75 if b else .4))) if a else 30.) and g.s.gear.light.dur==(300 if a else 270),"repair all")
		11:
			check(m.hp==250-(42 if b else 18) and g.s.mind==55+(32 if a else 18),"starlight")
			check(g.s.glow==(105 if a else 55),"duration")
	check(shielded.hp==hp,"passive animals safe")
	if path==1 or path==2:
		check(saves.save(1,g,true),"save")
		g.load_state(saves.load_slot(1))
		check(g.talent_perk(0)==a and g.talent_perk(1)==b and g.talent_wait()>.1,"saved state")
	g.s.time+=cd+.01
	check(g.talent_wait()==0,"cooldown over")
func edges():
	tag="edge"
	clean_start(1)
	g.s.gear.hand.dur=1
	for j in 3:g.add_fixed("tree",P+Vector2(1+j,1))
	check(g.cast_talent() and g.s.stats.harvest==1 and g.equip_id("hand")=="","last chop")
	clean_start(4)
	g.s.bag[0]=g.new_item("fish",3)
	for j in range(1,g.size_bag()):g.s.bag[j]=g.new_item("axe")
	check(g.cast_talent() and g.count("fish")==2,"cook with full bag")
	var drop=g.closest_kind(["drop"],P,2)
	check(not drop.is_empty() and drop.item.id=="trout" and drop.item.n==2,"overflow on ground")
	clean_start(3)
	g.step_layer(1,Vector2.ZERO)
	stamps(15)
	g.add_fixed("rock",g.s.pos+Vector2.RIGHT)
	check(g.cast_talent() and g.count("shard")>0,"underground")
	clean_start(0)
	g.s.pos=g.TOWER+Vector2.DOWN*2
	stamps(15)
	check(g.cast_talent(),"before mission")
	var left=g.talent_wait()
	check(g.depart(0) and not g.talent_perk(1) and g.talent_wait()==0.,"no cross-world perks")
	g.verdict(-1,"test")
	g.return_valley()
	check(g.talent_wait()==left and g.talent_perk(0) and g.talent_perk(1),"restore valley")
func _init():
	for hero in 12:
		for branch in [-1,0,1,2]:try_hero(hero,branch)
	edges()
	print("TALENT CHECKS ",checks," errors=",errors)
	quit(int(errors>0))
