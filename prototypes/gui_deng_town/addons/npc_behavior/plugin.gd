@tool
extends EditorPlugin

func _enter_tree():
	var icon = EditorInterface.get_base_control().get_theme_icon("Timer","EditorIcons")
	add_custom_type("NPCSchedule","Resource",preload("schedule.gd"),icon)

func _exit_tree():
	remove_custom_type("NPCSchedule")
