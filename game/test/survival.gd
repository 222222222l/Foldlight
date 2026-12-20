extends SceneTree
const Game=preload("res://core/simulation.gd")
const Saves=preload("res://core/saves.gd")
var a=Game.new()
var fs=Saves.new("user://checks/")
func elapsed(sec:float):
	for i in ceili(sec*30.0):a.tick(1.0/30.0)
func _init():
	a.setup(0,87222)
	a.s.autoequip=false
	a.s.time=a.day_len*0.8
	a.s.weather_until=500
	a.world.mobs.clear()
	elapsed(10)
	var dark=a.s.hp
	print("Darkness in 10s: ",dark)
	assert(dark<120)
	a.toggle_light()
	elapsed(6)
	assert(a.lit and a.s.hp>=dark and a.s.gear.light.dur<300)
	a.s.food=0
	var hp=a.s.hp
	elapsed(3.0)
	assert(a.s.hp<hp)
	a.s.food=110
	a.s.weather=1
	elapsed(5)
	assert(a.s.wet>0)
	a.s.weather=0
	a.s.pos=Vector2(-12,-59)
	a.s.first=1
	elapsed(38)
	assert(a.s.temp<0)
	a.give("coat")
	a.equip(a.find_item("coat"))
	print("Before coat: ",a.s.temp,"  air ",a.air_temp," gear ",a.equip_id("body"))
	elapsed(34)
	print("Winter coat: ",a.s.temp)
	assert(a.s.temp>0)
	a.s.pos=Vector2(1,4)
	a.s.weather=0
	a.s.time=a.day_len*2.6
	a.s.first=0
	a.s.hp=75
	a.s.food=80
	assert(a.sleep_until_morning(false))
	assert(a.day()==4 and a.s.hp>75)
	a.s.pos=Vector2(0.2,0.7)
	a.give("twig",2)
	a.injure(999,"碰撞")
	a.tick(0.02)
	assert(a.s.stats.death==1 and a.s.hp>0 and a.s.grave!=a.NO_POINT)
	var bag=a.closest_kind(["grave"],a.s.pos,4)
	a.take_all(bag.id)
	assert(a.has("twig") and a.s.grave==a.NO_POINT)
	var t=Time.get_ticks_msec()
	assert(fs.save(1,a))
	print("First save: ",Time.get_ticks_msec()-t," ms")
	var first=a.count("twig")
	a.give("twig",4)
	assert(fs.save(1,a))
	var m=fs.load_slot(1)
	a.load_state(m)
	assert(a.count("twig")==first+4 and not fs.recovered)
	var f=FileAccess.open(fs.slot_path(1),FileAccess.READ_WRITE)
	f.seek_end(-20)
	f.store_32(0)
	f.close()
	m=fs.load_slot(1)
	a.load_state(m)
	assert(fs.recovered and a.count("twig")==first)
	a.setup(0,873,2)
	a.give("amulet")
	a.equip(a.find_item("amulet"))
	a.injure(2000,"测试")
	a.tick(0.03)
	assert(not a.s.ended and a.equip_id("charm")=="")
	a.injure(2000,"测试")
	a.tick(0.03)
	assert(a.s.ended and a.s.hp==0)
	assert(fs.save(1,a) and fs.best_slot()==0)
	print("PASS | darkness, lantern, starvation, rain, winter clothing, sleep, death, gravestone, save recovery, revival and permadeath")
	quit()
