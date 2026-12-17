extends SceneTree
## 《多一步》独立拍摄，主镇地图不落盘。
var studio
var tick=0
var contacts=[]
const LENGTH=[4,5,3,4,4,4,3,3,3]
const FPS=16

func _initialize():run.call_deferred()

func frame_at(index,u):
	var time=[0.,5.*u,5.+3.*u,8.,8.+4.*u,12.+4.*u,16.,16.,16.][index]
	studio.scrub(time)
	var at=studio.subject.global_position
	var offset=Vector3(at.x,0.,at.z)
	var a=Vector3.ZERO
	var b=Vector3.ZERO
	var angle=45.
	var visible_actor=index not in [0,3,6,8]
	studio.figure.visible=visible_actor
	var ghost=studio.stage.innkeeper
	ghost.visible=index in [5,7,8]
	if ghost.visible:
		var behind=index==5
		studio.direct("掌柜",Vector3(3.1,.04,27.4) if behind else Vector3(2.23,.02,16.58),180. if behind else -42.,true,"idle")
	match index:
		0:
			a=Vector3(1.28,2.5,29.-1.5*u)
			b=Vector3(2.,3.25,20.)
			angle=36.
		1:
			a=offset+Vector3(-.95,2.0-.45*u,3.25)
			b=offset+Vector3(.45,1.65,-4.)
			angle=53.
		2:
			a=offset+Vector3(1.08,1.04,.92)
			b=offset+Vector3(0.,1.,0.)
			angle=34.
		3:
			a=Vector3(2.3,1.46,24.2+.85*u)
			b=Vector3(2.,1.1,32.)
			angle=38.
		4:
			a=offset+Vector3(-.65,1.64,1.54)
			b=offset+Vector3(.48,1.49,-3.7)
			angle=47.
		5:
			a=offset+Vector3(.85,1.51,-2.14)
			b=offset+Vector3(.15,1.38,.5)
			angle=36.
		6:
			a=Vector3(2.1,1.48,20.8)
			b=Vector3(2.56,1.36,27.4)
			angle=21.-4.*u
		7:
			a=offset+Vector3(-.77+.14*u,1.62,1.4-.19*u)
			b=Vector3(2.08,1.39,16.58)
			angle=43.
		8:
			a=Vector3(2.12,1.48,18.48-.42*u)
			b=Vector3(2.23,1.47,16.58)
			angle=29.
	studio.lens.global_transform=Transform3D(Basis.IDENTITY,a).looking_at(b)
	studio.lens.fov=angle

func run():
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path():
		push_error("请指定独立输出目录的绝对路径")
		quit(1)
		return
	var out=args[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(1)
		return
	studio=load("res://scenes/systems/director.tscn").instantiate()
	root.add_child(studio)
	for j in 4:await physics_frame
	studio.controls.hide()
	studio.show_hud(false)
	studio.camera_mode(3)
	studio.lens.far=68.
	studio.set_control("hour",17.77)
	studio.set_control("fog",.033)
	var p=studio.subject
	p.reset_at(Vector3(2.,.05,31.))
	p.orbit_yaw=0.
	p.model.rotation.y=PI
	p.foot_contact.connect(func(side):contacts.append([tick,side]))
	studio.toggle_record()
	for i in 961:
		tick=i
		if i in [0,480]:Input.action_press("move_forward")
		if i in [363,804]:Input.action_release("move_forward")
		p._physics_process(1./60.)
		p.animation.advance(1./60.)
		studio.capture_pose(1./60.)
		if i%120==0:print(i," ",p.global_position)
	studio.toggle_record()
	var file=FileAccess.open(out+"/steps.json",FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_string(JSON.stringify(contacts))
	file.close()
	studio.scrub(0.)
	studio.stage.process_mode=Node.PROCESS_MODE_DISABLED
	studio.set_process(false)
	studio.set_physics_process(false)
	for index in LENGTH.size():
		if args.size()>2 and not str(index) in args[2]:continue
		if args.size()>1 and args[1]!="preview" and not str(index) in args[1]:continue
		var frames=LENGTH[index]*FPS
		if args.size()>1 and args[1]=="preview":frames=2
		for i in frames:
			frame_at(index,float(i)/(frames-1))
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(out+"/%02d-%03d.png"%[index,i])!=OK:
				quit(1)
				return
		print("Shot ",index," complete")
	studio.queue_free()
	await process_frame
	quit()
