extends SceneTree
const RIVER = preload("res://addons/river_water/river.gd")

func _initialize() -> void:
	call_deferred("test")

func test() -> void:
	var a := RIVER.new()
	var b := RIVER.new()
	root.add_child(a)
	root.add_child(b)
	a.set_process(false)
	b.set_process(false)
	assert(a._mesh.mesh != null)
	assert(a._material != b._material)
	a.lantern = Vector4(4,2,3,.8)
	assert(a._material.get_shader_parameter("lantern")==a.lantern)
	assert(b.lantern==Vector4.ZERO)
	a.lantern = Vector4.ZERO
	a.curve.set_point_position(1,Vector3(4,0,7))
	a.width = 8
	a.width_profile = Curve.new()
	a.width_profile.add_point(Vector2.ZERO)
	a.width_profile.add_point(Vector2.ONE)
	await process_frame
	var verts: PackedVector3Array = a._mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(is_equal_approx(verts[-1].distance_to(verts[-1-a.strips]),8.0))
	assert(verts[0].distance_to(verts[a.strips]) < .1)
	a.width_profile.set_point_value(0,.5)
	await process_frame
	verts = a._mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(is_equal_approx(verts[0].distance_to(verts[a.strips]),4.0))
	a.bake_obstacles(Rect2(-4,-4,8,8),[Vector3(0,0,.8)],Vector2.DOWN)
	var flow=a._material.get_shader_parameter("flow_map").get_image()
	assert(flow.get_pixel(102,128).r<.4 and flow.get_pixel(153,128).r>.6)
	assert(flow.get_pixel(128,180).a>.6 and flow.get_pixel(128,76).a<.1)
	assert(flow.get_pixel(128,102).b>.6 and b._material.get_shader_parameter("flow_map")==null)
	a.speed = 1.25
	a._process(1.)
	assert(is_equal_approx(a._offset,1.25))
	a.state = 1
	a._process(1.)
	assert(is_equal_approx(a._offset,1.25))
	a.state = 2
	a._process(1.)
	assert(is_zero_approx(a._offset))
	a.ripple(Vector3(2,0,3))
	assert(a._material.get_shader_parameter("impact") == Vector2(2,3))
	a._process(4.)
	assert(a._age >= 3 and b._age == 10)
	a.curve.clear_points()
	await process_frame
	assert(a._mesh.mesh == null)
	a.queue_free()
	b.queue_free()
	print("PASS channel, width profile, material isolation, pause, reverse and ripple")
	quit()
