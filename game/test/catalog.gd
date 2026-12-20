extends SceneTree
## The reference manual is assembled from the live book, including tested pot combinations.
const Sim=preload("res://core/simulation.gd")
func _init():
	var sim=Sim.new()
	var b=sim.book
	var cast=[]
	for person in b.CAST:
		var talent=sim.TALENTS[cast.size()]
		cast.append({"name":person[0],"role":person[1],"trait":person[5],"effect":person[6],"start":b.material_text(person[7]),"stats":[person[2],person[3],person[4]],"quote":person[8],"talent":talent})
	var recipes=[]
	for key in b.recipes:
		var plan=b.recipes[key]
		var spec=b.spec(key)
		var needs=[]
		for ing in plan.cost:
			assert(b.items.has(ing) and plan.cost[ing]>0)
			needs.append([b.title(ing),plan.cost[ing]])
		recipes.append({"title":spec.label,"note":spec.note,"group":b.CATEGORIES[plan.cat],"ingredients":needs,"output":plan.qty,"station":b.STATIONS[plan.station],"can_batch":sim.repeatable(key),"site":plan.build})
	var pot=[]
	for d in b.Almanac.DISHES:
		var ingredients=[]
		for k in d[1]:
			for amount in d[1][k]:ingredients.append(k)
		while ingredients.size()<4:ingredients.append("salt")
		assert(sim.recipe_for(ingredients)==d[0])
		var def=b.items[d[0]]
		pot.append([def.label,b.material_text(sim.ingredients(ingredients)),def.feed,def.hp,def.mind])
	var temples=[]
	for i in b.BOSS.size():
		temples.append([b.GOALS[i],b.title(b.BOSS[i]),b.SEASONS[b.FESTIVAL[i]],b.material_text(b.TRIBUTE[i])])
	var trips=[]
	for trip in sim.LETTERS:
		trips.append([trip[0],trip[3],sim.time_text(trip[8]),b.material_text(trip[9])])
	var path=ProjectSettings.globalize_path("res://../work/")
	DirAccess.make_dir_recursive_absolute(path)
	var file=FileAccess.open(path+"catalog.json",FileAccess.WRITE)
	var data={"version":ProjectSettings.get_setting("application/config/version"),"cast":cast,"recipes":recipes,"categories":b.CATEGORIES,"cooking":pot,"temples":temples,"trips":trips,"items":b.items.size(),"awards":b.achievements.size(),"kinds":b.mobs.size()-1}
	file.store_string(JSON.stringify(data,"  ",false))
	file.close()
	print("CATALOG ",recipes.size()," plans ",pot.size()," dishes ",cast.size()," travelers")
	quit()
