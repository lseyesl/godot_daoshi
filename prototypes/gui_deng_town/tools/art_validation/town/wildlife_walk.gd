extends SceneTree
## First-person field recording. Use --fixed-fps 20 --write-movie <output>.avi.
## The camera follows the player. Only the time, route and gaze are scripted.
const FPS=20
# Habitat ID, hour, starting offset from anchor, focus offset, travel, seconds, vertical FOV.
const PLAN={
	"bell":[19,14.,Vector3(.22,.27,5.1),Vector3(-.3,.68,-1.),Vector3(.0,0,-.9),4.5,45.],
	"verge":[31,14.,Vector3(-.3,.12,3.75),Vector3(.58,.1,-.48),Vector3(.12,0,-2.78),5.,39.],
	"water":[24,14.,Vector3(.08,.04,2.75),Vector3(-.04,-.12,-.34),Vector3(-.05,0,-2.46),5.,36.],
	"pier":[28,15.,Vector3(.27,-2.,2.42),Vector3(0,-.22,0),Vector3(0,0,-1.86),4.,42.],
	"bats":[27,18.3,Vector3(-6.1,-3.8,.83),Vector3(0,.2,0),Vector3(2.52,0,-.47),4.,49.],
	"moths":[6,20.2,Vector3(2.65,-1.97,.6),Vector3(0,.06,0),Vector3(-2.,0,-.22),4.,46.],
	"glow":[26,20.2,Vector3(-3.58,-1.12,.39),Vector3(.0,0.,0),Vector3(2.54,0,-.32),10.5,47.],
}
var town
var p
var w
var start:Vector3
var focus:Vector3
var travel:Vector3
var duration:float
var elapsed:=0.
var stride:=0.
var active:=false
var left:=false
var ring_shot:=false

func _initialize():call_deferred("run")
func run():
	var args=OS.get_cmdline_user_args()
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	seed(673)
	town=load("res://scenes/main.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	town.set_physics_process(false)
	town.score.set_physics_process(false)
	town.score.silence()
	town.sky.frozen=true
	town.sky.rain=0.
	w=town.wildlife
	p=town.player
	p.set_first_person(true)
	p.set_physics_process(false)
	p.set_process(false)
	root.msaa_3d=Viewport.MSAA_DISABLED
	for layer in town.find_children("*","CanvasLayer",true,false):layer.hide()
	for i in 4:await physics_frame
	for key in PLAN:
		if not args.is_empty() and key not in args:continue
		ring_shot=key=="bell"
		var spec=PLAN[key]
		p.camera.far=12. if key in ["verge","moths","water","glow"] else 36.
		var h=w.habitats[spec[0]]
		town.clock.hour=spec[1]
		town.set_apparitions_night(town.clock.is_night())
		start=h.global_position+spec[2]
		var ray=PhysicsRayQueryParameters3D.create(start+Vector3.UP*.94,start-Vector3.UP*1.4,1,[p.get_rid()])
		var hit=town.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit:start.y=hit.position.y+.035
		p.reset_at(start)
		p.camera.fov=spec[6]
		focus=h.global_position+spec[3]
		travel=spec[4]
		duration=spec[5]
		elapsed=0.
		stride=0.
		town.dwellings.advance(town)
		town.update_hillside_lighting()
		town.sky_light.shadow_enabled=false
		town.town_environment.glow_enabled=false
		w.events.cooldown=999.
		town.visual_budget.update(start)
		town.tree_lod.update_view(start)
		aim()
		w.advance(1./60.)
		p.camera.reset_physics_interpolation()
		for i in 2:await process_frame
		print("START ",key," ",Engine.get_process_frames()," ",Time.get_ticks_msec())
		active=true
		for i in int(duration*FPS):
			if i%FPS==0:print(key," ",i," ",p.global_position," ",h.root.visible," ",h.activity," ",h.motion.centers[0]," ",Time.get_ticks_msec())
			await process_frame
		active=false
		print("CUT ",key," ",Engine.get_process_frames())
	town.queue_free()
	await process_frame
	OS.delay_msec(250)
	quit()

func aim():
	p.update_camera()
	var d:Vector3=(focus-p.camera.global_position).normalized()
	p.orbit_yaw=atan2(-d.x,-d.z)
	p.orbit_pitch=clampf(asin(d.y),-1.42,1.42)
	p.update_camera()

func step(dt):
	elapsed+=dt
	var approach=smoothstep(.36,minf(duration*.74,3.7),elapsed)
	if duration>6.:approach-=smoothstep(4.3,6.6,elapsed)
	var target=start+travel*approach
	var delta:Vector3=target-p.global_position
	var before:Vector3=p.global_position
	delta.y=0.
	p.velocity=(delta/dt).limit_length(1.5)
	p.velocity.y=-1.8
	p.move_and_slide()
	stride+=before.distance_to(p.global_position)
	if stride>.56:
		stride-=.56
		left=not left
		p.foot_contact.emit("left" if left else "right")
		p.play_step(false)
	aim()
	if ring_shot:
		if elapsed>=1. and elapsed-dt<1.:print("RING ",town.survival.skills.ring(town))
		town.survival.skills.advance(town,dt)
	w.advance(dt)
	town.soundscape.mixer.advance(p.global_position+Vector3.UP*1.4,float(not town.clock.is_night()),dt,0.)

func _physics_process(dt):
	if active:step(dt)
	return false
