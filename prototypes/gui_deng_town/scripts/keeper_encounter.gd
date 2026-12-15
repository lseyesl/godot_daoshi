extends RefCounted
## Owns the keeper's position only between the drum and the bridge ritual.
var home:Transform3D
var path:=PackedVector3Array()
var elapsed:=0.
var active:=false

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
	elapsed=0.

func finish(town):
	if not active:return
	var k=town.innkeeper
	k.global_transform=home
	k.visual.stop_action()
	k.apply_visibility(k.night_active)
	active=false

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
	var target:=path[0]
	var offset:Vector3=target-k.global_position
	k.rotation.y=lerp_angle(k.rotation.y,atan2(offset.x,offset.z),minf(1.,delta*6.))
	k.global_position=k.global_position.move_toward(target,delta*1.18)
	if k.global_position.is_equal_approx(target):
		path.remove_at(0)
		if path.is_empty():finish(town)
