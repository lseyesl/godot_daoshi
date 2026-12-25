extends Node3D
## One mooring, no story state. Coordinates are relative to NorthLake.
const Basin=preload("res://terrain/north_lake.gd")
const BERTH=Vector3(-10.25,Basin.WATER,-66.4)
const PIER=Vector3(-12.78,.09,-64.96)
const HELM=Vector3(0,.28,1.66)
const JETTY=Rect2(-14.64,-71.32,3.28,12.6)
var speed:=0.
var turn:=0.
var stroke:=0.
var splash:AudioStreamPlayer3D
var rope:=MeshInstance3D.new()
var hull:=StaticBody3D.new()
var sweep:=MeshInstance3D.new()

func setup(mesh:Mesh,line:Mesh,oar:Mesh):
	name="Sampan"
	set_meta("story_dynamic",true)
	var skin=MeshInstance3D.new()
	skin.mesh=mesh
	add_child(skin)
	rope.mesh=line
	add_child(rope)
	sweep.mesh=oar
	add_child(sweep)
	sweep.position=Vector3(.68,.53,1.48)
	var box=BoxShape3D.new()
	box.size=Vector3(1.55,1.3,5.7)
	var shape=CollisionShape3D.new()
	shape.shape=box
	shape.position.y=.54
	hull.add_child(shape)
	add_child(hull)
	splash=preload("res://scripts/town_audio.gd").emitter(self,"Scull",Vector3(.98,0,2.48),14.,4.)
	splash.stream=preload("res://assets/sfx/foley_oar.ogg")
	moor()

func moor():
	transform=Transform3D(Basis.IDENTITY,BERTH)
	speed=0.
	turn=0.
	stroke=0.
	splash.stop()
	sweep.rotation.y=0.
	hull.collision_layer=1
	rope.show()
	reset_physics_interpolation()

# Only the east side is open. Check both ends against the accessible pier,
# so a bow-first approach does not require scraping along the posts.
func near_pier()->bool:
	if position.x< -11.73:return false
	for end in [-2.65,0.,2.65]:
		var tip=position+basis.z*end
		var nearest=Vector2(-11.73,clampf(tip.z,-69.8,-63.4))
		if nearest.distance_to(Vector2(tip.x,tip.z))<2.7:return true
	return false

func can_land()->bool:
	return absf(speed)<.85 and near_pier()

func offer(town,choice,button):
	var p=town.player
	if p.vessel==self:
		var keys="左摇杆 行船转向" if town.using_gamepad else "W/S 进退　A/D 转向"
		if can_land():
			choice.offer("boat/land",button+"系缆下船　"+keys,55)
		else:
			var home=basis.inverse()*(BERTH-position)
			var side="后" if home.z>absf(home.x) else "前" if -home.z>absf(home.x) else "左" if home.x<0 else "右"
			var hint="松开减速靠岸" if near_pier() and home.z*speed<=0. else "木埠在船"+side+"方 %d 米"%ceili(home.length())
			choice.hint=keys+"　"+hint
		return true
	if town.has_meta("director_session") or p.xr or not p.playback_enabled:return false
	var point=get_parent().to_local(p.global_position)
	if p.is_on_floor() and absf(point.y-.04)<.15 and absf(point.x+12.58)<1.02 and absf(point.z+65.9)<2.3:
		choice.offer("boat/board",button+"解缆上船",35)
		return true
	return false

func use(p,id:String)->bool:
	if id=="boat/board" and not p.vessel:
		p.reset_at(to_global(HELM))
		p.vessel=self
		hull.collision_layer=0
		rope.hide()
		p.orbit_yaw=global_rotation.y
		p.orbit_pitch=-.16
		p.model.rotation.y=global_rotation.y+PI
	elif id=="boat/land" and p.vessel==self and can_land():
		var landing=PIER
		landing.z=clampf((position+basis.z*HELM.z).z,-69.8,-63.4)
		p.reset_at(get_parent().to_global(landing))
		p.orbit_yaw=PI
		p.model.rotation.y=0.
	else:return false
	p.update_camera()
	p.reset_physics_interpolation()
	p.camera.reset_physics_interpolation()
	return true

# Test both gunwales from bow to stern, including during turns.
func navigable(at:Vector3,yaw:float)->bool:
	var frame=Basis(Vector3.UP,yaw)
	for i in range(-4,5):
		var mid=at+frame.z*(i*.75)
		for side in [-1,1]:
			var q=mid+frame.x*(side*(.93-.04*i*i))
			if q.z> -62. or q.z< -99. or Basin.shore(q.x,q.z)>-1.45:return false
			if JETTY.has_point(Vector2(q.x,q.z)):return false
			if Vector2((q.x+5.)/6.,(q.z+85.)/4.6).length_squared()<1.:return false
	return true

func pilot(p,axes:Vector2,dt:float):
	var thrust=-axes.y
	speed=move_toward(speed,thrust*(3.65 if thrust>0 else 2.1),dt*(1.6 if is_zero_approx(thrust) else 2.35))
	turn=move_toward(turn,-axes.x*1.02,dt*3.6)
	var angle=turn*dt
	if angle!=0. and navigable(position,rotation.y+angle):
		rotation.y+=angle
		p.orbit_yaw+=angle
	else:turn=0.
	if speed!=0.:
		var next=position-basis.z*speed*dt
		if navigable(next,rotation.y):position=next
		else:speed=0.
	var effort=minf(1.,absf(speed)*.4+absf(turn)*.7)
	var previous=stroke
	stroke+=dt*3.5*signf(speed if speed!=0 else turn)
	sweep.rotation.y=lerp_angle(sweep.rotation.y,.48*effort*sin(stroke),dt*7.)
	if effort>.1 and floori(previous/PI)!=floori(stroke/PI):
		get_parent().get_parent().main_river.ripple(splash.global_position)
		splash.pitch_scale=randf_range(.94,1.06)
		splash.volume_db=lerpf(-27.,-17.,effort)
		splash.play()
	p.global_position=to_global(HELM)
	p.model.rotation.y=global_rotation.y+PI
