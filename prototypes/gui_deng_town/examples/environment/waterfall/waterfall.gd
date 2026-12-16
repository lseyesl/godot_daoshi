extends Node3D

const ROCK := preload("res://addons/procedural_rocks/rock.gd")
var close_view := false

func _ready() -> void:
	$Pool.curve = Curve3D.new()
	$Pool.curve.add_point(Vector3.ZERO)
	$Pool.curve.add_point(Vector3(0,0,22))
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	for side in [-1,1]:
		for i in 16:
			var rock := ROCK.new()
			rock.form = 3 if i<7 else 1
			rock.rock_seed = rng.randi()
			rock.dimensions = Vector3(4,rng.randf_range(12.,22.) if i<7 else rng.randf_range(1.,6.),4.)
			rock.position = Vector3(side*rng.randf_range(4.1,5.7),0,i-5)
			add_child(rock)
	for i in 7:
		var wall := ROCK.new()
		wall.rock_seed = rng.randi()
		wall.dimensions = Vector3(4.,rng.randf_range(7.35,8.1),3.)
		wall.position = Vector3(i-3,0,-1.28)
		add_child(wall)
	_view()

func _view() -> void:
	$Camera.position = Vector3(1.,3.1,8.) if close_view else Vector3(2.5,3.,13.)
	$Camera.look_at(Vector3(-1.,2.1,2.6) if close_view else Vector3(0,3.8,1.6))

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var keys := [KEY_1,KEY_2,KEY_3,KEY_SPACE]
	var pads := [JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_B,JOY_BUTTON_A]
	var index := -1
	if event is InputEventKey:
		index = keys.find(event.keycode)
	elif event is InputEventJoypadButton:
		index = pads.find(event.button_index)
	if index == 3:
		close_view = not close_view
		_view()
	elif index >= 0:
		$Weather.target_rain = [0.,.35,1.][index]
