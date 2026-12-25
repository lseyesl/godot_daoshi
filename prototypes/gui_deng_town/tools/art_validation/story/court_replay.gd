extends SceneTree
## godot --resolution 800x500 --fixed-fps 12 --write-movie "${TMPDIR:-$PWD}"/court.avi --script tools/art_validation/court_replay.gd

func _initialize():
	call_deferred("run")

func run():
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	var p=town.player
	p.playback_enabled=false
	p.position=Vector3(122.35,32.08,-26.84)
	p.model.rotation.y=PI*.5
	town.clock.hour=0.
	town.set_apparitions_night(true)
	for label in [town.journal,town.controls,town.prompt,town.clock_label]:label.hide()
	town.echo_caption.offset_top=-60
	town.echo_caption.offset_bottom=-15
	town.echo_caption.add_theme_font_size_override("font_size",18)
	p.orbit_yaw=-PI*.5
	p.orbit_pitch=-.18
	for j in 110:p.update_camera()
	# Keep gameplay physics and spatial sound running. Only replay the camera turn.
	var time=0.
	while time<8.:
		var turn=smoothstep(1.42,3.09,time)
		p.orbit_yaw=lerpf(-PI*.5,.36,turn)
		p.orbit_pitch=lerpf(-.18,-.34,turn)
		p.update_camera()
		await process_frame
		time+=root.get_process_delta_time()
	town.queue_free()
	await process_frame
	quit()
