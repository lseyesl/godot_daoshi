extends SceneTree
## Optional -- <directory> captures from fixed inspection cameras in the town.
var t
var h
var a
var failures:=0
var folder:=""
func _initialize():run.call_deferred()

func check(ok:bool,msg:String):
	if not ok:
		push_error(msg)
		failures+=1

func place(pos:Vector3,eye:Vector3,target:Vector3):
	t.player.position=h.to_global(pos)
	t.dwellings.advance(t)
	var cam=t.player.camera
	cam.global_position=h.to_global(eye)
	cam.look_at(h.to_global(target))

func snap(id:String):
	if folder.is_empty():return
	t.update_hillside_lighting()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(folder.path_join(id+".png"))==OK,"capture")

func run():
	if OS.get_cmdline_user_args().size():
		folder=OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(folder)
	t=load("res://scenes/main.tscn").instantiate()
	root.add_child(t)
	for i in 8:await physics_frame
	t.set_physics_process(false)
	t.player.set_physics_process(false)
	t.player.set_process(false)
	t.player.hide()
	for layer in t.find_children("*","CanvasLayer",true,false):layer.hide()
	t.dwellings.resources[t.dwellings.ROOM]=load(t.dwellings.ROOM)
	t.arrived=true
	t.discovery.wait=0.
	t.clock.hour=12.
	h=t.dwellings.homes[11]
	a=t.discovery.anomalies
	var entry=Vector3(h.entry,.25,0)
	var eye=entry+Vector3(.24,1.19,-3.36)
	var aim=entry+Vector3(0,1.04,.5)
	place(entry+Vector3.FORWARD*5.,eye,aim)
	check(not a.advance(t,10.,false),"day")
	t.clock.hour=22.
	t.set_apparitions_night(true)
	check(not a.advance(t,9.,true),"story priority")
	t.soundscape.mixer.events_enabled=true
	t.discovery.advance(t,.3)
	check(a.active=="meal" and a.voice.playing and not t.soundscape.mixer.events_enabled,"meal")
	place(entry+Vector3.FORWARD*2.,eye,aim)
	a.advance(t,.3,false)
	check(a.active=="" and not a.voice.playing,"silence at door")
	h.set_open(true,true)
	await physics_frame
	var desk=h.content.desk
	var scroll=a.scroll(h)
	var interior=desk+Vector3(.51,.71,-1.95)
	var seat=Vector3(0,.24,h.depth*.5)
	place(seat,interior,scroll)
	a.advance(t,.3,false)
	check(a.observed.has(11),"saw hanging scroll")
	await snap("before")
	place(entry+Vector3.FORWARD*6.,eye,eye+Vector3.FORWARD)
	check(not a.advance(t,.2,false),"cooldown")
	h.set_open(false,true)
	check(a.advance(t,39.,false) and a.marked.has(11),"changed out of sight")
	place(entry+Vector3.FORWARD*21.,eye,aim)
	place(seat,interior,scroll)
	a.advance(t,.3,false)
	check(h.content.has_node("Cinnabar"),"mark retained after unload")
	await snap("after")
	a.restore(t)
	check(not h.content.has_node("Cinnabar"),"reset mark")
	h.set_open(true,true)
	await physics_frame
	a.advance(t,.3,false)
	place(entry+Vector3.FORWARD*4.,eye,aim)
	check(not a.advance(t,.3,false),"no visible spawn")
	t.player.camera.look_at(h.to_global(eye+Vector3.FORWARD))
	check(a.advance(t,.3,false) and a.active=="shadow","spawn behind")
	t.player.camera.look_at(h.to_global(aim))
	a.advance(t,.12,false)
	check(a.glimpse>0. and a.active=="shadow","visible before dissolve")
	await snap("figure")
	a.advance(t,.6,false)
	check(a.active=="","vanish on look")
	await snap("empty")
	a.restore(t)
	place(seat,interior,scroll)
	a.advance(t,.3,false)
	h.set_window(true,true)
	t.state.run.houses={11:{"vented":true,"seen":3,"opened":true,"dark":false}}
	var sill=Vector3(-h.width*.5,1.54,h.depth*.5)
	place(entry+Vector3.FORWARD*4.,sill+Vector3(2.,.14,.79),sill)
	await snap("open")
	check(a.advance(t,.3,false) and a.last=="window","window")
	check(not h.vented and t.state.run.houses[11]=={"vented":false,"seen":3,"opened":true,"dark":false},"window state")
	await create_timer(.48).timeout
	await snap("closed")
	a.advance(t,.3,true)
	check(a.active=="" and not a.voice.playing,"interrupt")
	a.restore(t)
	h.set_open(true,true)
	place(seat,interior,scroll)
	a.advance(t,.3,false)
	place(entry+Vector3.FORWARD*4.,eye,eye+Vector3.FORWARD)
	check(a.advance(t,.3,false) and a.active=="shadow","night again")
	t.clock.hour=8.
	a.advance(t,.01,false)
	check(a.shadow==null and not a.voice.playing,"dawn")
	t.queue_free()
	await process_frame
	OS.delay_msec(450)
	print("House anomaly failures ",failures)
	quit(int(failures>0))
