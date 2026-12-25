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
	check(driver.banks.size()==10 and town.has_node("LocalMist/Lake") and driver.fixtures.size()>2 and driver.mineral.size()==6,"bindings")
	check(not driver.fixtures.has(town.desk_light) and not driver.fixtures.back().shadow_enabled,"story isolation")
	town.clock.hour=0.
	town.update_hillside_lighting()
	var inn=town.walk.inn_lamp
	check(town.walk.shades.size()==town.walk.embers.size(),"isolated route lanterns")
	var shade=town.walk.shades[inn]
	var lit=shade.emission_energy_multiplier
	var power=inn.light_energy
	var hanger=inn.get_meta("hanger")
	var pose=hanger.transform
	town.player.unease=true
	town.update_hillside_lighting()
	check(is_equal_approx(power*.06,inn.light_energy) and is_equal_approx(lit*.06,shade.emission_energy_multiplier),"inn story blackout")
	town.player.unease=false
	town.update_hillside_lighting()
	check(is_equal_approx(power,inn.light_energy),"inn recovery")
	var houses=town.get_node("Town/Terraces")
	check(houses.lamp_groups.min()>0 and driver.papers.size()==3,"three lantern groups")
	for mesh in houses.lamp_meshes.values():check(mesh.get_surface_count()==2 and mesh.surface_get_material(0).emission_enabled,"batched lantern frame")
	var glass=houses.paper_light
	check(glass.visible and glass.multimesh.instance_count>=1 and glass.multimesh.instance_count<=5,"sparse windows")
	print("Window lights ",glass.multimesh.instance_count)
	var night=[]
	for role in 3:night.append(driver.papers[role].emission_energy_multiplier)
	check(night[0]>night[1] and night[1]>night[2],"paper light hierarchy")
	var powers={}
	for light in driver.fixtures:
		if light.has_meta("lane_pool"):
			powers[light]=light.light_energy
	check(powers.size()==houses.lamp_groups.reduce(func(a,b):return a+b),"all lamps bound")
	town.clock.hour=12.
	town.update_hillside_lighting()
	check(shade.emission_energy_multiplier<lit*.1 and town.sky.coverage>.8,"overcast and dim paper")
	check(not glass.visible,"no midday glow")
	for role in 3:check(driver.papers[role].emission_energy_multiplier<night[role],"day paper")
	for light in powers:check(light.light_energy<powers[light]*.2,"day light")
	town.clock.hour=0.
	town.update_hillside_lighting()
	check(glass.visible,"dusk restored")
	for light in powers:check(is_equal_approx(light.light_energy,powers[light]),"restored night lamp")
	print("Lantern groups ",houses.lamp_groups," nocturnal paper ",night)
	var dry=driver.mineral[1].get_shader_parameter("wet")
	var lamp=town.walk.embers[0]
	var base=lamp.light_energy
	for i in 25:town.update_hillside_lighting()
	check(is_equal_approx(base,lamp.light_energy),"no drift")
	town.sky.rain=1.
	town.update_hillside_lighting()
	driver.advance(7.,town.sky.effective_rain)
	town.update_hillside_lighting()
	check(not pose.is_equal_approx(hanger.transform),"hanging lantern moves")
	var storm_energy=town.sky.key.light_energy
	town.sky.lightning=true
	town.sky.strike()
	town.update_hillside_lighting()
	check(town.sky.key.light_energy>storm_energy,"lightning retained")
	town.sky.lightning=false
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
	OS.delay_msec(350)
	quit(int(failures>0))
