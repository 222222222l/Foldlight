extends SceneTree
## The fast pathfinder must agree with the collision predicate at every sampled cell.
const Sim=preload("res://core/simulation.gd")
var sim=Sim.new()
var cells=0
var mismatch=0
var ranges=[]
func _init():
	for seed_num in [2026,982714,7,220187]:
		sim.setup(0,seed_num)
		for pos in [Vector2(-11,-18),Vector2(17.08,-6),Vector2(13,1),Vector2(52,-75),Vector2(-75,50),Vector2(-33,-27),Vector2(-65,-14)]:
			check_grid(pos)
		sim.step_layer(1,Vector2.ZERO)
		for pos in [Vector2(26,-45),Vector2(-8,-11),Vector2(-46,21)]:check_grid(pos)
	print("NAV GRID CHECK cells=",cells," mismatched=",mismatch," worst_grid_us=",ranges.max())
	quit(1 if mismatch!=0 else 0)
func check_grid(origin:Vector2):
	var grid=AStarGrid2D.new()
	var dims=Vector2i(56,59)
	var step=.45
	var r=sim.PLAYER_R+.02
	grid.region=Rect2i(Vector2i.ZERO,dims)
	grid.cell_size=Vector2.ONE*step
	grid.offset=origin
	grid.update()
	var begin=Time.get_ticks_usec()
	sim._closed_cells(grid,origin,dims,step,r)
	ranges.append(Time.get_ticks_usec()-begin)
	for x in dims.x:
		for y in dims.y:
			var p=origin+Vector2(x,y)*step
			cells+=1
			if grid.is_point_solid(Vector2i(x,y))!=not sim.walkable(p,r):
				mismatch+=1
				if mismatch<5:print("mismatch ",p," grid solid=",grid.is_point_solid(Vector2i(x,y))," near=",sim.wet_land(p))
