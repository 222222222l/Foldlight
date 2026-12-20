extends SceneTree
## Walk the same simulated player controller across stored routes, without artificial movement.
const Sim=preload("res://core/simulation.gd")
var g=Sim.new()
var total=0
var failed=0
var longest=0
var worst=0
var measurements=[]
func test_link(p:Vector2,rate:float):
	var start=g.s.pos
	g.s.pins[g.s.level]=p
	var before=Time.get_ticks_usec()
	var ok=g.walk_marker()
	var time=Time.get_ticks_usec()-before
	worst=maxi(worst,time)
	measurements.append(time)
	var j=0
	while g.following_marker and j<4000:
		g.player_step(rate,Vector2.ZERO,false,false)
		j+=1
	longest=maxi(longest,j)
	var distance=g.s.pos.distance_to(p)
	if not ok or distance>2.64 or j>=4000:
		print("BLOCKED ",g.s.seed," from ",start," toward ",p," at ",g.s.pos," distance ",distance," tick ",j," dt ",rate)
		failed+=1
	total+=1
func _init():
	for seed_num in [2026,1,97,8832,77,42355,91977,999999999]:
		g.setup(0,seed_num)
		for p in [g.TOWER,g.SHRINES[0],g.SHRINES[1],g.SHRINES[2],g.CAVE_MOUTH,g.LANDING]:
			test_link(p,.05)
		g.step_layer(1,Vector2.ZERO)
		test_link(g.SHRINES[3],.035)
		test_link(Vector2(0,-2),.035)
	g.setup(0,9879)
	g.s.pins[0]=g.SHRINES[0]
	assert(g.walk_marker() and g.following_marker)
	g.tick(.05,Vector2.LEFT)
	assert(not g.following_marker and g.route.is_empty())
	g.immune=0
	assert(g.walk_marker())
	g.injure(10,"test",g.NO_POINT,true)
	assert(not g.following_marker and g.route.is_empty())
	var wild=g.spawn_mob("rabbit",g.s.pos+Vector2.RIGHT)
	g.interact("use",wild.id)
	assert(g.working.is_empty() and wild.hp==g.book.mobs.rabbit.hp)
	g.interact("attack",wild.id)
	assert(g.working.verb=="attack")
	measurements.sort()
	print("AUTOWALK checks=",total," blocked=",failed," max steps=",longest," max path time ms=",worst*.001," median ms=",measurements[32]*.001," p95 ms=",measurements[60]*.001)
	quit(int(failed>0))
