extends SceneTree
const Land=preload("res://core/land.gd")
func _init():
	var sim=Land.new()
	for seed_num in [8821,2026,11,98114,51937,13777,7173,99]:
		var t=Time.get_ticks_msec()
		sim.init_world(0,seed_num)
		var lap=Time.get_ticks_msec()
		var route=sim.path_to(sim.s.pos,Vector2(-4,-11),2.4)
		print(seed_num," ms ",lap-t," fixed ",sim.world.objects.size()," mobs ",sim.world.mobs.size()," bridge ms ",Time.get_ticks_msec()-lap," route ",route)
		assert(route.size()>0 and route[-1].distance_to(Vector2(-4,-11))<=2.5)
		assert(sim.walkable(sim.s.pos))
		for p in sim.SHRINES.slice(0,3):
			assert(sim.wet_land(p)>1)
		sim.step_layer(1,Vector2.ZERO)
		assert(sim.walkable(sim.s.pos))
		var cavern=sim.path_to(sim.s.pos,sim.SHRINES[3],2.3)
		print("underworld ",cavern.size()," end ",cavern[-1])
		assert(cavern[-1].distance_to(sim.SHRINES[3])<2.4)
	quit()
