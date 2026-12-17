extends SceneTree
const Event=preload("event.gd")
const Sight=preload("sight.gd")
var beats=[]
func _initialize():run.call_deferred()
func run():
	var e=Event.new()
	e.first_steps=1
	e.next_steps=1
	e.retry=0.
	var scene=PackedScene.new()
	assert(scene.pack(e)==OK)
	e.free()
	var path="user://horror-test.tscn"
	assert(ResourceSaver.save(scene,path)==OK)
	e=load(path).instantiate()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	root.add_child(e)
	assert(e.first_steps==1)
	e.cue.connect(func(b):beats.append(b))
	e.finished.connect(func(v):beats.append(v))
	for j in 2:
		e.advance(.1,true,true,1.,true,true)
		e.advance(.5,true,true,0.,true,false)
		assert(e.quiet<e.delay)
		e.advance(.1,true,true,1.,true,false)
		e.advance(.65,true,true,0.,true,false)
	for i in 2:
		e.advance(.2,true,true,0.,true,false,true,true)
		assert(e.phase in [Event.Phase.WAIT_REAR,Event.Phase.WAIT_FRONT])
		e.advance(.2,true,true,0.,true,false)
		e.advance(.3,true,true,0.,true,false,true,true)
		e.advance(.2,true,true,0.,true,false)
	assert(beats==[&"extra",&"near",&"rear",&"noticed",&"vanish",&"front",&"confronted",true])
	e.advance(.1,true,true,1.,true,true)
	e.advance(.7,true,true,0.,true,false)
	e.advance(.1,false,true,0.,true,false)
	assert(not e.active())
	var cam=Camera3D.new()
	root.add_child(cam)
	var wall=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(5,5,.5)
	wall.add_child(shape)
	root.add_child(wall)
	wall.position=Vector3(0,0,-2)
	for i in 3:await physics_frame
	var p=Vector3(0,0,-5)
	assert(not Sight.visible(cam,p))
	assert(Sight.visible(cam,p,1,[wall.get_rid()]))
	assert(not Sight.visible(cam,-p))
	print("PASS horror standalone")
	quit()
