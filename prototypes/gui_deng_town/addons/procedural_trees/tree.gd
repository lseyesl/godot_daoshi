@tool
extends MeshInstance3D
## Editable single tree. Rebuild from parameters when opened or instantiated.
const TREE = preload("res://addons/procedural_trees/tree_generator.gd")

@export_enum("山松", "枯槐", "垂柳", "银杏") var species := 0:
	set(value):
		species = value
		refresh()
@export var tree_seed := 460:
	set(value):
		tree_seed = value
		refresh()
@export var colour_seed := 212:
	set(value):
		colour_seed = value
		refresh()
@export var distant := false:
	set(value):
		distant = value
		refresh()

func _ready() -> void:
	refresh()

func refresh() -> void:
	if is_inside_tree():
		mesh = TREE.new().build(species,tree_seed,colour_seed,distant)
