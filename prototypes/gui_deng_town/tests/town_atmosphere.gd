extends SceneTree
var failures=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		failures+=1

func run():
	var town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 5:await physics_frame
	town.set_physics_process(false)
	var driver=town.ambience_driver
	check(driver.banks.size()==9 and driver.fixtures.size()>2 and driver.mineral.size()==6,"bindings")
	check(not driver.fixtures.has(town.desk_light) and not driver.fixtures.back().shadow_enabled,"story isolation")
	town.clock.hour=0.
	town.update_hillside_lighting()
	var dry=driver.mineral[1].get_shader_parameter("wet")
	var lamp=town.walk.embers[0]
	var base=lamp.light_energy
	for i in 25:town.update_hillside_lighting()
	check(is_equal_approx(base,lamp.light_energy),"no drift")
	town.sky.rain=1.
	town.update_hillside_lighting()
	driver.advance(7.,town.sky.effective_rain)
	town.update_hillside_lighting()
	check(not is_equal_approx(base,lamp.light_energy),"flicker")
	check(driver.mineral[1].get_shader_parameter("wet")>dry and driver.banks[0].rain==1.,"rain wet")
	check(driver.mineral[1].get_shader_parameter("wet")<=.45,"keep stair edges readable")
	check(town.weather.material(4).get_shader_parameter("dew")>.9,"street")
	town.sky.rain=0.
	town.update_hillside_lighting()
	check(driver.mineral[1].get_shader_parameter("wet")>dry and driver.banks[0].rain==0.,"rain stops before drying")
	driver.advance(50.,0.)
	driver.enabled=false
	town.update_hillside_lighting()
	check(driver.mineral[1].get_shader_parameter("wet")==dry and not driver.banks[0].volume.visible,"restore")
	check(town.clock.hour==0. and town.sky.get_child_count(true)==2,"one world")
	print("Town atmosphere failures ",failures," lights ",driver.fixtures.size())
	town.queue_free()
	await process_frame
	quit(int(failures>0))
