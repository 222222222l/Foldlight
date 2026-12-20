extends SceneTree
const Stage=preload("res://world/stage.gd")
const Palette=preload("res://world/palette.gd")
const Sim=preload("res://core/simulation.gd")
const Journal=preload("res://core/saves.gd")
var g=Sim.new()
var st=Stage.new()
var fs=Journal.new("user://checks/")
func _init():call_deferred("run")
func run():
	g.setup(0,2026)
	var a=Palette.new()
	root.add_child(st)
	st.setup(a,g,fs.prefs)
	for config in [["cover",Vector2(0,-3.45),0.32,0.0],["arrival",Vector2(0,.8),0.23,-0.29],["river",Vector2(0,-4.55),0.31,-0.31],["night",Vector2(0,-7.0),0.88,0.0],["sand",Vector2(12,49),0.38,0.23],["snow",Vector2(32,-34),0.39,-0.12],["autumn",Vector2(-5,-1),0.67,-0.66],["cave",Vector2(0,0),0.54,0.0]]:
		if config[0]=="cave":g.step_layer(1,Vector2.ZERO)
		st.menu=config[0]=="cover"
		g.s.pos=config[1]
		g.s.face=Vector2(0.7,1.0) if config[0] in ["arrival","cover"] else Vector2(-0.5,-1.0)
		g.s.time=g.day_len*config[2]
		g.s.light=(config[0] in ["night","cave"])
		g.s.angle=config[3]
		st.invalidate()
		for j in 9:
			st.draw_frame(1.0/60)
			await process_frame
		await RenderingServer.frame_post_draw
		var photo=root.get_texture().get_image()
		photo.save_png(ProjectSettings.globalize_path("res://../work/"+config[0]+".png"))
		print(config[0]," lens ",st.hero_center," canvas ",root.get_visible_rect()," drawn ",st.fixed.size()," ",st.beasts.size()," drawcalls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
