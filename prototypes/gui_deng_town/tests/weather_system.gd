extends SceneTree

var failed := false

func _initialize():
	call_deferred("run")

func check(ok: bool, message: String):
	if not ok:
		failed = true
		push_error(message)

func run():
	var scene = preload("res://examples/architecture/inn_walk.tscn").instantiate()
	scene.capture_mouse = false
	root.add_child(scene)
	var player = scene.get_node("Player")
	player.playback_enabled = false
	var field = scene.get_node("Sample/Influence")
	var river = scene.get_node("Sample/Canal")
	var world = scene.get_node("Sample/Atmosphere")
	var weather = scene.get_node("Weather")
	weather.set_process(false)
	for i in 6:
		await physics_frame
	var initial = weather._original
	var baseline = field.mask
	var moss_id = scene.get_node("Sample/Moss")._output.get_instance_id()
	var rain_spot := Vector3(-0.51,0,6.6)
	var saved = field.rain
	weather.target_rain = 0.
	weather.advance(60.)
	check(field.puddle_world(rain_spot)<0.01 and not weather._rain.visible,"Dry start")
	check(field.sample_world(Vector3(-6.55,0,8)).r>0.8,"Bank dried out")
	weather.target_rain = 1.
	weather.advance(2.)
	check(is_equal_approx(weather.intensity,0.5) and weather.surface_water<0.2,"Soak gradient")
	check(weather._rain.multimesh.visible_instance_count==2900,"Rain density")
	check(weather._streams[0].playing and weather._streams[0].stream.loop and weather._streams[1].stream.loop,"Audio loop")
	weather.advance(18.)
	check(weather._rain.visible and field.puddle_world(rain_spot)>0.95,"Puddles")
	check(world.environment.fog_density>initial.fog_density,"Rain fog")
	check(river._material.get_shader_parameter("rain_strength")==1.,"River rainfall")
	river.ripple(Vector3.ONE)
	check(river._material.get_shader_parameter("impact")==Vector2.ONE,"Foot ripple lost")
	var outdoors = weather._streams[0].volume_db
	player.position = Vector3.ZERO
	weather.advance(2.)
	check(weather.exposure<0.01 and field.sample_world(player.position).r<0.01,"Dry interior")
	check(weather._streams[0].volume_db<outdoors-20. and weather._streams[1].volume_db>outdoors-10.,"Indoor sound")
	check(weather._material.get_shader_parameter("shelter")==field.weather_texture,"Missing rain mask")
	player.position = Vector3(0,0,8)
	weather.advance(2.)
	check(weather.exposure>0.99,"Exit shelter")
	weather.target_rain = 0.
	weather.advance(4.)
	check(not weather._rain.visible and not weather._streams[0].playing and not weather._streams[1].playing,"Rain stop")
	check(field.puddle_world(rain_spot)>0.8 and river._material.get_shader_parameter("rain_strength")==0.,"Standing water after rain")
	weather.advance(40.)
	await physics_frame
	check(field.puddle_world(rain_spot)==0. and field.mask==baseline and field.rain==saved,"Dry cycle rebaked field")
	check(moss_id==scene.get_node("Sample/Moss")._output.get_instance_id(),"Vegetation was regenerated")
	weather.target_rain = 1.
	weather.sound_enabled = false
	weather.advance(10.)
	field.rebuild()
	check(weather._material.get_shader_parameter("shelter")==field.weather_texture,"Updated mask stale")
	weather.free()
	check(world.environment==initial and field._surface_water<0. and river._material.get_shader_parameter("rain_strength")==0.,"Weather cleanup")
	scene.free()
	await process_frame
	OS.delay_msec(350)
	if not failed:
		print("PASS dry, soak, fog, shelter audio, rain mask, river rings, drying, stable planting and cleanup")
	quit(1 if failed else 0)
