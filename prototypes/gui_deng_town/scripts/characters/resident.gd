extends Node3D
## Shared presentation for a civilian. The story never reads animation state.
const Driver = preload("res://scripts/characters/innkeeper_expressions.gd")
const IDS := ["scholar","physician","butcher","elder","trader","embroiderer"]
const Template = preload("res://characters/townsfolk.tres")
static var CLIPS = Array(Template.required_actions).map(func(key): return Template.motion.clips[key])
var visual := preload("res://addons/character_system/visual.gd").new()
var player: AnimationPlayer:
	get: return visual.animation
var driver := Driver.new()
# Keep overrides alive until the visual subtree has been freed.
var materials: Array[Material] = []
var model: Node3D:
	get: return visual.skin

static func model_path(id: String) -> String:
	if id in IDS: return "res://assets/actors_runtime/"+id+".scn"
	return "res://assets/townsfolk/"+id+".glb"

func setup(id: String, scene: PackedScene = null, in_world := false) -> bool:
	name = id
	var profile = Template.duplicate()
	profile.model_scene = scene if scene else load(model_path(id))
	# Keep the gallery's centred framing. Runtime models use metres from the soles.
	if not in_world:
		profile.model_scale = 1. / 1.7
		profile.offset = Vector3.DOWN * .5
		profile.plant_feet = false
	add_child(visual)
	if not visual.switch_profile(profile):
		push_error("%s: %s" % [id,visual.report.errors])
		return false
	add_child(driver)
	if not driver.bind(model.find_child("SpiritFace",true,false)) or driver.channels.size()!=24:
		push_error("Missing facial rig on "+id)
		return false
	var variants := {}
	for part in model.find_children("*","MeshInstance3D",true,false):
		for j in part.mesh.get_surface_count():
			var source := part.get_active_material(j) as StandardMaterial3D
			var painted := bool(part.mesh.surface_get_format(j) & Mesh.ARRAY_FORMAT_COLOR)
			var key := [source, painted]
			if not variants.has(key):
				var mat := source.duplicate() as StandardMaterial3D
				mat.metallic = 0.0
				mat.roughness = 1.0
				mat.vertex_color_use_as_albedo = painted
				materials.append(mat)
				variants[key] = mat
			part.set_surface_override_material(j,variants[key])
	return true

func perform(clip: String, blend := .22, speed := 1.):
	var action = visual.motion.clips.find_key(clip)
	if action == null or not visual.play_action(action,blend,speed):
		push_error("Unknown resident animation "+clip)
