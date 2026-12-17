extends SceneTree
const Lane=preload("res://examples/architecture/lantern_lane.tscn")
var scene=Lane.instantiate()

func _initialize():
	run.call_deferred()

func run():
	root.add_child(scene)
	scene.set_physics_process(false)
	for i in 6: await physics_frame
	verify_effects()
	for i in scene.VIEWS.size():
		scene.viewpoint(i)
		var view=scene.camera.global_transform
		for dark in [true,false]:
			scene.lighting(dark)
			assert(scene.camera.global_transform==view)
			assert(scene.lights.visible==dark and scene.paper.emission_enabled==dark)
	scene.viewpoint(0)
	var route:=[Vector2(0,20),Vector2(0,7),Vector2(1,5),Vector2(3.4,2.8),Vector2(3.4,-5.6),Vector2(2.9,-15.6)]
	for night in [false,true]:
		scene.lighting(night)
		for target in route:
			var reached:=false
			for step in 340:
				await physics_frame
				var pos:Vector3=scene.walker.position
				var v:Vector2=target-Vector2(pos.x,pos.z)
				if v.length()<.13:
					reached=true
					break
				scene.walk(Vector3(v.x,0,v.y).normalized(),1./60.)
			print("Route ",target," -> ",scene.walker.position)
			if not reached:
				push_error("Blocked on route")
				quit(1)
				return
		assert(absf(scene.walker.position.y-(0. if night else scene.HEIGHT))<.09)
		route.reverse()
	print("PASS five matching views and walking both ways across stairs")
	quit()

func verify_effects():
	assert(scene.banks.size()==4 and scene.flames.size()==6)
	assert(is_equal_approx(scene.plinths[1].get_shader_parameter("base_height"),scene.HEIGHT))
	assert(scene.stair_stone.get_shader_parameter("stair_edge"))
	scene.lighting(true)
	scene.animate_at(scene.REST_PHASE)
	var start=scene.positions.duplicate()
	var drift=scene.banks[0].drift
	var strength=scene.banks[0].surface.get_shader_parameter("strength")
	assert(start[0].w!=start[1].w)
	scene.frozen=true
	scene._process(.4)
	assert(scene.positions==start and scene.banks[0].drift==drift)
	scene.frozen=false
	scene._process(.4)
	assert(scene.positions!=start and scene.banks[0].drift!=drift)
	for j in scene.flames.size():
		var power=scene.positions[j].w
		assert(is_equal_approx(scene.flames[j].light_energy,2.14*power))
		assert(is_equal_approx(scene.shades[j].emission_energy_multiplier,1.06*power))
		assert(is_equal_approx(scene.halos[j].get_shader_parameter("power"),power))
	scene.animate_at(scene.REST_PHASE)
	assert(scene.positions==start and scene.banks[0].drift==drift)
	scene.lighting(false)
	assert(not scene.paint.slab.get_shader_parameter("night"))
	assert(scene.banks[0].surface.get_shader_parameter("strength")<strength)
	for shade in scene.shades: assert(not shade.emission_enabled)
	print("PASS four fog banks, elevation, lamp power, phase reset and daylight")
