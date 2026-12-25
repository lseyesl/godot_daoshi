extends Node3D

@onready var player = $Player

func _ready() -> void:
	player.reset_at($RuinedTemple/Markers/GateApproach.global_position)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart"):
		player.reset_at($RuinedTemple/Markers/GateApproach.global_position)
		player.orbit_yaw = 0.0
		player.orbit_pitch = -.16
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
