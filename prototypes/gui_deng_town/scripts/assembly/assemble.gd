extends SceneTree
## Rebuild editable PackedScenes from the Blender module library and recipe.

const ASSETS := "res://assets/"
const SCENES := "res://scenes/"
const Modules := preload("res://scenes/parts/modules.gd")

func _initialize() -> void:
	call_deferred("assemble")

func vector(parts: Array) -> Vector3:
	return Vector3(parts[0], parts[2], -parts[1])

func extent(parts: Array) -> Vector3:
	return Vector3(parts[0], parts[2], parts[1])

func adopt(parent: Node, child: Node, owner_node: Node) -> void:
	parent.add_child(child, true)
	child.owner = owner_node

func box_shape(parent: StaticBody3D, owner_node: Node, entry: Dictionary) -> void:
	var box := BoxShape3D.new()
	box.size = extent(entry.size)
	var collider := CollisionShape3D.new()
	collider.shape = box
	collider.position = vector(entry.center)
	collider.rotation.y = entry.get("yaw", 0.0)
	collider.rotation.z = entry.get("pitch", 0.0)
	adopt(parent, collider, owner_node)

func slope_shapes(parent: StaticBody3D, owner_node: Node, points: Array) -> void:
	for i in range(points.size()-1):
		var a: Array = points[i]
		var b: Array = points[i+1]
		var shape := ConvexPolygonShape3D.new()
		var vertices := PackedVector3Array()
		for z in [0.0, -2.5]:
			vertices.append(Vector3(a[0],a[1],z))
			vertices.append(Vector3(b[0],b[1],z))
			vertices.append(Vector3(a[0],a[1]-.22,z))
			vertices.append(Vector3(b[0],b[1]-.22,z))
		shape.points = vertices
		var collider := CollisionShape3D.new()
		collider.shape = shape
		adopt(parent,collider,owner_node)

func pack(node: Node, path: String) -> Error:
	var packed := PackedScene.new()
	var directory_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	if directory_error != OK:
		return directory_error
	var result := packed.pack(node)
	if result == OK:
		result = ResourceSaver.save(packed, path)
	return result

func assemble() -> void:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var status := document.append_from_file(ProjectSettings.globalize_path(ASSETS+"town-kit.glb"),state)
	if status != OK:
		push_error("Cannot read module GLB")
		quit(1)
		return
	var loaded := document.generate_scene(state)
	var mesh_lookup := {}
	for mesh_instance: MeshInstance3D in loaded.find_children("*","MeshInstance3D",true,false):
		mesh_lookup[mesh_instance.name] = mesh_instance.mesh
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ASSETS+"town-recipe.json"))
	var part_scenes := {}
	for key: String in data.modules:
		var definition: Dictionary = data.modules[key]
		if not mesh_lookup.has(key):
			push_error("Missing mesh: "+key+" in "+str(mesh_lookup.keys()))
			loaded.free()
			quit(2)
			return
		var part := Node3D.new()
		part.name = key
		part.set_meta("module_id",key)
		var model := MeshInstance3D.new()
		model.name = "Visual"
		model.mesh = mesh_lookup[key]
		adopt(part,model,part)
		if not definition.boxes.is_empty() or definition.slope != null or definition.has("rail"):
			var collider := StaticBody3D.new()
			collider.name = "WorldCollision"
			collider.collision_layer=1
			collider.collision_mask=0
			adopt(part,collider,part)
			for box: Dictionary in definition.boxes:
				box_shape(collider,part,box)
			if definition.slope != null:
				slope_shapes(collider,part,definition.slope)
			for rail: Dictionary in definition.get("rail",[]):
				box_shape(collider,part,rail)
		var path := Modules.path(key)
		if pack(part,path) != OK:
			push_error("Cannot pack module "+key)
			part.free()
			loaded.free()
			quit(3)
			return
		part_scenes[key] = load(path)
		part.free()
	loaded.free()

	var town := Node3D.new()
	town.name = "Town"
	var groups := {}
	for key in ["Architecture","GroundAndWater","Props","Vegetation","Markers"]:
		var node := Node3D.new()
		node.name = key
		adopt(town,node,town)
		groups[key]=node
	var architecture := ["foundation","header","floor","wall_","post","roof","ridge","eave","gable","awning","door","court_wall","court_gate","shed"]
	var ground := ["street","alley","paving","court_paving","earth","river","bank","bridge"]
	for entry: Dictionary in data.placements:
		var part: Node3D = part_scenes[entry.part].instantiate()
		part.position=vector(entry.p)
		part.rotation.y=entry.yaw
		var group_name := "Props"
		for prefix: String in architecture:
			if entry.part.begins_with(prefix):
				group_name="Architecture"
		for prefix: String in ground:
			if entry.part.begins_with(prefix):
				group_name="GroundAndWater"
		if entry.part in ["grass","tree"]:
			group_name="Vegetation"
		if entry.has("collect"):
			part.set_meta("collect",entry.collect)
			part.add_to_group("town_collectible",true)
		adopt(groups[group_name],part,town)
	for key: String in data.anchors:
		var marker := Marker3D.new()
		marker.name=key
		marker.position=vector(data.anchors[key])
		adopt(groups["Markers"],marker,town)
	if pack(town,SCENES+"world/town/town.tscn") != OK:
		push_error("Cannot save the town scene")
		town.free()
		quit(4)
		return
	print("Generated %d independent module scenes and %d town instances" % [data.modules.size(),data.placements.size()])
	town.free()
	quit()
