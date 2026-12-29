extends SceneTree
## Campaign field walk, daytime or night. Keep the standard first-person HUD,
## camera projection, draw distance, clock, audio and movement collision.
## Arguments after -- are a CSV prefix, day or night, then --first-person.
const PLAN=preload("res://terrain/plan.gd")
var t
var p
var w
var trail:Array[Vector2]=[]
var idx:=0
var tick:=0
var last_tick:=0
var stops={}
var pause:=0
var night:=false
var prev:Vector3
var total:=0.
var pitch:=-.17
var yaw:=0.
var trace:FileAccess
var ending:=false
var mark:={}
var hits={}
var closest={}
var contacts={}
var past={}

func _initialize():call_deferred("run")

func point(x:float,z:float,tag:="",seconds:=0.):
	if tag!="":mark[trail.size()]=tag
	if seconds>0.:stops[trail.size()]=int(seconds*60)
	trail.append(Vector2(x,z))

func run():
	var args=OS.get_cmdline_user_args()
	if args.size()<2 or args[1] not in ["day","night"] or Engine.physics_ticks_per_second!=60:
		push_error("Use a CSV prefix and day or night at 60 physics ticks per second")
		quit(1)
		return
	night=args[1]=="night"
	trace=FileAccess.open(args[0]+".csv",FileAccess.WRITE)
	if not trace:
		push_error("Cannot write field walk trace")
		quit(1)
		return
	seed(673)
	t=load("res://scenes/systems/campaign.tscn").instantiate()
	t.capture_mouse=false
	t.get_node("Town/TempleHillside/RuinedTemple/TownClock").starting_hour=18.03 if night else 7.3
	root.add_child(t)
	p=t.player
	p.set_first_person(true)
	w=t.wildlife
	trace.store_line("time,frame,hour,x,y,z,habitat,distance,state,detail,inview,unblocked,span,px,py")
	var v=t.get_node("Valley")
	for z in range(102,24,-2):point(v.lane(z),z,"bend" if z==64 else "")
	var road=PLAN.ROADS[0][2]
	for j in 5:point(road[j][0],road[j][1],["gate","market","alley","lane","street"][j])
	point(2,-4.3,"innfront")
	point(2,-8.5,"innturn",.55)
	point(.65,-8.5,"door")
	point(-2.8,-8.45,"desk",3.6)
	point(.65,-8.5,"leave")
	point(2,-8.5,"river",.65)
	point(2,-12)
	point(.9,-13.9)
	for j in range(7,10):point(road[j][0],road[j][1])
	point(3.7,-22.5,"bridge")
	point(14,-22.5,"east")
	point(14,-29,"landing")
	point(11.86,-29,"pier",.8)
	point(11.86,-31.7,"end",2.8)
	prev=p.position
	print("START ",p.position," ",p.camera.fov," ",p.camera.far," ",t.clock.hour," ",t.clock.cycle_seconds," ",root.size," ",root.msaa_3d)
	physics_frame.connect(drive)


func axes(v:Vector2):
	var local=v.rotated(p.orbit_yaw)
	for a in ["strafe_left","strafe_right","move_forward","move_back"]:Input.action_release(a)
	if v.length_squared()>.001:
		Input.action_press("strafe_left" if local.x<0 else "strafe_right",absf(local.x))
		Input.action_press("move_forward" if local.y<0 else "move_back",absf(local.y))

func aim(target:float,tilt:float):
	yaw+=clampf(wrapf(target-yaw,-PI,PI)*.093,-.029,.029)
	pitch=lerpf(pitch,tilt,.065)
	p.orbit_yaw=yaw
	p.orbit_pitch=pitch

func drive():
	if ending:return
	tick+=1
	var pos:Vector3=p.position
	var xz=Vector2(pos.x,pos.z)
	if pos.distance_to(prev)>.5:
		print("JUMP ",tick," ",prev," to ",pos)
		finish(1)
		return
	total+=pos.distance_to(prev)
	prev=pos
	if tick%12==0:sample(pos)
	measure(xz)

	if tick%120==0:print("RUN ",tick/60.," ",Engine.get_process_frames()," ",Time.get_ticks_msec()," ",idx," ",pos," ",t.clock.hour," ",p.camera.fov," ",t.sky.effective_rain)
	if tick-last_tick>850 or t.clock.is_night()!=night:
		print("BLOCK ",idx," ",pos," ",trail[idx]," ",t.clock.hour," ",t.choose_target())
		for i in p.get_slide_collision_count():print(p.get_slide_collision(i).get_collider().get_path())
		finish(1)
		return
	if tick<48:return
	var diff:Vector2=trail[idx]-xz
	if diff.length()<.18 or pause>0:
		if pause==0:
			if mark.has(idx):print("AT ",mark[idx]," ",tick/60.," ",pos," ",t.choose_target())
			pause=stops.get(idx,0)
		if pause>0:
			axes(Vector2.ZERO)
			match mark[idx]:
				"desk":
					if pause>148:aim(2.18,-.27)
					else:aim(4.7124,-.15)
				"river":aim(-.82,-.12)
				"pier":aim(.04,-.18)
				"end":aim(-.09,-.54 if pause>82 else -.21)
				"innturn":aim(1.57,-.1)
			pause-=1
			if pause>0:return
		idx+=1
		last_tick=tick
		if idx==trail.size():finish(0);return
		diff=trail[idx]-xz
	var forward:=diff.normalized()
	var look=diff
	if idx+1<trail.size() and not stops.has(idx):
		var ahead=trail[idx+1]-trail[idx]
		look+=ahead.limit_length(maxf(0.,2.7-diff.length()))
	var angle=atan2(-look.x,-look.y)
	var tilt=-.205 if pos.z>25 else -.16
	if pos.z<0. and pos.z> -8.4 and xz.x>0.:angle+=.31*smoothstep(.0,5.5,-pos.z)
	if mark.get(idx)=="east":tilt=-.08
	if mark.get(idx)=="end":tilt=-.33
	aim(angle,tilt)
	axes(forward)
# Approximate bird body centres, not a mesh collision test.

func measure(xz:Vector2):
	for h in w.habitats:
		if h.speaker.playing and not past.get(h.name,false):
			print("CUE ",tick/60.," ",h.name," ",h.speaker.stream.resource_path.get_file())
		past[h.name]=h.speaker.playing
		if h.species not in ["crow","sparrow","cat","rat","snake"] or not h.root.is_visible_in_tree() or h.detail!=0:continue
		for i in h.homes.size():
			var at=h.to_global(h.motion.centers[i])
			var id=h.name+"."+str(i)
			var xdist=Vector2(at.x,at.z).distance_to(xz)
			if not contacts.has(id) or xdist<contacts[id][0]:
				contacts[id]=[xdist,tick/60.,h.activity,at.y-p.position.y]
			if not h.species in ["crow","sparrow"]:continue
			at.y+=.18*h.size_factor*(.37 if h.species=="sparrow" else 1.)
			var dist=p.camera.global_position.distance_to(at)
			if not closest.has(id) or dist<closest[id][0]:
				closest[id]=[dist,tick/60.,h.activity,at.y-p.camera.global_position.y]
			if dist<.6:hits[id]=hits.get(id,0)+1

# Frustum and line of sight are geometric estimates. Check the recording
# for actual contrast, HUD occlusion and recognisability.
func sample(pos:Vector3):
	var c=p.camera
	for h in w.habitats:
		if not h.root.is_visible_in_tree() or pos.distance_to(h.global_position)>16.:continue
		var inside=0
		var clear=0
		var span=0.
		var center=Vector2.ZERO
		for i in h.homes.size():
			var world=h.to_global(h.motion.centers[i])
			if h.species in ["crow","sparrow","rat","cat"]:world.y+=h.size_factor*.13
			if not c.is_position_in_frustum(world):continue
			inside+=1
			var ray=PhysicsRayQueryParameters3D.create(c.global_position,world,1,[p.get_rid()])
			if not t.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():continue
			clear+=1
			var at=c.unproject_position(world)
			var meters={"crow":.43,"sparrow":.15,"rat":.25,"cat":.7,"moth":.04,"bat":.28,"snake":.85,"firefly":.013,"spider":.032,"fish":.20,"dragonfly":.093,"frog":.073}[h.species]
			var size=at.distance_to(c.unproject_position(world+c.global_basis.x*meters))
			if size>span:
				span=size
				center=at
		trace.store_csv_line(PackedStringArray([tick/60.,Engine.get_process_frames(),t.clock.hour,pos.x,pos.y,pos.z,h.name,pos.distance_to(h.global_position),h.activity,h.detail,inside,clear,span,center.x,center.y]))
	if tick%120==0:trace.flush()

func finish(code):
	ending=true
	axes(Vector2.ZERO)
	if not hits.is_empty():code=1
	print("END ",tick/60.," ",Engine.get_process_frames()," ",total," ",Time.get_ticks_msec()," ",p.position," ",code)
	for id in closest:
		if closest[id][0]<8.:
			print("CLOSE ",id," ",closest[id]," frames under 0.6m ",hits.get(id,0))
	for id in contacts:
		if contacts[id][0]<.6 and absf(contacts[id][3])<.44:print("STEP ",id," ",contacts[id])
	trace.close()
	cleanup.call_deferred(code)

func cleanup(code):
	t.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(code)
