extends "res://scripts/assemble.gd"
## Rebuild the ruined temple and its reusable modules from Blender's export.

const PARTS := SCENES + "temple_parts/"

func add_ramp(parent: StaticBody3D, owner_node: Node3D, entry: Dictionary) -> void:
	var points := PackedVector3Array()
	for x: float in [-entry.width / 2.0, entry.width / 2.0]:
		for pair: Vector2 in [Vector2(entry.y0, entry.z0), Vector2(entry.y1, entry.z1)]:
			points.append(Vector3(x, pair.y, -pair.x))
			points.append(Vector3(x, -.10, -pair.x))
	var ramp := ConvexPolygonShape3D.new()
	ramp.points = points
	var collider := CollisionShape3D.new()
	collider.shape = ramp
	adopt(parent, collider, owner_node)

func assemble() -> void:
	var recipe_file := ASSETS + "ruined-temple-recipe.json"
	var recipe: Variant = JSON.parse_string(FileAccess.get_file_as_string(recipe_file))
	if not recipe is Dictionary:
		push_error("Cannot load ruined temple recipe: " + recipe_file)
		quit(1)
		return
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(ProjectSettings.globalize_path(ASSETS + "ruined-temple-kit.glb"), state) != OK:
		push_error("Cannot load ruined temple kit")
		quit(1)
		return
	var imported := document.generate_scene(state)
	var meshes := {}
	for visual: MeshInstance3D in imported.find_children("*", "MeshInstance3D", true, false):
		meshes[visual.name] = visual.mesh
	imported.free()
	for id: String in recipe.modules:
		if not meshes.has(id):
			push_error("Missing ruined temple module: " + id)
			quit(1)
			return

	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PARTS))
	var parts := {}
	for id: String in recipe.modules:
		var definition: Dictionary = recipe.modules[id]
		var part := Node3D.new()
		part.name = id
		part.set_meta("module_id", id)
		var visual := MeshInstance3D.new()
		visual.name = "Visual"
		visual.mesh = meshes[id]
		adopt(part, visual, part)
		if not definition.boxes.is_empty() or not definition.ramps.is_empty():
			var body := StaticBody3D.new()
			body.name = "WorldCollision"
			body.collision_mask = 0
			adopt(part, body, part)
			for box: Dictionary in definition.boxes:
				box_shape(body, part, box)
			for ramp: Dictionary in definition.ramps:
				add_ramp(body, part, ramp)
		var path := PARTS + id + ".tscn"
		var status := pack(part, path)
		part.free()
		if status != OK:
			push_error("Cannot save ruined temple module: " + path)
			quit(1)
			return
		parts[id] = load(path)

	var courtyard := Node3D.new()
	courtyard.name = "RuinedTemple"
	for entry: Dictionary in recipe.placements:
		var part_scene: PackedScene = parts[entry.part]
		var part := part_scene.instantiate() as Node3D
		part.position = vector(entry.p)
		part.rotation.y = entry.yaw
		adopt(courtyard, part, courtyard)
	var markers := Node3D.new()
	markers.name = "Markers"
	adopt(courtyard, markers, courtyard)
	for id: String in recipe.anchors:
		var marker := Marker3D.new()
		marker.name = id
		marker.position = vector(recipe.anchors[id])
		adopt(markers, marker, courtyard)
	var status := pack(courtyard, SCENES + "world/temple/ruined_temple.tscn")
	courtyard.free()
	if status != OK:
		push_error("Cannot save ruined temple assembly")
		quit(1)
		return
	print("Ruined temple assembled from %d modules and %d placements" % [parts.size(), recipe.placements.size()])
	quit()
