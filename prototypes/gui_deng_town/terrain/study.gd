extends Node3D
const RIVER = preload("res://addons/river_water/river.gd")
const FIELD = preload("landform.gd")

func _ready() -> void:
	var terrain := $Foothills
	terrain.clipmap_target = $Camera3D
	$Dressing.populate(terrain,93712,1.)
	var stream := RIVER.new()
	stream.curve = Curve3D.new()
	for z in range(-145,180):
		stream.curve.add_point(Vector3(FIELD.river(z),-.89,z))
	stream.width = 11.5
	stream.cross_section = 1
	add_child(stream)

# Standalone survey camera. The main game keeps its shoulder camera.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		$Camera3D.rotation.y -= event.relative.x*.003
		$Camera3D.rotation.x = clampf($Camera3D.rotation.x-event.relative.y*.003,-1.52,1.52)

func _process(delta: float) -> void:
	var axes := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q)),
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	var speed := 36. if Input.is_key_pressed(KEY_SHIFT) else 9.
	$Camera3D.position += $Camera3D.basis*axes.normalized()*speed*delta
