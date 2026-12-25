extends SceneTree
## Compare the same west lane view with residents disabled/enabled, after streaming.
func _initialize():
	run.call_deferred()

func run():
	RenderingServer.render_loop_enabled=false
	var town=load("res://scenes/systems/campaign.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	for i in 8:await physics_frame
	town.set_physics_process(false)
	town.player.playback_enabled=false
	town.arrived=true
	town.clock.hour=.5
	town.refresh_clock(0.)
	var cast=town.residents
	town.player.reset_at(Vector3(-23,2,-3))
	town.player.model.hide()
	var camera=Camera3D.new()
	town.add_child(camera)
	camera.global_position=town.player.global_position+Vector3.UP*1.6
	camera.look_at(Vector3(-22.,3.,-9.))
	camera.current=true
	# Worst case for this lane: all six traces have been discovered.
	town.state.run.houses={}
	for job in cast.JOBS.values():town.state.run.houses[job.lot]={"seen":1}
	cast.set_physics_process(false)
	for i in 900:
		await physics_frame
		cast._physics_process(.08)
		if i>500 and cast.pending.is_empty(): break
	for s in cast.spots.values():assert(s.node==s.haunt and s.path.is_empty())
	cast.set_physics_process(true)
	assert(cast.actors.size()>=4)
	town.clock.hour=3.7
	town.set_apparitions_night(true)
	town.update_hillside_lighting()
	assert(town.clock.is_night() and town.clock.daylight()<.2)
	town.refresh_clock(0.)
	var frames=[[],[]]
	var draws=[[],[]]
	var primitives=[[],[]]
	for mode in [0,1,1,0]:
		cast.process_mode=Node.PROCESS_MODE_INHERIT if mode else Node.PROCESS_MODE_DISABLED
		cast.visible=bool(mode)
		for i in 9:
			var start=Time.get_ticks_usec()
			await process_frame
			RenderingServer.force_draw()
			if i<3:continue
			frames[mode].append((Time.get_ticks_usec()-start)*.001)
			draws[mode].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			primitives[mode].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	for mode in 2:
		for data in [frames,draws,primitives]:data[mode].sort()
		print("street ",mode," ms ",frames[mode][6]," p90 ",frames[mode][10],
			" draws ",draws[mode][6]," primitives ",primitives[mode][6])
	quit()
