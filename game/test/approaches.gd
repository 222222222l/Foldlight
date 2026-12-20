extends SceneTree
## Traverse each bridge at oblique angles from both banks using real movement.
const Sim=preload("res://core/simulation.gd")
var sim=Sim.new()
var trips:=0
var problems:=0
var scenery:=0
var max_ticks:=0
var seeds=[1,2026,97,8832,133792,202612,7456789,999999999]
func test_leg(p:Vector2,q:Vector2,dt:float):
	sim.s.pos=sim.nearest_free(p,.41)
	var end=sim.nearest_free(q,.41)
	sim.reset_transients()
	var start=sim.s.pos
	sim.s.pins[0]=end
	var ok=sim.walk_marker()
	var n=0
	var waypoint=sim.route.duplicate()
	while sim.following_marker and n<1200:
		sim.player_step(dt,Vector2.ZERO,false,false)
		n+=1
		if not sim.walkable(sim.s.pos):ok=false
	trips+=1
	max_ticks=maxi(max_ticks,n)
	if not ok or sim.s.pos.distance_to(end)>2.65 or n>=1200:
		problems+=1
		if problems<12:print("CROSSING ",sim.s.seed," from ",start," to ",end," position ",sim.s.pos," path ",waypoint," ticks ",n," dt ",dt)
func _init():
	for num in seeds:
		sim.setup(0,num)
		for o in sim.world.objects.values():
			if not o.get("fringe",false):continue
			scenery+=1
			assert(o.id not in sim.world.managed and o.id not in sim.world.landmarks)
			assert(sim.closest_kind([o.k],o.p,.01,false).is_empty())
		for bx in sim.world.bridges:
			var center=Vector2(bx,sim.river(bx))
			for i in 10:
				var side=(-1. if i%2==0 else 1.)
				var offset=sin(bx+num*.1+i*1.38)*4.7
				var a=Vector2(offset,side*(4.96+.7*absf(sin(num+bx+i))))
				var b=Vector2(-.83*offset+.18,-side*5.1)
				test_leg(center+a,center+b,[.08,.05,.033,.0167][i%4])
	print("CROSSINGS ",trips," background=",scenery," max_steps=",max_ticks," blocked=",problems)
	quit(1 if problems>0 else 0)
