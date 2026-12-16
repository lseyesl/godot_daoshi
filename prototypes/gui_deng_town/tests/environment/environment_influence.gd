extends SceneTree

const SCENE = preload("res://examples/architecture/abandoned_inn.tscn")
var failed := false

func _initialize():
	call_deferred("run")

func check(result: bool, message: String):
	if not result:
		failed = true
		push_error(message)

func settle():
	for frame in 4:
		await physics_frame

func run():
	var scene = SCENE.instantiate()
	root.add_child(scene)
	await settle()
	var field = scene.get_node("Influence")
	var moss = scene.get_node("Moss")
	var ground = scene.get_node("Ground/Mesh").mesh.material
	var street = scene.get_node("Street")
	var wall = scene.get_node("Inn").plaster
	for mat in [ground,street.stone,wall,scene.get_node("Landing/Stone").mesh.material]:
		check(field.materials.has(mat) and mat.get_shader_parameter("zones") == field._zones,"Material binding")
	var bank = field.sample_world(Vector3(-6.55,0,8))
	var yard = field.sample_world(Vector3(10,0,6))
	check(bank.r>yard.r+0.3 and bank.g>yard.g+0.35,"River gradient")
	check(field.sample_world(Vector3.ZERO).a==0,"Interior rain leak")
	check(field.sample_world(Vector3(3,0,4.14)).b>0.6 and field.sample_world(Vector3(0,0,4)).b<0.1,"Wall / door")
	check(field.sample_world(Vector3(30,0,0))==Color.TRANSPARENT,"Map edge")
	var rut := Vector3(-0.51,0,6.6)
	check(field.puddle_world(rut)>0.7 and field.puddle_world(Vector3.ZERO)==0,"Puddle mask")
	var original = field.mask.get_data()
	var plants = moss.placements().values()[0]
	check(plants.size()>0,"No plants")
	for tr in plants:
		var p = moss.to_global(tr.origin)
		check(field.sample_world(p).g>=moss.minimum_growth,"Dry planting")
	print("Bank ",bank," yard ",yard," moss ",plants.size()," pool ",field.puddle_world(rut))
	var other = SCENE.instantiate()
	other.position = Vector3(64,1,-5)
	other.rotation.y = 0.6
	root.add_child(other)
	await settle()
	var other_field = other.get_node("Influence")
	check(other_field._zones!=field._zones and other_field.materials[0]!=ground,"Shared field")
	check(other_field.sample_world(other.to_global(Vector3(-6.55,0,8))).r>0.8,"World transform")
	field.view = 3
	check(ground.get_shader_parameter("mode")==3 and other_field.materials[0].get_shader_parameter("mode")==0,"Debug mode leak")
	other.free()
	field.rain = 0.
	await settle()
	check(field.puddle_world(rut)==0. and field.sample_world(Vector3(10,0,6)).r==0.,"Rain off")
	field.rain = 0.68
	await settle()
	check(field.mask.get_data()==original,"Repeat bake")
	var previous = moss._output.get_instance_id()
	scene.get_node("Canal").position.x -= 5.0
	await settle()
	check(field.sample_world(Vector3(-6.55,0,8)).g<bank.g-0.25,"Moved river")
	check(previous!=moss._output.get_instance_id(),"Moss stale")
	var patch = field.get_node("WheelRut")
	patch.position.x += 3.5
	await settle()
	check(field.puddle_world(rut)<0.01,"Moved depression")
	var packed := PackedScene.new()
	check(packed.pack(scene)==OK,"Pack")
	scene.free()
	var loaded = packed.instantiate()
	root.add_child(loaded)
	await settle()
	check(loaded.get_node("Influence").puddle_world(rut)<0.01,"Restored patch")
	loaded.free()
	if not failed:
		print("PASS field binding, profiles, shelter, rain, vegetation, isolation, layout updates and reload")
	quit(1 if failed else 0)
