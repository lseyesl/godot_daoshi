extends "res://scripts/assemble.gd"
## Build east-bank scenes using the original town kit and the new shared parts.

const PARTS := SCENES + "parts/"
const BUILDINGS := SCENES + "buildings/"

func save_scene(node: Node, path: String) -> void:
	if pack(node, path) != OK:
		push_error("Cannot save east-bank scene " + path)
		quit(1)
		assert(false)

func add_instance(owner_node: Node3D, path: String, entry: Dictionary) -> void:
	var resource := load(path) as PackedScene
	var part := resource.instantiate() as Node3D
	part.position = vector(entry.p)
	part.rotation.y = entry.yaw
	adopt(owner_node, part, owner_node)

func assemble() -> void:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var asset_path := ProjectSettings.globalize_path(ASSETS + "east-bank-kit.glb")
	if document.append_from_file(asset_path, state) != OK:
		push_error("Cannot read the east-bank GLB")
		quit(1)
		return
	var source := document.generate_scene(state)
	var meshes := {}
	for child: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		meshes[child.name] = child.mesh
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ASSETS + "east-bank-recipe.json"))
	for id: String in data.modules:
		if not meshes.has(id):
			push_error("Missing east-bank mesh " + id)
			source.free()
			quit(1)
			return
		var part := Node3D.new()
		part.name = id
		part.set_meta("module_id", id)
		var visual := MeshInstance3D.new()
		visual.name = "Visual"
		visual.mesh = meshes[id]
		adopt(part, visual, part)
		var definition: Dictionary = data.modules[id]
		if not definition.boxes.is_empty():
			var collision := StaticBody3D.new()
			collision.name = "WorldCollision"
			collision.collision_layer = 1
			collision.collision_mask = 0
			adopt(part, collision, part)
			for box: Dictionary in definition.boxes:
				box_shape(collision, part, box)
		save_scene(part, PARTS + id + ".tscn")
		part.free()
	source.free()

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BUILDINGS))
	for id: String in data.assemblies:
		var building := Node3D.new()
		building.name = id
		for entry: Dictionary in data.assemblies[id]:
			add_instance(building, PARTS + entry.part + ".tscn", entry)
		save_scene(building, BUILDINGS + id + ".tscn")
		building.free()

	var expansion := Node3D.new()
	expansion.name = "EastBank"
	for entry: Dictionary in data.buildings:
		add_instance(expansion, BUILDINGS + entry.assembly + ".tscn", entry)
	for entry: Dictionary in data.placements:
		add_instance(expansion, PARTS + entry.part + ".tscn", entry)
	save_scene(expansion, SCENES + "east_bank.tscn")
	expansion.free()
	print("East bank built with %d parts and %d buildings" % [data.modules.size(), data.assemblies.size()])
	quit()
