extends SceneTree
const SKY := preload("res://addons/day_night/sky.gd")
var errors := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String):
	if not ok:
		push_error(label)
		errors += 1

func run():
	var sky := SKY.new()
	root.add_child(sky)
	sky.hour = 23.5
	sky.cycle_seconds = 48.
	sky._process(2.)
	check(is_equal_approx(sky.hour,.5),"midnight wrap")
	sky.autonomous = false
	sky._process(60.)
	check(is_equal_approx(sky.hour,.5),"external clock advanced")
	check(SKY.daylight(6.)==0. and SKY.daylight(18.)==0. and SKY.daylight(36.)==1.,"twilight boundaries")
	sky.apply_at(12.)
	var env := sky.atmosphere
	var noon := sky.key.light_energy
	var dry := env.fog_density
	sky.rain = 1.
	for i in 50:
		sky.apply_at(12.)
	check(is_equal_approx(env.fog_density,dry+sky.storm_fog) and sky.key.light_energy<noon,"rain accumulates or lacks response")
	sky.rain = 0.
	sky.apply_at(12.)
	check(is_equal_approx(env.fog_density,dry) and sky.key.light_energy==noon,"clear reset")
	sky.apply_at(0.)
	check(sky.key.light_energy<noon and sky._material.get_shader_parameter("moon").y>.5,"night moon")
	var last := sky.key.rotation
	for minute in range(1,1441):
		sky.apply_at(minute/60.)
		check(sky.key.rotation.distance_to(last)<.05,"lighting jump at minute %s"%minute)
		last = sky.key.rotation
	sky.hour = 17.5
	var packed := PackedScene.new()
	check(packed.pack(sky)==OK and ResourceSaver.save(packed,"user://sky_test.tscn")==OK,"save")
	var copy = ResourceLoader.load("user://sky_test.tscn","",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.remove_child(sky)
	root.add_child(copy)
	check(copy.hour==17.5 and copy.get_child_count(true)==2 and copy.atmosphere!=env,"isolated reload")
	copy.free()
	sky.free()
	if not errors:
		print("PASS sky cycle, external clock, twilight, rain recovery, 1440 transitions, isolated scene reload")
	quit(int(errors>0))
