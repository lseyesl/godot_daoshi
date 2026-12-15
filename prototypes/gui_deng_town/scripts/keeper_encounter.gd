extends RefCounted
## Owns the keeper's position only between the drum and the bridge ritual.
var home:Transform3D
var path:=PackedVector3Array()
var elapsed:=0.
var active:=false
var chasing:=false
var pursuit:=0.

func begin(town):
	var k=town.innkeeper
	home=k.global_transform
	var room=town.regions.inn.anchor
	path=PackedVector3Array()
	for local in [Vector3(1.35,.105,0),Vector3(2.36,.105,0),Vector3(3.68,.1,0),Vector3(3.68,.1,-3.5)]:
		path.append(room.to_global(local))
	path.append(home.origin+Vector3(-.4,.11,4.52))
	path.append(home.origin)
	k.global_position=path[0]
	path.remove_at(0)
	k.rotation.y=PI*.5
	k.started=true
	k.apply_visibility(false)
	active=true
	chasing=false
	pursuit=0.
	elapsed=0.

func finish(town):
	if not active:return
	var k=town.innkeeper
	k.global_transform=home
	k.visual.stop_action()
	k.apply_visibility(k.night_active)
	active=false
	chasing=false

func advance(town,delta:float):
	if not active:return
	var k=town.innkeeper
	if not k.night_active:
		finish(town)
		return
	if town.clock.cue_remaining>0.:return
	if elapsed==0.:
		k.apply_visibility(true)
		k.visual.play_action("walk",.15,.72)
	elapsed+=delta
	k.set_manifestation(smoothstep(0.,1.15,elapsed))
	if not chasing and elapsed>=6.65 and elapsed<12. and watching(town) and clear_path(town):
		chasing=true
		k.play_arrival()
	if chasing:
		pursuit+=delta
		if pursuit>=9.:
			finish(town)
		elif clear_path(town):
			approach(town,delta)
		else:
			k.visual.play_action("idle")
		return
	var target:=path[0]
	var offset:Vector3=target-k.global_position
	k.rotation.y=lerp_angle(k.rotation.y,atan2(offset.x,offset.z),minf(1.,delta*6.))
	k.global_position=k.global_position.move_toward(target,delta*1.18)
	if k.global_position.is_equal_approx(target):
		path.remove_at(0)
		if path.is_empty():finish(town)

func clear_path(town) -> bool:
	var k=town.innkeeper
	var p=town.player
	if absf(k.global_position.y-p.global_position.y)>1.2:return false
	var space=k.get_world_3d().direct_space_state
	for height in [.42,1.24]:
		var lift:Vector3=Vector3.UP*height
		var ray:=PhysicsRayQueryParameters3D.create(k.global_position+lift,p.global_position+lift,1)
		if not space.intersect_ray(ray).is_empty():return false
	return true

func watching(town) -> bool:
	var camera=town.player.camera
	var head:Vector3=town.innkeeper.global_position+Vector3.UP*1.5
	if not camera.is_position_in_frustum(head):return false
	var ray:=PhysicsRayQueryParameters3D.create(camera.global_position,head,1)
	return -camera.global_basis.z.dot(camera.global_position.direction_to(head))>.85 and camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func approach(town,delta:float):
	var k=town.innkeeper
	var offset:Vector3=town.player.global_position-k.global_position
	offset.y=0
	k.rotation.y=lerp_angle(k.rotation.y,atan2(offset.x,offset.z),minf(1.,delta*8.))
	if offset.length()>1.05:
		k.visual.play_action("walk",.1,1.32)
		k.global_position+=offset.normalized()*minf(offset.length()-1.05,delta*2.45)
	else:
		k.visual.play_action("idle")
