extends SceneTree
const Book=preload("res://core/book.gd")
func _init():
	var b=Book.new()
	print("FOLDLIGHT: %d heroes, %d items, %d recipes, %d sites, %d creatures, %d resources."%[b.CAST.size(),b.items.size(),b.recipes.size(),b.places.size(),b.mobs.size(),b.flora.size()])
	for id in b.recipes:
		assert(b.items.has(id) or b.places.has(id))
		for req in b.recipes[id].cost: assert(b.items.has(req))
	quit()
