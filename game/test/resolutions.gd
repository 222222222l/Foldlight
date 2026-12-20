extends "res://test/ui_run.gd"
## Resize the native window, including non-16:9 shapes, and recheck both
## onscreen hit regions and 3D-to-canvas coordinates after each change.
const SHAPES=[Vector2i(960,540),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1366,768),Vector2i(1776,740),Vector2i(1920,1080)]
func run():
	app.test_mode=true
	root.add_child(app)
	g=app.game
	ui=app.ui
	stage=app.stage
	ui.cfg.keys.clear()
	ui.new_game.seed=2026
	app.begin(0,2,ui.new_game)
	g.s.angle=-.28
	g.s.zoom=1.
	ui.hint_clock=38
	await wait_frames(12)
	for shape in SHAPES:
		root.size=shape
		await wait_frames(8)
		var rect=root.get_visible_rect()
		var canvas=root.get_stretch_transform()
		print("WINDOW ",root.size,"  canvas ",rect," scale ",canvas)
		verify(root.size==shape,"window "+str(shape))
		verify((ui.size-Vector2(1600,900)).length()<2.1,"kept canvas")
		for at in [Vector2(-1.62,.18),Vector2(1.47,.06),Vector2(3.0,2.)]:
			var p=stage.project(at)
			var result=stage.world_point(p)
			verify(rect.has_point(p) and at.distance_to(result)<.015,"ground roundtrip")
		for kind in ["flint","sticks","grass"]:
			var target=g.closest_kind([kind],g.s.pos,4.)
			var at=stage.project(target.p,target.h*.58)
			verify(stage.hit_test(at)==target.id,"pick "+kind)
		for key in ["bag","craft","map","guide","bio"]:
			var before=ui.screen
			await button(key)
			verify(ui.screen!=before and ui.screen==("profile" if key=="bio" else key),"enter "+key)
			var bounded=true
			for hit in ui.clickable:
				if not ui.VIEW.grow(1).encloses(hit[1]):
					print("OFF PAGE ",hit[0],hit[1])
					bounded=false
			verify(bounded,"kept buttons inside page")
			await button("close")
			verify(ui.screen=="play","exit "+key)
		if shape.x in [960,1024,1776]:await shot("window_"+str(shape.x))
	print("RESIZE CHECKS ",steps," failed ",failed)
	quit(int(failed))
