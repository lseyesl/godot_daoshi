extends SceneTree
func _initialize():call_deferred("run")
func run():
	var stage = preload("res://examples/characters/character_swap.tscn").instantiate()
	root.add_child(stage)
	var folder = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	for i in 4:
		stage.motion_index = i/2
		stage.select([0,3][i%2])
		for m in [1,2,3,4]:
			stage.mode = m
			stage.update_mode()
			if m!=4:
				stage.actor.animation.seek(stage.actor.animation.current_animation_length*(.46 if m==3 else .32),true)
				stage.actor.animation.pause()
			for f in 2:await RenderingServer.frame_post_draw
			var name := "%s-%s.png"%[["AA","BA","AB","BB"][i],stage.MODES[m]]
			if root.get_texture().get_image().save_png(folder.path_join(name))!=OK:
				quit(1)
				return
	stage.free()
	quit()
