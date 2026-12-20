extends "res://test/ui_run.gd"
## Inspect every wildlife paper joint and resident at walking speed, in both directions.
func run():
	app.test_mode=true
	root.add_child(app)
	await wait_frames(7)
	g=app.game
	stage=app.stage
	ui=app.ui
	app.begin(0,2,ui.new_game)
	g.s.angle=0
	g.s.zoom=.84
	g.s.time=g.day_len*.27
	g.s.pos=Vector2(0,15)
	for o in g.around(g.s.pos,18):g.erase_fixed(o)
	ui.cfg.tilt=0
	ui.hud_hidden=true
	g.ui_lock=true
	var rows=[
		["dragon","raven","scorpion","stag","bear","golem"],
		["duck","hen","sheep","cow","goose","deer","boar","toad","badger","rabbit","cat","squirrel","fox","dog","lizard","wolf"],
		["owl","bee","bat","robin","butterfly","peacock","hornet","shade","spider"],
		["crab","seal","gull","kraken"],
		["folk","folk","folk","folk","folk","folk","folk","folk","folk","folk","folk","folk"]]
	var visited={}
	for i in rows.size():
		g.world.mobs.clear()
		var count_in_row=[3,4,3,2,4][i]
		for j in rows[i].size():
			var k=rows[i][j]
			var x=4.18*(j%count_in_row-(count_in_row-1)*.5)
			var y=[6.,3.74,4.2,4.1,4.2][i]*(floorf(float(j)/count_in_row)-(float(rows[i].size())/count_in_row-1)*.5)+.6
			var active=g.spawn_mob(k,g.s.pos+Vector2(x,y),{"folk":j,"move":Vector2.RIGHT*2.95,"face":Vector2.RIGHT})
			if i==2:active.h*=1.66
			visited[k]=true
		stage.invalidate()
		await wait_frames(12)
		stage.character.visible=false
		for chunk in stage.patches.values():chunk.visible=false
		await wait_frames(3)
		verify(stage.beasts.size()==rows[i].size(),"all actors drawn in group "+str(i))
		for data in stage.beasts.values():
			var shape=data.shape
			verify(not shape.parts.is_empty() and shape.transform.is_finite() and shape.facing==1,"right-facing "+data.o.k)
		await shot("hinge"+str(i))
		for m in g.world.mobs.values():m.face=Vector2.LEFT
		await wait_frames(10)
		for data in stage.beasts.values():
			verify(data.shape.facing==-1 and data.shape.transform.is_finite(),"left-facing "+data.o.k)
		if i==0:await shot("hingeLeft")
	verify(visited.size()==g.book.mobs.size(),"all species exercised")
	print("HINGES ",steps," failed ",failed)
	quit(int(failed))
