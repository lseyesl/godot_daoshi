extends SceneTree
const Building = preload("res://addons/procedural_buildings/building.gd")
var house = Building.new()

func _initialize():
	run.call_deferred()

func signature():
	var result := []
	for piece in house._output.get_children():
		if piece is MultiMeshInstance3D:
			result.append(piece.multimesh.instance_count)
		elif piece is MeshInstance3D and piece.mesh:
			result.append([piece.name,piece.transform,piece.mesh.size])
	return hash(result)

func blocked(x:float) -> bool:
	var pos:=Vector3(x,1.55,house.depth*.5+1.)
	var ray:=PhysicsRayQueryParameters3D.create(pos,pos+Vector3.FORWARD*2.)
	return not house.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func run():
	root.add_child(house)
	var manual:=Node3D.new()
	house.add_child(manual)
	await process_frame
	var original=signature()
	house.crafted_facade=true
	await process_frame
	assert(original!=signature())
	house.crafted_facade=false
	await process_frame
	assert(original==signature())
	house.crafted_facade=true
	house.mid_poly=true
	for i in 5:
		house.style=i
		house.apply_preset()
		house.open_door=true
		await physics_frame
		await physics_frame
		assert(not blocked(0.) and blocked(house.bay_width))
		var old=signature()
		house.rebuild()
		assert(old==signature() and manual.get_parent()==house)
	house.style=0
	house.apply_preset()
	house.open_door=false
	house.batch_geometry=false
	await physics_frame
	await physics_frame
	assert(blocked(0.))
	for i in 4:
		house.lattice=i+1
		house.door_style=i%3+1
		house.decay=0.
		await process_frame
		var output=house._output
		assert(output.has_node(["Straight","Diamond","Return","Shutter"][i]))
		assert(output.has_node(["Plank","Glazing","Stud"][i%3]))
		assert(not output.has_node("Brick"))
		var intact=signature()
		house.decay=1.
		await process_frame
		assert(house._output.has_node("Brick") and intact!=signature())
		house.decay=0.
		await process_frame
		assert(signature()==intact)
	house.collision=false
	var packed:=PackedScene.new()
	var window:=Node3D.new()
	window.name="OwnWindow"
	assert(packed.pack(window)==OK)
	window.free()
	house.window_module=packed
	house.open_door=true
	await physics_frame
	await physics_frame
	assert(not blocked(house.bay_width) and house._output.has_node("OwnWindow"))
	assert(not house._output.has_node("RicePaper"))
	house.window_module=null
	house.household_details=true
	house.weathering=.8
	var raw:=StandardMaterial3D.new()
	house.timber=raw
	assert(house._aged(raw)!=raw and raw.albedo_color==Color.WHITE)
	var shader:=Shader.new()
	shader.code="shader_type spatial; uniform float wood_weathering = 0.;"
	var custom:=ShaderMaterial.new()
	custom.shader=shader
	var worn=house._aged(custom)
	assert(worn!=custom and is_equal_approx(worn.get_shader_parameter("wood_weathering"),.8))
	for i in 5:
		house.style=i
		house.apply_preset()
		await process_frame
		assert(house._output.has_node(["Rod","Lantern","Tray","Altar","Votive"][i]))
		var fixed=signature()
		house.rebuild()
		assert(fixed==signature())
	house.bays=1
	await process_frame
	assert(not house._output.has_node("Altar"))
	house.style=0
	house.apply_preset()
	house.batch_geometry=true
	house.bay_width=6.
	house.depth=2.
	await process_frame
	var scene:=PackedScene.new()
	assert(scene.pack(house)==OK)
	var path:="user://timber_facade_test.tscn"
	assert(ResourceSaver.save(scene,path)==OK)
	var copy=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.add_child(copy)
	await process_frame
	assert(copy.household_details and is_equal_approx(copy.weathering,.8))
	assert(copy.crafted_facade and copy.lattice==4 and copy.door_style==1 and copy._output)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PASS timber facade presets, doorway, windows, repeatability, legacy, save/reload")
	quit()
