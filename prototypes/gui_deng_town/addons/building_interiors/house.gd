extends Node3D
## Runtime shell. Origin is the front wall, +Z goes into the building.
var half_clearance:=.61
var loft
var lot:int
var width:float
var depth:float
var entry:float
var rise:float
var approach_length:float
var wings:Array[Node3D]=[]
var blocker:CollisionShape3D
var opened:=false
var fraction:=0.
var content
var rear:CollisionShape3D
var shell:=StaticBody3D.new()

var desk_contact:CollisionShape3D
var trace_contact:CollisionShape3D

func place_contacts(desk:Vector3,trace:Vector3):
	desk_contact.position=Vector3(desk.x,.55,desk.z)
	if trace_contact:trace_contact.position=Vector3(trace.x,.55,trace.z)

func solid(center:Vector3,size:Vector3)->CollisionShape3D:
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	shape.position=center
	shell.add_child(shape)
	return shape

func build(id:int,w:float,d:float,x:float,meshes:Array,small_props:=false,loft_timber=null,door_scale:=1.):
	half_clearance=.61*door_scale
	var hinge=.615*door_scale
	name="Dwelling%d"%id
	lot=id
	width=w
	depth=d
	entry=x
	set_meta("story_dynamic",true)
	add_child(shell)
	var floor_body:=StaticBody3D.new()
	floor_body.set_meta("module_id","floor_planks")
	add_child(floor_body)
	var slab:=solid(Vector3(0,-.32,d*.5),Vector3(w,1.,d))
	slab.reparent(floor_body,false)
	if loft_timber:
		loft=preload("loft.gd").new()
		add_child(loft)
		loft.position.y=.18
		loft.build(loft_timber,w,d)
		loft.furnish(loft_timber,-w*.5,id)
		var visual=MeshInstance3D.new()
		visual.mesh=loft_timber.finish()
		loft.add_child(visual)
		for side in [-1,1]:
			solid(Vector3(side*(w*.5-.06),4.5,d*.5),Vector3(.12,3.,d))
			solid(Vector3(0,4.5,d*.5+side*(d*.5-.06)),Vector3(w,3.,.12))
	solid(Vector3(0,5.91 if loft else 2.91,d*.5),Vector3(w,.18,d))
	rear=solid(Vector3(0,1.5,d-.06),Vector3(w,3.,.12))
	desk_contact=solid(Vector3(-w*.5+.65,.55,d-.71),Vector3(.77,.82,.91))
	if small_props:solid(Vector3(w*.5-.51,.42,d-.83),Vector3(.53,.5,.91))
	else:trace_contact=solid(Vector3(w*.5-.76,.55,d-.81),Vector3(.83,.74,.82))
	for s in [-1,1]:
		solid(Vector3(s*(w*.5-.06),1.5,d*.5),Vector3(.12,3.,d))
		var span:float=w*.5-s*x-half_clearance
		solid(Vector3(x+s*(half_clearance+span*.5),1.5,.06),Vector3(span,3.,.12))
		var pivot:=Node3D.new()
		pivot.position=Vector3(x+s*hinge,.12,.028)
		add_child(pivot)
		wings.append(pivot)
		var panel:=MeshInstance3D.new()
		panel.mesh=meshes[wings.size()-1]
		panel.position=Vector3(-s*hinge,0,-.028)
		pivot.add_child(panel)
		# Camera-only contact, so swinging panels never shove the player.
		var guard:=StaticBody3D.new()
		guard.collision_layer=1<<19
		guard.collision_mask=0
		pivot.add_child(guard)
		var leaf:=solid(Vector3(-s*hinge*.5,1.12,0),Vector3(half_clearance,2.16,.08))
		leaf.reparent(guard,false)
	solid(Vector3(x,2.64,.06),Vector3(2.*half_clearance,.72,.12))
	blocker=solid(Vector3(x,1.2,.03),Vector3(2.*half_clearance,2.16,.08))
	set_physics_process(false)

func set_open(value:bool,instant:=false):
	opened=value
	if not value:blocker.disabled=false
	if instant:
		fraction=float(value)
	_pose()
	set_physics_process(fraction!=float(value))

func _pose():
	wings[0].rotation.y=-fraction*PI*.5
	wings[1].rotation.y=fraction*PI*.5
	blocker.disabled=fraction==1.

func _physics_process(delta):
	fraction=move_toward(fraction,float(opened),delta*3.8)
	_pose()
	if fraction==float(opened):set_physics_process(false)

func contains(p:Vector3)->bool:
	return absf(p.x)<width*.5 and p.z>.06 and p.z<depth and p.y>-.25 and p.y<(5.9 if loft else 2.9)

func at_door(p:Vector3)->bool:
	return absf(p.x-entry)<.87 and p.z> -1.66 and p.z<1.42 and absf(p.y)<1.15

func obstructed(p:Vector3,radius:float)->bool:
	return absf(p.x-entry)<half_clearance+.05+radius and p.z> -radius+.03 and p.z<half_clearance+.07+radius

# A single sloping contact over the tread noses avoids capsule snags.
func approach(run:float,ground:float):
	approach_length=run
	rise=clampf(.22-ground,.03,run*.96)
	var angle:=-atan2(rise,run)
	var normal:=Vector3.UP.rotated(Vector3.RIGHT,angle)
	var center:=Vector3(entry,.18-rise*.5,-run*.5)
	var ramp:=solid(center-normal*.055,Vector3(2.*half_clearance+.26,.11,Vector2(rise,run).length()))
	ramp.rotation.x=angle

var vented:=false
var sash:Node3D
var lifting:Tween

func add_window(frame:Transform3D,mesh:Mesh):
	sash=Node3D.new()
	add_child(sash)
	sash.transform=frame.translated_local(Vector3.UP*1.26)
	var pane:=MeshInstance3D.new()
	pane.mesh=mesh
	pane.position.y=-1.26
	sash.add_child(pane)

func set_window(value:bool,instant:=false):
	if not sash:return
	vented=value
	if lifting: lifting.kill()
	var angle:=1.19 if value else 0.
	if instant:sash.rotation.x=angle
	else:
		lifting=create_tween()
		lifting.tween_property(sash,"rotation:x",angle,.38)
