extends Node3D
var rig=preload("../rig.gd").new()
func _ready():
	add_child(rig)
	if not rig.start(not "--pcvr" in OS.get_cmdline_user_args()):rig.start(true)
	var plugin=ConfigFile.new()
	if plugin.load("res://addons/godot-xr-tools/plugin.cfg")!=OK or plugin.get_value("plugin","version")!="4.5.2":
		push_error("XR Tools version mismatch")
		return
	print("XR lab 4.5.2 ",rig.simulated)
