extends Node3D
## Standalone inspection scene. Keep input handling out of the generator.
var capture_mouse := true

var _closing := false
var _handles_close := false

func _ready() -> void:
	if get_parent() == get_tree().root and capture_mouse and get_tree().auto_accept_quit:
		_handles_close = true
		get_tree().auto_accept_quit = false
		get_window().close_requested.connect(_close_sample)
	if capture_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	$Player.reset_at(Vector3(0,0.002,10))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("restart"):
		$Player.reset_at(Vector3(0,0.002,10))
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: $Weather.target_rain = 0.
			KEY_2: $Weather.target_rain = 0.35
			KEY_3: $Weather.target_rain = 1.
	if event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT: $Weather.target_rain = 0.
			JOY_BUTTON_DPAD_DOWN: $Weather.target_rain = 0.35
			JOY_BUTTON_DPAD_RIGHT: $Weather.target_rain = 1.

func _close_sample() -> void:
	if _closing:
		return
	_closing = true
	$Weather.sound_enabled = false
	$Weather.advance(0.)
	$Player.playback_enabled = false
	$Player.foot_sound.stop()
	$Player.gear_sound.stop()
	# Give the audio server time to drain the looping streams before engine shutdown.
	await get_tree().create_timer(0.18,true,false,true).timeout
	if is_inside_tree():
		get_tree().quit()

func _exit_tree() -> void:
	if _handles_close:
		get_tree().auto_accept_quit = true
		get_window().close_requested.disconnect(_close_sample)
