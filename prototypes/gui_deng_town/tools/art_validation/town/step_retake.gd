extends "res://tools/art_validation/town/one_more_step.gd"
const START=[0.,2.,7.,12.,14.5,18.5,25.,27.5,28.]
const FRAMES=[32,80,80,40,64,104,40,8,32]
var raw=[]
var track
var lamp
var lamp_light
var bounce

func configure():
	track=studio.performance
	var listen=studio.gesture_bank["侧耳倾听"].duplicate()
	listen.merge(studio.gesture_bank["护腰戒备"])
	var turn=studio.gesture_bank["回望"].duplicate()
	turn.merge(studio.gesture_bank["护腰戒备"])
	for pair in [[9.,{}],[9.46,listen],[10.22,listen],[11.95,turn],[14.,{}],[21.73,{}],[22.15,listen],[22.94,turn],[24.35,turn],[25.,listen],[25.28,studio.gesture_bank["受惊后缩"]],[26.,listen],[28.,{}]]:
		track.key(pair[0],pair[1])
	studio.direct("掌柜",Vector3(3.1,.04,27.4),180.,true,"idle")
	for pair in [[0.,false],[18.5,true],[22.5,false],[25.,true],[28.,false]]:
		track.show_at(pair[0],"掌柜",pair[1])
	for t in [8.875,21.75,24.875,31.25]:
		track.sound(t,"石板脚步",-4.,-.55 if t<24 else .25)
		for cue in track.sounds:
			if cue.t==t:cue.role="extra"
	for k in contacts:
		track.sound(k[0]/60.+(2. if k[0]<480 else 6.5),"石板脚步",-9.,-.14 if k[1]=="left" else .14)
	track.sound(9.17,"衣料",-10.)
	track.sound(.24,"暮鼓",-8.)
	track.sound(28.,"晨钟",-16.)
	studio.refresh_keys()

func pose_time(t):
	if t<2.:return 0.
	if t<8.1:return t-2.
	if t<14.5:return minf(7.99,6.1+(t-8.1)*3.65)
	if t<20.:return t-6.5
	return minf(16.,13.5+(t-20.)*3.85)

func map_take():
	raw=studio.take
	studio.take=[]
	for i in 1921:
		var t=i/60.
		var k=raw[roundi(pose_time(t)*60)].duplicate()
		var hold=smoothstep(8.07,8.52,t)*(1.-smoothstep(14.1,14.5,t)) if t<14.5 else smoothstep(19.94,20.49,t)
		if hold>0.:
			k.bones=k.bones.duplicate()
			for bone in k.bones.size():
				k.bones[bone]=k.bones[bone].interpolate_with(studio.rig.get_bone_rest(bone),hold)
		k.t=t
		studio.take.append(k)

func frame_at(index,u):
	var t=START[index]+u*FRAMES[index]/FPS
	studio.scrub(t)
	var pos=studio.subject.global_position
	var o=Vector3(pos.x,0.,pos.z)
	studio.figure.visible=index in [1,2,4,5,6]
	bounce.visible=index in [2,5]
	bounce.global_position=o+Vector3(1.35,1.95,-1.6)
	var a=Vector3.ZERO
	var b=Vector3.ZERO
	var angle=36.
	match index:
		0,8:
			lamp.visible=index==0
			lamp_light.visible=index==0
			a=Vector3(1.28,2.5,29.-.75*u)
			b=Vector3(2.,3.25,20.)
		1:
			a=o+Vector3(-.95,2.-.45*u,3.25)
			b=o+Vector3(.45,1.65,-4.)
			angle=53.
		2:
			var lean=smoothstep(8.95,11.94,t)
			a=o+Vector3(2.26,1.35+.15*lean,.14-1.27*lean)
			b=o+Vector3(.04,1.32+.06*lean,-.1)
			angle=34.-9.*lean
		3:
			a=Vector3(2.3,1.46,24.2+.6*u)
			b=Vector3(2.,1.1,32.)
			angle=38.
		4:
			a=o+Vector3(-.65,1.64,1.54)
			b=o+Vector3(.48,1.49,-3.7)
			angle=47.
		5:
			var sweep=smoothstep(21.75,22.39,t)-smoothstep(22.65,23.45,t)
			a=o+Vector3(.85-1.12*sweep,1.51,-2.14)
			b=o+Vector3(.15-.16*sweep,1.38,.5)
			angle=36.-6.*sweep
		6,7:
			studio.actors["掌柜"].global_position=Vector3(2.23,.02,16.58)
			studio.actors["掌柜"].global_rotation_degrees.y=-42.
			if index==6:
				a=o+Vector3(-.77+.14*u,1.62,1.4-.19*u)
				b=Vector3(2.08,1.39,16.58)
				angle=43.
			else:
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
	map_take()
	configure()
	bounce=OmniLight3D.new()
	bounce.light_color=Color("ffc487")
	bounce.light_energy=.84
	bounce.omni_range=3.8
	studio.stage.add_child(bounce)
	lamp=studio.stage.walk.get_node("lantern")
	for light in studio.stage.walk.find_children("*","OmniLight3D",true,false):
		if light.global_position.distance_to(lamp.global_position)<.6:lamp_light=light
	var file=FileAccess.open(out+"/events.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(track.sounds))
	file.close()
	studio.stage.process_mode=Node.PROCESS_MODE_DISABLED
	studio.set_process(false)
	studio.set_physics_process(false)
	var samples={2:[0,23,29,40,58,79],5:[0,44,61,63,64,66,73,91,103],6:[0,7,38],7:[6],8:[3]}
	for index in FRAMES.size():
		var frames=range(FRAMES[index])
		if args.size()>1:
			if args[1]=="preview":frames=samples.get(index,[])
			elif not str(index) in args[1]:continue
		for i in frames:
			frame_at(index,float(i)/FRAMES[index])
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(out+"/%02d-%03d.png"%[index,i])!=OK:
				quit(1)
				return
		print("Done ",index)
	studio.queue_free()
	await process_frame
	quit()
