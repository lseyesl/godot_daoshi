extends "res://addons/director_system/studio.gd"

func prepare_stage():
	stage.capture_mouse=false

func stage_ready():
	super.stage_ready()
	subject=stage.player
	view=stage.player.camera
	figure=stage.player.model
	eye_height=stage.player.model.settings.interaction_height+.12
	camera_mode(2)
