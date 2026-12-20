extends SceneTree
const Game=preload("res://core/actions.gd")
var a=Game.new()
func collect(k:String):
	var o=a.closest_kind([k],a.s.pos,15)
	assert(not o.is_empty())
	a.interact("use",o.id)
	for i in 800:
		a.player_step(1.0/60.0,Vector2.ZERO,false,false)
		if a.target_id==0:break
	print(k," at ",a.s.pos," ticks_done ",a.s.stats.harvest," target ",a.target_id)
	assert(a.target_id==0)
func _init():
	a.init_world(0,1855)
	collect("sticks")
	collect("flint")
	assert(a.craft("axe"))
	collect("grass")
	collect("tree")
	assert(a.craft("fire"))
	assert(a.put_down(a.nearest_free(a.s.pos+Vector2(0,2))))
	print("PASS first loop, bag ",a.s.bag.slice(0,7))
	quit()
