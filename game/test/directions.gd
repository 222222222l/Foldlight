extends SceneTree
## Progress prompts are pure reads. Only a player's map action should change a pin.
const Sim=preload("res://core/simulation.gd")
var g=Sim.new()
var n:=0
var errors:=0

func check(ok:bool,what:String):
	n+=1
	if not ok:
		push_error("CHECK FAILED | "+what)
		errors+=1

func arrive(i:int):
	var o=g.closest_kind(["shrine"],g.SHRINES[i],1.,false)
	g.s.pos=g.nearest_free(o.p+Vector2(1.74,0))
	return o

func guardian(i:int):
	var altar=arrive(i)
	if not g.season_open(i):g.give_set(g.Book.TRIBUTE[i])
	check(g.manage(altar.id,"summon"),"summon "+str(i))
	var m=g.shrine_guardian(i)
	check(not m.is_empty() and m.k==g.Book.BOSS[i],"find living guardian")
	if m.is_empty():return
	check("已苏醒" in g.shrine_label(i) and g.shrine_route(i)==m.p,"active map status")
	if i==3:
		check(g.next_goal()[3]=="nav_raven" and "已苏醒" in g.next_goal()[0],"active raven prompt")
		check("红圈" in g.next_goal()[1],"attack warning")
	# Snapshot the current position. Tracking must not snap to an obsolete location.
	m.p=g.nearest_free(m.p+Vector2(-1.05,.52))
	check(g.shrine_route(i)==m.p,"updated after movement")
	g.hit_mob(m,2000,g.s.pos)
	check(g.shrine_guardian(i).is_empty() and g.has(g.Book.RELICS[i]),"guard cleared")
	check("已取回" in g.shrine_label(i),"recovered map status")
	if i==3:check(g.next_goal()[3]=="nav_exit","cleared shrine leads to exit")

func walk(p:Vector2)->bool:
	g.s.pins[g.s.level]=p
	if not g.walk_marker():return false
	for step in 3400:
		if not g.following_marker:break
		g.player_step(.046,Vector2.ZERO,false,false)
	return not g.following_marker and g.s.pos.distance_to(p)<2.75

func round_trips():
	for seed_num in [2026,1,97,8832,77,42355,91977,999999999]:
		g.setup(0,seed_num)
		for entry in [g.CAVE_MOUTH,g.CAVE_NORTH]:
			var gate=g.closest_kind(["gate"],entry,1.,false)
			check(not gate.is_empty() and walk(entry),"walk to entrance "+str(entry)+" on "+str(seed_num))
			if gate.is_empty():return
			check(g.manage(gate.id,"layer") and g.s.level==1,"through gate "+str(seed_num))
			if g.s.level!=1:return
			check(walk(g.shrine_route(3)),"approach underground goal")
			check(walk(g.shrine_route(0)),"reach return ladder")
			var stairs=g.closest_kind(["exit"],g.CAVE_EXIT,1.,false)
			check(g.manage(stairs.id,"layer") and g.s.level==0,"climb out")
			check(g.s.pos.distance_to(entry)<3.3 and g.walkable(g.s.pos),"exit stays near original gate")

func _init():
	round_trips()
	for first in range(4):
		for seasonal in [false,true]:
			g.setup(0,2026+first,1,1,1,first,1,false,seasonal)
			check(g.shrine_route(3)==g.CAVE_MOUTH,"valley entrance")
			g.s.pos=Vector2(38,-34)
			check(g.shrine_route(3)==g.CAVE_NORTH,"snow entrance")
			check(g.shrine_route(-1)==g.NO_POINT and g.shrine_route(4)==g.NO_POINT,"ignore invalid destination")
			for i in range(3):
				check(g.shrine_route(i)==g.SHRINES[i],"surface shrine")
				check(("已开放" in g.shrine_label(i))==g.season_open(i),"map season tag")
			g.s.pins[0]=Vector2(1,3)
			g.s.pins[1]=Vector2(4,-2)
			var pins=g.s.pins.duplicate()
			g.step_layer(1,Vector2.ZERO)
			var hint=g.next_goal()
			check(hint[3]=="nav_raven","cave overrides introductory chores")
			check(g.shrine_route(3)==g.SHRINES[3],"shrine in cave")
			for i in 3:check(g.shrine_route(i)==g.CAVE_EXIT,"exit before surface")
			if seasonal and first!=2:
				check("芳春" in hint[0] and g.book.material_text(g.Book.TRIBUTE[3]) in hint[1],"show exact early offering")
				var altar=arrive(3)
				check(not g.manage(altar.id,"summon") and g.next_goal()==hint,"missing tribute leaves hint intact")
				g.give_set(g.Book.TRIBUTE[3])
				check("已备齐" in g.next_goal()[1] and g.affords(g.Book.TRIBUTE[3]),"gift ready before season")
			else:
				check("已开放" in hint[0] and "献" not in hint[1],"available free")
			guardian(3)
			check("夜羽灯芯" in g.next_goal()[0] and "洞口" in g.next_goal()[1],"three seals still missing")
			check(g.s.pins==pins,"no action taken on behalf of player")
			g.load_state(g.s.duplicate(true))
			check(g.next_goal()[3]=="nav_exit" and g.s.pins==pins,"loaded completed cave")
	for sequence in [[0,1,2,3],[3,1,0,2]]:
		g.setup(0,2026,1,1,1,0,1,false,false)
		# A new traveler can complete the quest before accepting the camp tutorial.
		for i in sequence:
			if i==3:g.step_layer(1,Vector2.ZERO)
			elif g.s.level:g.step_layer(0,g.LANDING)
			guardian(i)
		if g.s.level:
			check("已齐" in g.next_goal()[0] and g.next_goal()[3]=="nav_exit","fourth seal underground")
			g.step_layer(0,g.LANDING)
		check(g.next_goal()[3]=="nav_tower" and not g.s.won,"return to tower")
		g.s.pos=g.nearest_free(g.TOWER+Vector2(1.93,0))
		var tower=g.closest_kind(["tower"],g.TOWER,2.,false)
		check(g.manage(tower.id,"victory"),"light tower")
		check("长灯余章" in g.next_goal()[0],"ending before camp still unlocks postgame")
		g.step_layer(1,Vector2.ZERO)
		check("重游" in g.next_goal()[0] and g.next_goal()[3]=="nav_exit","revisit after victory")
	print("DIRECTIONS checks=",n," errors=",errors)
	quit(int(errors!=0))
