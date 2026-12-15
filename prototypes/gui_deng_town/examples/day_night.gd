extends Node3D
const ROCK := preload("res://addons/procedural_rocks/rock.gd")

func _ready() -> void:
	$River.curve = Curve3D.new()
	$River.curve.add_point(Vector3(0,0,110))
	$River.curve.add_point(Vector3(0,0,-6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	for i in 66:
		var rock := ROCK.new()
		rock.rock_seed = rng.randi()
		var side := -1 if i%2 else 1
		var z := 3.+i*.93
		rock.form = 3 if i>=10 else 1
		var height := rng.randf_range(3.,15.) if i>=10 else rng.randf_range(.45,1.8)
		rock.dimensions = Vector3(12.,height,10.)
		rock.position = Vector3(side*(minf(z*.86,18.)+rng.randf_range(1.,5.)),0.,z)
		add_child(rock)

func _process(_delta: float) -> void:
	$River.daylight = $Sky.daylight($Sky.hour)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var keys := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_R,KEY_SPACE]
	var pads := [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_Y,JOY_BUTTON_A]
	var index := -1
	if event is InputEventKey:
		index = keys.find(event.keycode)
	elif event is InputEventJoypadButton:
		index = pads.find(event.button_index)
	if index == 5:
		$Sky.cycle_seconds = 120. if $Sky.cycle_seconds<60. else 24.
	elif index == 4:
		$Weather.target_rain = 1.-$Weather.target_rain
	elif index >= 0:
		$Sky.hour = [6.55,12.,17.48,0.][index]
