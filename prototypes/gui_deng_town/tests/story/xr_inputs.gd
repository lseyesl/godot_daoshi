extends SceneTree
## Exercise the adapter with actual OpenXR action names, without a headset.
class Controller extends Node3D:
	var active:=true
	var values:Dictionary={}
	func get_is_active():return active
	func get_has_tracking_data():return active
	func is_button_pressed(key):return values.get(key,false)
	func get_vector2(key):return values.get(key,Vector2.ZERO)
	func get_float(key):return values.get(key,0.)

func _initialize():
	var rig=preload("res://scripts/runtime/pcvr.gd").new()
	var left=Controller.new()
	var right=Controller.new()
	rig.hands.assign([left,right])
	left.values={"trigger":.9}
	assert(rig.read_buttons().is_empty())
	left.values.clear()
	assert(rig.read_buttons().is_empty())
	left.values={"trigger":.9,"grip_click":true,"ax_button":true,"by_button":true}
	right.values={"trigger_click":true,"grip":.8,"ax_button":true,"by_button":true}
	var buttons=rig.read_buttons()
	for key in ["answer_echo","burn_ward","recall_fire","guide","use","grab","hill","bridge"]:
		assert(buttons.has(key))
	left.active=false
	assert(not rig.read_buttons().has("answer_echo"))
	left.active=true
	left.values={"primary":Vector2.UP}
	rig.read_buttons()
	assert(rig.stick(left)==Vector2.ZERO)
	left.values.clear()
	rig.read_buttons()
	left.values={"primary":Vector2.UP}
	assert(rig.stick(left).is_equal_approx(Vector2.UP))
	left.free()
	right.free()
	rig.free()
	print("PASS trigger, grip, face buttons, reconnect neutral, locomotion")
	quit()
