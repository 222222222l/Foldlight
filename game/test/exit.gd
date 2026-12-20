extends SceneTree
const Main=preload("res://main.gd")
var app=Main.new()
func _init():call_deferred("run")
func run():
	app.test_mode=true
	root.add_child(app)
	for i in 9:await process_frame
	app.begin(0,1,app.ui.new_game)
	for i in 15:await process_frame
	print("EXPLICIT EXIT CHECK")
	app.exit_game()
