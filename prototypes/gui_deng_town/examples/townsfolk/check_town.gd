extends SceneTree
## Headless campaign regression, or pass an output directory with a rendering device.
func _initialize():
	run.call_deferred()

func run():
	var args=OS.get_cmdline_user_args()
	var out=args[0] if args else ""
	if out:
		DirAccess.make_dir_recursive_absolute(out)
		RenderingServer.render_loop_enabled=false
	var town=load("res://scenes/systems/campaign.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	for i in 8: await physics_frame
	var cast=town.residents
	assert(cast and not cast.visible and cast.actors.is_empty())
	town.set_physics_process(false)
	town.player.playback_enabled=false
	town.arrived=true
	town.clock.hour=17.99
	town.refresh_journal()
	town.phase_notice=0.
	town.refresh_clock(0.)
	var camera=Camera3D.new()
	town.add_child(camera)
	camera.current=true
	await physics_frame
	await physics_frame
	assert(not cast.visible and cast.actors.is_empty() and cast.pending.is_empty())
	town.player.reset_at(Vector3(0,0,20))
	town.clock.advance(.3)
	for i in 2:await physics_frame
	assert(town.clock.is_night() and cast.actors.is_empty())
	town.clock.hour=21.
	for i in 2:await physics_frame
	for spot in cast.spots.values():assert(spot.node==-1)
	town.state.memory.previous={"seen":{14:1}}
	assert(cast.unlocked("elder") and not cast.unlocked("physician"))
	town.state.memory.erase("previous")
	town.ritual_done=true
	assert(cast.unlocked("butcher") and not cast.unlocked("trader"))
	town.ritual_done=false
	town.state.run.houses={9:{"seen":1}}
	assert(cast.unlocked("physician") and cast.unlocked("embroiderer") and not cast.unlocked("elder"))
	town.found.old_lantern=true
	assert(cast.unlocked("scholar"))
	town.found.erase("old_lantern")
	for job in cast.JOBS.values():town.state.run.houses[job.lot]={"seen":1}
	town.clock.hour=18.5
	for i in 2:await physics_frame
	assert(cast.spots.scholar.node==cast.spots.scholar.work)
	assert(cast.spots.physician.node==-1)
	cast.set_physics_process(false)
	for stage in ["rounds","haunt"]:
		town.clock.hour=21. if stage=="rounds" else 23.99
		for i in 700:
			await physics_frame
			cast._physics_process(.08)
			if i==60 and stage=="haunt":
				var prev=cast.spots.scholar.pos
				town.clock.advance(.3)
				cast._physics_process(1./60.)
				assert(town.clock.hour<1. and cast.spots.scholar.pos.distance_to(prev)<.025)
			if settled(cast,stage):break
		assert(settled(cast,stage),stage)
		print("Reached ",stage)
	check_paths(cast)
	cast.set_physics_process(true)
	town.clock.hour=.5
	town.phase_notice=0.
	town.refresh_clock(0.)
	for i in 2:await physics_frame
	var before=town.facts()
	for id in cast.JOBS:
		var spot=cast.spots[id]
		# Keep comparison cameras independent of the last path turn.
		var front=Vector3.BACK.rotated(Vector3.UP,cast.JOBS[id].yaw if out else spot.yaw)
		var at=spot.pos+front*1.4
		town.player.reset_at(at)
		for i in 900:
			# Fixed-step headless ticks can outrun the threaded model loader.
			if DisplayServer.get_name()=="headless" and not cast.actors.has(id) and not cast.pending.is_empty():
				OS.delay_msec(8)
			await physics_frame
			if cast.actors.has(id) and cast.actors[id].visible:break
		assert(cast.actors.has(id),id)
		var actor=cast.actors[id]
		assert(actor.driver.channels.size()==24 and actor.player.is_playing())
		assert(actor.visual.active.plant_feet and actor.visual._feet.active)
		assert(actor.visual.actions.size()==7 and actor.visual.report.errors.is_empty())
		var key="street/"+id
		var choice=town.candidate()
		print(id, " ",actor.global_position," ",choice.selected, " ",choice.hint)
		assert(choice.selected==key,id)
		assert(town.request_interaction(key))
		assert(town.echo_caption.text.begins_with("沈照"))
		assert(town.request_interaction(key))
		var jaw_peak:=0.
		for i in 60:
			await physics_frame
			jaw_peak=maxf(jaw_peak,actor.driver.face.get_blend_shape_value(actor.driver.channels.jaw_drop))
		assert(jaw_peak>.1)
		assert(cast.answering and actor.driver.active==cast.JOBS[id].moods[1])
		assert(town.echo_caption.text.contains(town.cues.line(key,"midnight")))
		print(town.echo_caption.text)
		if out:
			town.target=key
			town.prompt.text=town.candidate().hint
			camera.global_position=actor.global_position+front*1.88+Vector3.UP*1.42
			camera.look_at(actor.global_position+Vector3.UP*1.24)
			town.player.model.hide()
			var detail=actor.model.get_node_or_null("Detail")
			if detail and detail.has_method("prefetch"):
				detail.prefetch(2.)
				while not detail.pending.is_empty():await process_frame
				for frame in 2:await process_frame
				assert(detail.level==0)
			print("Dialogue camera ",id," ",camera.global_position)
			await shot(town,out,id)
			town.prompt.text=""
		town.player.reset_at(at+front*5.)
		assert(not town.request_interaction(key))
		for i in 2:await physics_frame
		assert(cast.speaker=="" and actor.driver.speech==0.)
		spot.beat=0
		spot.wait=0.
		await physics_frame
		await physics_frame
		for clip in cast.JOBS[id].ritual:
			assert(actor.player.current_animation==clip)
			assert(actor.driver.active==cast.JOBS[id].moods[1])
			spot.wait=0.
			await physics_frame
			await physics_frame
	assert(town.facts()==before)
	var last=cast.actors.embroiderer
	var key="street/embroiderer"
	town.player.reset_at(cast.spots.embroiderer.pos+Vector3.BACK*1.25)
	town.using_gamepad=true
	assert(town.candidate().hint.begins_with("X"))
	assert(town.request_interaction(key))
	for i in 138:await physics_frame
	assert(cast.answering and last.driver.active=="fear")
	town.captions.show("test_story","test",20)
	for i in 2:await physics_frame
	assert(cast.speaker=="" and town.echo_caption.text=="test")
	town.captions.clear("test_story")
	town.clock.hour=3.01
	assert(town.request_interaction(key))
	assert(town.request_interaction(key))
	assert(last.driver.active=="grief")
	var s=cast.spots.scholar
	var h=s.home
	var porch=h.to_global(Vector3(h.entry+1.55,.18,-2.6))
	town.player.reset_at(h.to_global(Vector3(h.entry,.18,0)))
	town.dwellings.advance(town)
	cast.spots.elder.home.set_open(true)
	town.clock.hour=3.7
	town.phase_notice=0.
	town.refresh_clock(0.)
	for i in 90:await physics_frame
	assert(cast.speaker=="" and s.clip=="Stride")
	if out:
		camera.global_position=s.pos+Vector3(2.,1.6,-2.5)
		camera.look_at(s.pos+Vector3.UP)
		await shot(town,out,"returning")
	town.clock.hour=4.
	town.phase_notice=0.
	town.refresh_clock(0.)
	var crossed={}
	var blocked=0
	var samples=[]
	cast.set_physics_process(false)
	for i in 2600:
		if i%4==0:await physics_frame
		var prev=s.pos
		var start=Time.get_ticks_usec()
		cast._physics_process(1./60.)
		samples.append(Time.get_ticks_usec()-start)
		assert(s.pos.distance_to(prev)<.025 and cast.actors.scholar.is_visible_in_tree())
		if s.node==s.outside and blocked<45:
			assert(not h.opened)
			blocked+=1
			if blocked==45:town.player.reset_at(porch)
		for id in cast.spots:
			var spot=cast.spots[id]
			if spot.node==spot.sill and not crossed.has(id):
				assert(spot.home.fraction==1. and cast.door_busy(spot.home.lot))
				assert(cast.saved_open(spot.home)==(id=="elder"))
				crossed[id]=true
				if id=="scholar" and out:
					camera.global_position=h.to_global(Vector3(h.entry+.85,1.65,-3.75))
					camera.look_at(s.pos+Vector3.UP)
					await shot(town,out,"threshold")
		if crossed.size()==6 and settled(cast,"work"):break
	samples.sort()
	print("Return ticks ",samples.size()," six NPC physics us median ",samples[samples.size()/2]," p90 ",samples[int(samples.size()*.9)])
	assert(blocked==45 and crossed.size()==6 and settled(cast,"work"))
	cast.set_physics_process(true)
	for i in 50:await physics_frame
	assert(cast.passages.is_empty())
	for id in cast.spots:assert(cast.spots[id].home.opened==(id=="elder"))
	town.player.reset_at(h.to_global(Vector3(h.entry+1.,.18,1.2)))
	town.dwellings.advance(town)
	assert(town.dwellings.inside==h.lot)
	assert(h.content and h.has_node("ResidentSeat"))
	if out:
		camera.global_position=h.to_global(Vector3(h.entry-1.9,1.5,2.95))
		camera.look_at(s.pos+Vector3.UP)
		await shot(town,out,"indoor")
	town.clock.hour=5.6
	town.phase_notice=0.
	town.refresh_clock(0.)
	for i in 250:await physics_frame
	assert(settled(cast,"seat"))
	for spot in cast.spots.values():assert(spot.sitting==1.)
	assert(cast.actors.scholar.visible and not cast.actors.scholar.player.is_playing())
	if out:
		camera.global_position=h.to_global(Vector3(h.entry+.5,1.36,.57))
		camera.look_at(s.pos+Vector3.UP*.84)
		await shot(town,out,"rest")
	town.clock.hour=5.99
	town.clock.advance(.3)
	town.phase_notice=0.
	town.refresh_clock(0.)
	for i in 3:await physics_frame
	assert(not cast.visible and cast.speaker=="" and cast.passages.is_empty())
	assert(not town.request_interaction("street/scholar"))
	for actor in cast.actors.values():assert(not actor.visible and actor.process_mode==Node.PROCESS_MODE_DISABLED)
	if out:await shot(town,out,"dawn")
	town.clock.hour=12.
	town.phase_notice=0.
	town.refresh_clock(0.)
	town.player.reset_at(h.to_global(h.content.trace))
	town.dwellings.advance(town)
	assert(town.request_interaction("home/17/trace"))
	assert(town.state.run.houses[17].seen==1 and not cast.visible)
	assert(town.echo_caption.text.contains("票根"))
	if out:await shot(town,out,"trace")
	town.captions.clear("resident")
	town.clock.hour=18.5
	town.player.reset_at(h.to_global(Vector3(h.entry-.9,.18,2.28)))
	town.dwellings.advance(town)
	for i in 3:await physics_frame
	print("Indoor ",town.candidate().selected," sight ",town.visible_from_player(cast.actors.scholar.global_position+Vector3.UP*1.25)," captions ",town.captions.entries.keys()," active ",s.node," position ",h.to_local(s.pos))
	assert(town.request_interaction("street/scholar"))
	assert(cast.reply==town.cues.line("street/scholar","dusk"))
	town.clock.hour=6.
	for i in 2:await physics_frame
	assert(cast.speaker=="" and not town.captions.entries.has(cast.OWNER))
	# Reawaken on the next night, and jump to dawn in a borrowed doorway.
	town.player.reset_at(porch)
	town.clock.hour=19.
	for i in 500:
		await physics_frame
		if s.crossing and h.fraction==1.:break
	assert(cast.door_busy(h.lot))
	town.player.reset_at(h.to_global(Vector3(h.entry,.18,0)))
	town.clock.hour=6.
	for i in 2:await physics_frame
	assert(h.opened and not cast.visible)
	town.player.reset_at(porch)
	for i in 30:await physics_frame
	assert(not h.opened and not cast.door_busy(h.lot))
	# Follow the unmodified six-minute clock through a full night without
	# jumping between destinations. Advance each door on real physics frames.
	town.player.reset_at(Vector3(0,0,20))
	town.dwellings.advance(town)
	town.clock.hour=17.99
	var crossings={}
	var appearances=[]
	cast.set_physics_process(false)
	for i in 10850:
		if i%6==0:await physics_frame
		town.clock.advance(1./60.)
		cast._physics_process(1./60.)
		for id in cast.spots:
			var spot=cast.spots[id]
			if spot.node<0:continue
			if id not in appearances:appearances.append(id)
			if spot.node==spot.sill and spot.goal==spot.work:crossings[id]=true
		if i==10300:
			assert(settled(cast,"work") and crossings.size()==6)
	assert(appearances==cast.JOBS.keys() and not cast.visible and cast.passages.is_empty())
	print("Natural clock appearances ",appearances," returns ",crossings.size())
	print("PASS dusk, evidence, six night dialogues and rituals, midnight, return, rest, dawn and blocked doorway")
	quit()

func settled(cast,stage):
	for s in cast.spots.values():
		if s.node!=s[stage] or not s.path.is_empty():return false
	return true

func shot(town,out,label):
	town.update_hillside_lighting()
	for i in 3:await process_frame
	RenderingServer.force_draw()
	RenderingServer.force_draw()
	assert(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK)

# Probe the actual street geometry, including the two tight corners. The closed
# door itself is checked during live movement above, after its leaves have swung.
func check_paths(cast):
	var capsule=CapsuleShape3D.new()
	capsule.height=1.49
	capsule.radius=.235
	var q=PhysicsShapeQueryParameters3D.new()
	q.shape=capsule
	q.collision_mask=1
	q.exclude=[cast.town.player.get_rid()]
	for id in cast.spots:
		var s=cast.spots[id].duplicate()
		for hour in [28.,29.6,s.schedule.hours[0]+.1,21.,23.]:
			assert(cast.routes.plan(s,s[s.schedule.at(hour)]))
			assert(not s.path.is_empty(),id)
			for step in s.path:
				assert(absf(step.pos.y-s.pos.y)<.24,id)
				q.transform=Transform3D(Basis.IDENTITY,step.pos+Vector3.UP*.92)
				for hit in cast.get_world_3d().direct_space_state.intersect_shape(q):
					var body=hit.collider
					assert(body==s.home.shell and body.shape_owner_get_owner(body.shape_find_owner(hit.shape))==s.home.blocker,
						"%s blocked at %s by %s"%[id,step.pos,body.get_path()])
				s.pos=step.pos
			s.node=s.goal
			s.path=[]
