extends SceneTree
func _initialize():call_deferred("run")
func box(pos,size):
	var wall=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	wall.add_child(shape)
	root.add_child(wall)
	wall.position=pos
	return wall
func run():
	var c=preload("res://addons/xr_system/comfort.gd").new()
	assert(c.turn(.8)<0 and c.turn(.9)==0 and c.turn(0)==0 and c.turn(-1)>0)
	var player=CharacterBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.height=1.6
	shape.shape.radius=.26
	shape.position.y=.8
	player.add_child(shape)
	root.add_child(player)
	var floor_node=box(Vector3(0,-.5,0),Vector3(4,1,10))
	for i in 3:await physics_frame
	var aim=Transform3D.IDENTITY
	assert(c.destination(player,shape,aim).z< -3.)
	var wall=box(Vector3(0,1,-1),Vector3(4,2,.04))
	await physics_frame
	assert(not c.destination(player,shape,aim).is_finite())
	wall.free()
	floor_node.free()
	await physics_frame
	assert(not c.destination(player,shape,aim).is_finite())
	player.free()
	print("PASS snap latch, open path, thin wall, drop")
	quit()
