extends SceneTree
## Exercise the live town at fixed player positions, without forcing return flags.
var t
var d
var h
var errors=0
var folder=""
const PATH="user://test_departure_14.save"

func _initialize():call_deferred("run")

func check(ok,label):
	if not ok:
		push_error(label)
		errors+=1

func place(pos:Vector3,look:Vector3,dt:float):
	t.player.global_position=h.to_global(pos)
	t.player.camera.global_position=h.to_global(pos+Vector3.UP*1.4)
	t.player.camera.look_at(h.to_global(pos+Vector3.UP*1.4+look))
	d.advance(t)
	d.departures.advance(t,dt)

func signature():
	var obj=h.content.get_node_or_null("DepartureTrace")
	return hash(obj.mesh.get_faces()) if obj else 0

func shoot(stage):
	if folder.is_empty():return
	var poses={
		32:[Vector3(-.39,1.3,.22),Vector3(.16,.23,1.02)],
		35:[Vector3(0,.87,.018),Vector3(.36,.55,.34)],
		36:[Vector3(.13,.54,-.25),Vector3(.28,.34,-1.01)],
		41:[Vector3(0,1.32,-.06),Vector3(.14,.19,-1.03)]}
	var pose=poses[h.lot]
	for item in h.content.layout_items:
		if item.type!=d.departures.SLOTS[h.lot]:continue
		var c=item.rect.get_center()
		var target=Vector3(c.x,0,c.y)+pose[0]
		var cam=t.player.camera
		cam.global_position=h.to_global(target+pose[1])
		cam.look_at(h.to_global(target))
		cam.fov=72.
		cam.force_update_transform()
		cam.reset_physics_interpolation()
		t.update_hillside_lighting()
		for i in 2:await physics_frame
		for i in 2:RenderingServer.force_draw(false)
		check(root.get_texture().get_image().save_png(folder.path_join("%d-%s.png"%[h.lot,stage]))==OK,"write")
		break

func run():
	if OS.get_cmdline_user_args().size():
		folder=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	t=load("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	for i in 8:await physics_frame
	t.set_physics_process(false)
	t.player.set_physics_process(false)
	t.player.set_process(false)
	t.player.hide()
	t.sky.frozen=true
	for layer in t.find_children("*","CanvasLayer",true,false):layer.hide()
	d=t.dwellings
	d.resources[d.ROOM]=load(d.ROOM)
	var first={}
	var changed={}
	for cycle in 2:
		t.arrived=true
		t.clock.hour=14.
		t.sky.reset_phase()
		check(t.cycle==cycle,"cycle")
		for lot in [32,35,36,41]:
			h=d.homes[lot]
			h.set_open(true,true)
			var entry=Vector3(h.entry,.24,0)
			var inside=Vector3(0,.24,h.depth*.5)
			place(inside,Vector3.BACK,.3)
			var base=signature()
			place(entry+Vector3.FORWARD*6.,Vector3.FORWARD,.2)
			place(inside,Vector3.BACK,1.6)
			check(d.inside==lot and base==signature(),"short visit %d"%lot)
			if cycle==0:
				first[lot]=base
				await shoot("first")
			else:check(first[lot]==base,"cleared at gate")
			var contacts=h.find_children("*","CollisionShape3D",true,false).size()
			place(entry+Vector3.FORWARD*1.5,Vector3.FORWARD,.2)
			place(entry+Vector3.FORWARD*6.,Vector3.BACK,.2)
			check(signature()==base,"visible change")
			place(entry+Vector3.FORWARD*6.,Vector3.FORWARD,.2)
			place(inside,Vector3.BACK,.3)
			var now=signature()
			check(now!=base and d.inside==lot,"reentry %d"%lot)
			check(contacts==h.find_children("*","CollisionShape3D",true,false).size(),"collision")
			if cycle==0:changed[lot]=now
			else:check(changed[lot]!=now,"deeper")
			await shoot("next" if cycle else "return")
			place(entry+Vector3.FORWARD*25.,Vector3.FORWARD,.3)
			check(not h.content,"streamed out")
			place(inside,Vector3.BACK,2.)
			check(signature()==now,"reloaded")
			print("PASS ",lot," cycle ",cycle," ",base," -> ",now)
		if cycle==0:
			check(t.save_game(PATH)==OK,"write save")
			check(t.load_game(PATH),"read save")
			for lot in changed:
				h=d.homes[lot]
				place(Vector3(0,.24,h.depth*.5),Vector3.BACK,.1)
				check(signature()==changed[lot],"resume")
			DirAccess.remove_absolute(PATH)
			t.inner.return_to_gate(t)
	for bad in [{3:true},{32:2},{35:false},[]]:
		check(not d.departures.valid(bad),"invalid data")
	print("Departure errors ",errors)
	t.queue_free()
	await process_frame
	# Let the audio mixer release pending Ogg playbacks after the town exits.
	OS.delay_msec(500)
	quit(int(errors>0))
