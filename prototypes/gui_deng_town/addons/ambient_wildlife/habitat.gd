@tool
extends Node3D
const Shape=preload("sculpt.gd")
const SPECIES=["crow","sparrow","rat","moth","firefly","frog","fish","dragonfly","bat","spider","snake","cat"]
@export_enum("crow","sparrow","rat","moth","firefly","frog","fish","dragonfly","bat","spider","snake","cat") var species:String="crow"
@export_range(1,64) var count:=3
@export var seed_value:=617
@export_range(.0,12.) var radius:=1.
@export_range(.1,5.) var size_factor:=1.
@export var route:=Vector3(0,0,2)
@export_range(0.,10.) var alert_radius:=3.
@export_range(0.,1.) var ink_strength:=.9
var paint:ShaderMaterial
# Default alert distance, escape duration, safe wait, end of return.
# The animation clock pauses in cover. Reactions and showcases take priority.
const INSTINCTS={
	"crow":[3.6,2.6,1.4,5.45], "sparrow":[2.7,2.6,1.4,5.45],
	"rat":[2.2,1.7,2.3,6.9], "cat":[1.8,4.,2.3,9.],
	"fish":[2.95,1.32,1.5,3.45], "frog":[2.05,1.45,2.1,4.65],
	"dragonfly":[1.85,.72,.65,2.35], "bat":[4.7,1.1,.85,3.],
	"snake":[2.25,2.2,2.8,5.2], "spider":[1.02,.57,1.5,2.65],
	"firefly":[1.7,.83,1.3,3.1], "moth":[1.18,.68,.63,2.4],
}
# Fraction of the way to safety, kept continuous across re-alerts.
var alarm:=0.
var away:=Vector3.FORWARD
## Enable species-specific alert and retreat. Provide safe routes for ground animals.
@export var cautious:=false
enum Activity { FORAGE, WATCH, FLEE, SHELTER, RETURN }
var activity:=Activity.FORAGE
var safe_time:=0.
@export var terrain_navigation:=true
@export_range(.02,.32) var step_height:=.125
@export_range(5.,65.) var slope_degrees:=39.
@export var cross_habitat:=true
@export var limb_contacts:=true
@export var foraging:=true
@export var food_points:PackedVector3Array=[]
@export_range(0.,2.) var separation:=1.
@export_flags_3d_physics var obstacle_mask:=1
var motion
var refuge=preload("refuge.gd").new()
@export var showcase:=false
@export var quiet:=false
@export var call_sound:AudioStream
@export var automatic:=true
@export var preview:=true
@export_range(0.,24.) var hour:=12.
@export_range(0.,1.) var rain:=0.
@export var lit:=true
@export var listener:Node3D
@export_tool_button("Rebuild") var build_button=rebuild
var speaker:AudioStreamPlayer3D
var call_in:=0.
var pending:=0.
var root:Node3D
var parts:Dictionary={}
var homes:Array[Vector3]=[]
var phases:Array[float]=[]
var elapsed:=0.
var fright:=99.
var reaction:=""
var behavior:=""
var near:=false
var eye:=Vector3.ZERO
var step:=0.
var detail:=0
var actor
var contact:MultiMeshInstance3D
var signature:=""

func _ready():
	if not Engine.is_editor_hint():add_to_group(&"wildlife_neighbors")
	rebuild()

func config():
	return str([species,count,seed_value,radius,size_factor,route,preview,ink_strength,food_points])

func rebuild():
	if is_instance_valid(root):root.free()
	root=Node3D.new()
	root.name="WildlifeRuntime"
	add_child(root,false,Node.INTERNAL_MODE_BACK)
	signature=config()
	parts.clear()
	homes.clear()
	phases.clear()
	actor=null
	contact=null
	elapsed=0.
	reset_activity()
	detail=0
	step=0.
	pending=0.
	if Engine.is_editor_hint() and not preview:return
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value
	for i in (1 if species=="cat" else count):
		var angle=i*2.39996+rng.randf_range(-.21,.21)
		homes.append(Vector3(cos(angle),0,sin(angle))*radius*sqrt(float(i)/count))
		phases.append(rng.randf_range(0,TAU))
	if species=="cat":actor=preload("cat.gd").new()
	if species in ["frog","fish","bat","dragonfly","spider","snake"]:actor=preload("bank.gd").new()
	if species in ["rat","moth","firefly"]:actor=preload("small.gd").new()
	if species in ["crow","sparrow"]:actor=preload("birds.gd").new()
	assert(actor!=null,"Unknown wildlife species")
	paint=preload("paint.gd").make(species,ink_strength) if ink_strength>0. else null
	motion=preload("steering.gd").new()
	motion.setup(self)
	actor.build(self)
	if species=="cat":actor.rig.get_child(0).material_override=paint
	build_lod()
	if species in ["cat","rat","sparrow","crow"]:
		contact=MultiMeshInstance3D.new()
		var plane=PlaneMesh.new()
		plane.size=Vector2(.48,.69)*{"cat":1.1,"crow":.75,"sparrow":.32,"rat":.51}[species]
		var mat=ShaderMaterial.new()
		mat.shader=preload("contact.gdshader")
		plane.material=mat
		contact.multimesh=MultiMesh.new()
		contact.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		contact.multimesh.mesh=plane
		contact.multimesh.instance_count=homes.size()
		contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(contact)
	pose()

func part(id:String,shape):
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=shape.finish()
	m.instance_count=homes.size()
	var batch=MultiMeshInstance3D.new()
	batch.multimesh=m
	if id not in ["light","distant","silk"]:batch.material_override=paint
	if id=="head" and species in ["crow","sparrow"] and paint:
		batch.material_override=preload("paint.gd").make(species+"_head",ink_strength)
	root.add_child(batch)
	parts[id]=batch

func put(id:String,i:int,tr:Transform3D,p:=Vector3.ZERO,b:=Basis.IDENTITY):
	parts[id].multimesh.set_instance_transform(i,tr*Transform3D(b,p))

func ground_shadow(i:int,pos:Vector3,yaw:float,weight:=1.):
	if contact:
		contact.multimesh.set_instance_transform(i,frame(pos+Vector3.UP*.008,yaw,maxf(weight,.001)))

func frame(p:Vector3,yaw:=0.,scale_by:=1.)->Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size_factor*scale_by),p)

func pose():
	motion.begin(self)
	for i in homes.size():
		actor.animate(self,i,elapsed,phases[i])

func active_now()->bool:
	if showcase:return true
	var night=hour>=18. or hour<6.
	match species:
		"sparrow","dragonfly":return not night and rain<.62
		"bat","firefly":return night and rain<.66
		"moth":return night and (lit or reaction=="linger") and rain<.83
		"rat":return night
		"snake":return not night and rain<.76
	return true

func build_lod():
	var shape=Shape.new()
	var dim=Vector3(.075,.074,.174)
	var tone="353344"
	match species:
		"sparrow":tone="9e7144"
		"cat":dim=Vector3(.105,.143,.245)
		"frog","fish":tone="65794a"
		"bat":dim*=.46
	shape.rod(Vector3(0,0,-dim.z),Vector3.ZERO,0.,dim.x,tone,5)
	shape.rod(Vector3.ZERO,Vector3(0,0,dim.z),dim.x,.001,tone,5)
	if species in ["crow","sparrow","bat"]:
		for side in [-1,1]:
			shape.tri(Vector3.ZERO,Vector3(.34*side,.045,-.05),Vector3(0,0,-.135),tone)
	part("distant",shape)
	parts.distant.hide()
	speaker=AudioStreamPlayer3D.new()
	speaker.max_distance=19.
	speaker.unit_size=4.
	speaker.volume_db=-13.
	root.add_child(speaker)
	call_in=4.+fposmod(seed_value*.43,8.)

func coarse():
	for i in homes.size():
		var p=homes[i]
		var f=phases[i]
		var scale_by:=1.
		var yaw:=0.
		var span:=1.
		match species:
			"crow","sparrow":
				scale_by=.37 if species=="sparrow" else 1.
				p.y+=.18*scale_by*size_factor
				if cautious_now():
					var flight:Vector4=actor.refuge_flight(self,i,fright-i*.062-.049*(1.+cos(f)),f)
					p+=Vector3(flight.x,flight.y,flight.z)
					span=.29+.71*smoothstep(.0,.17,flight.w)
				else:
					var a=clampf((fright-i*.062-.16)/4.8,0.,1.)
					span=.29+.71*smoothstep(.0,.13,sin(a*PI))
					p+=route*sin(a*PI)+Vector3(1.6*sin(a*TAU),2.6*sin(a*PI),0.)
			"rat":
				var time=fright-.052*i-.087*(1.+sin(f))
				p=p.lerp(refuge.cover(self,i),smoothstep(0.,.83,time)-smoothstep(4.,6.,time))
				p.y+=.06*size_factor
			"bat":
				var w=elapsed*1.9+f
				p+=Vector3(1.42*cos(w),.23*sin(w*2),1.42*sin(w))
				yaw=-w
			"cat":
				p=p.lerp(refuge.cover(self,i),actor.offset)
				p.y+=.19*size_factor
				yaw=actor.yaw
			"fish":p+=route*.55*sin(elapsed+f*.24)
			_:p.y+=.06*size_factor
		put("distant",i,frame(p,yaw,scale_by),Vector3.ZERO,Basis.from_scale(Vector3(span,1,1)))

func respond(mode:String):
	if mode!="" and cautious:reset_activity()
	reaction=mode
	if mode in ["scatter","reverse"]:fright=0.
	if mode=="watch":fright=99.

func call_at(id:String,at:=Vector3.ZERO,stream:AudioStream=null,pitch:=1.,db:=-13.):
	if Engine.is_editor_hint() or quiet or speaker.playing:return
	var clip=stream if stream else call_sound
	if not clip:
		var path=get_script().resource_path.get_base_dir().path_join(id+".wav")
		if not ResourceLoader.exists(path):return
		clip=load(path)
	speaker.stream=clip
	speaker.position=at
	speaker.volume_db=db
	speaker.pitch_scale=pitch*(1.+sin(elapsed+phases[0])*.085)
	speaker.play()
	call_in=13.+absf(sin(elapsed))*16.

func reset_activity():
	refuge.clear()
	alarm=0.
	activity=Activity.FORAGE
	safe_time=0.
	fright=99.
	near=false

func cautious_now()->bool:
	return cautious and not showcase and behavior=="" and reaction=="" and INSTINCTS.has(species)

func pursuit_radius()->float:
	match species:
		"crow","sparrow":return 1.75
		"rat","cat","snake":return .94
	return 0.

func startle():
	if not cautious_now() or activity==Activity.FLEE:return
	var bird:=species in ["crow","sparrow"]
	if activity==Activity.SHELTER:
		if pursuit_radius()<=0. or refuge.closest(self)>pursuit_radius():return
		if not bird:refuge.move_cover(self)
	if bird and activity!=Activity.RETURN:
		refuge.scatter(self)
	# Reverse an unfinished return at the current distance from the refuge.
	# Avoid snapping the wings shut or steering a rat back through the player.
	var resume:=0.
	if activity==Activity.RETURN:
		if bird:
			refuge.origins.clear()
			resume=actor.reverse_flight(fright)
		elif species=="rat":
			refuge.origins.clear()
			resume=.83*(1.-clampf((fright-4.)/2.,0.,1.))
	if activity!=Activity.RETURN:
		away=Vector3(-eye.x,0,-eye.z).normalized()
		if away.is_zero_approx():away=Vector3.FORWARD
	if species=="snake" and activity==Activity.RETURN:refuge.origins.clear()
	if species=="frog" and activity==Activity.RETURN:
		resume=.12+.45*(1.-clampf((fright-3.)/.57,0.,1.))
	if species=="frog" and speaker:speaker.stop()
	activity=Activity.FLEE
	fright=resume
	near=true
	safe_time=0.
	if bird or species=="bat":
		if bird and speaker.playing:speaker.stop()
		var pitch:float={"crow":.88,"sparrow":1.22,"bat":1.47}[species]
		call_at("flutter",motion.centers[0],null,pitch,-15. if species=="bat" else -11.)

func assess(distance:float):
	var bird:=species in ["crow","sparrow"]
	var profile=INSTINCTS[species]
	var hold:float=profile[1]
	var done:float=profile[3]
	var pursuit:=pursuit_radius()
	var gap:float=refuge.closest(self) if pursuit>0. else distance
	var danger:=distance<alert_radius
	if activity==Activity.RETURN:danger=danger or gap<pursuit
	if bird and activity in [Activity.FORAGE,Activity.WATCH]:
		var closing:float=maxf(0.,refuge.velocity.dot(-eye.normalized()))
		danger=danger or gap<alert_radius-.55+clampf((closing-1.)*1.45,0.,3.6)
	match activity:
		Activity.FORAGE,Activity.WATCH:
			if danger:
				startle()
			else:
				var watch=alert_radius+(2.4 if bird else 1.2)
				if distance<watch:
					activity=Activity.WATCH
					if species=="frog" and speaker:speaker.stop()
				elif distance>watch+.65:activity=Activity.FORAGE
				near=activity==Activity.WATCH
		Activity.FLEE:
			if fright>=hold:
				activity=Activity.SHELTER
				fright=hold
		Activity.SHELTER:
			fright=hold
			if gap<pursuit:
				startle()
				return
			safe_time=0. if distance<alert_radius+1.7 or gap<alert_radius else safe_time+step
			if safe_time>=profile[2]:activity=Activity.RETURN
		Activity.RETURN:
			if danger:
				startle()
			elif fright>=done:
				reset_activity()

	if activity in [Activity.FLEE,Activity.SHELTER]:
		alarm=move_toward(alarm,1.,step/hold)
	elif activity==Activity.RETURN:
		alarm=move_toward(alarm,0.,step/(done-hold))

func advance(dt:float,observer:Vector3):
	if homes.is_empty():return
	eye=to_local(observer)
	var d2:=eye.length_squared()
	var level:=0 if d2<225. else (1 if d2<1600. else (2 if d2<10000. else 3))
	if level==2 and species not in ["crow","sparrow","bat"]:level=3
	if level==1 and species in ["moth","firefly","spider","dragonfly","snake"]:level=3
	var visible_now:=level<3 and active_now()
	if speaker.playing and (not visible_now or quiet):speaker.stop()
	if not visible_now:
		if root.visible:root.hide()
		if cautious and activity!=Activity.FORAGE:reset_activity()
		near=false
		detail=3
		return
	if not root.visible:root.show()
	var changed=detail!=level
	if changed:
		for id in parts:parts[id].visible=(id=="distant")==(level>0)
		if contact:contact.visible=level==0
		if species=="cat":actor.rig.visible=level==0
	detail=level
	pending+=dt
	if not changed and pending<[0.,.09,.2][level]:return
	step=pending
	pending=0.
	if reaction!="freeze":elapsed+=step
	if reaction!="freeze":fright+=step
	call_in-=step
	var distance=sqrt(d2)
	if cautious_now():
		# Hanging silk and flying insects sense a passing head. A bat
		# responds to footsteps under its hunting circuit, even overhead.
		var sense:Vector3=eye
		if species in ["spider","moth","dragonfly","firefly"]:sense.y+=1.5
		if species=="spider":sense.y+=.47
		if species=="bat":sense.y*=.36
		refuge.observe(eye,step)
		assess(sense.length())
	elif distance<alert_radius and not near and reaction not in ["watch","freeze","reverse"]:
		fright=0.
		near=true
		if species in ["crow","sparrow","bat"]:call_at("flutter")
	if not cautious_now() and distance>alert_radius+1.7:near=false
	if call_in<=0. and activity==Activity.FORAGE and level==0 and species in ["crow","frog"] and fright>5.:
		call_at("caw" if species=="crow" else "frog")
	if speaker.playing and activity==Activity.FLEE and species in ["crow","sparrow","bat","rat","snake"]:
		speaker.position=motion.centers[0]
	if detail==0:pose()
	else:coarse()

func _physics_process(dt):
	if Engine.is_editor_hint() and signature!=config():rebuild()
	if homes.is_empty() or (not automatic and not Engine.is_editor_hint()):return
	var target=listener if is_instance_valid(listener) else get_viewport().get_camera_3d()
	advance(dt,target.global_position if target else to_global(Vector3(0,0,-7)))
