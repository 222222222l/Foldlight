extends SceneTree
const Stage=preload("res://world/stage.gd")
const Palette=preload("res://world/palette.gd")
const Sim=preload("res://core/simulation.gd")
const Journal=preload("res://core/saves.gd")
const Title=preload("res://ui/title.gd")
var g=Sim.new()
var st=Stage.new()
var fs=Journal.new("user://checks/")
var playing=false
var muted=false
class Capture:
	extends Title
	func _draw():
		clickable.clear()
		match screen:
			"cover":draw_cover()
			"slots":draw_slots()
			"pick":draw_pick()
			"setup":draw_setup()
func _init():call_deferred("run")
func run():
	g.setup(0,2026)
	g.s.pos=Vector2(0,-3.45)
	g.s.time=0.33*g.day_len
	var a=Palette.new()
	root.add_child(st)
	st.setup(a,g,fs.prefs)
	st.menu=true
	var l=CanvasLayer.new()
	l.layer=5
	root.add_child(l)
	var ui=Capture.new()
	l.add_child(ui)
	ui.initialize(self,a,g,st,fs)
	for v in ["cover","slots","pick","setup"]:
		ui.screen=v
		for i in 6:
			st.draw_frame(1.0/60)
			ui.queue_redraw()
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../work/ui_"+v+".png"))
		print("Done ",v)
	quit()
