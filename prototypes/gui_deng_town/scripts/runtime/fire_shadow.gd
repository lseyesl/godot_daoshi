extends RefCounted
## Independent echo. Never move a quest actor. Only traverse a clear, grounded segment.
var actor
var retry:=0.
var hidden:=0.

func clear():
	if actor:actor.hide()
	retry=0.
	hidden=0.

func cast(p:CharacterBody3D,a:Vector3,b:Vector3)->Dictionary:
	var ray=PhysicsRayQueryParameters3D.create(a,b,1,[p.get_rid()])
	return p.get_world_3d().direct_space_state.intersect_ray(ray)

func clear_path(p,a:Vector3,b:Vector3)->bool:
	for y in [.45,1.38]:
		if not cast(p,a+Vector3.UP*y,b+Vector3.UP*y).is_empty():return false
	return true

func ground(p,at:Vector3):
	var hit=cast(p,at+Vector3.UP*.55,at-Vector3.UP*.75)
	if hit.is_empty() or hit.normal.y<.68:return null
	return hit.position

func spawn(town,at:Vector3):
	if not actor:
		actor=preload("res://scripts/apparition.gd").new()
		actor.name="AshReflection"
		actor.set_meta("story_dynamic",true)
		actor.hem_erosion=.42
		actor.position=town.to_local(at)
		var figure=Node3D.new()
		figure.name="Figure"
		actor.add_child(figure)
		var visual=preload("res://addons/character_system/visual.gd").new()
		visual.name="Model"
		visual.profile=town.innkeeper.visual.profile
		figure.add_child(visual)
		town.add_child(actor)
		actor.apply_visibility(true)
	actor.global_position=at
	actor.show()
	hidden=0.

func advance(town,hunt:bool,dt:float)->bool:
	var p=town.player
	var target:Vector3=p.global_position
	if not actor or not actor.visible:
		retry-=dt
		if retry>0.:return false
		retry=.65
		var behind=Vector3.BACK.rotated(Vector3.UP,p.orbit_yaw)
		for angle in [.0,1.1,-1.1,PI]:
			var at=ground(p,target+behind.rotated(Vector3.UP,angle)*4.)
			if at!=null and clear_path(p,target,at):
				spawn(town,at)
				break
		if not actor or not actor.visible:return false
	var pos:Vector3=actor.global_position
	var gap=target-pos
	var distance=gap.length()
	if distance>13. or not clear_path(p,pos,target):
		hidden+=dt
		if hidden>.85:
			actor.hide()
			retry=3.
		return false
	hidden=0.
	if distance>.1:actor.rotation.y=atan2(gap.x,gap.z)
	if distance>(.82 if hunt else 3.15):
		var to=ground(p,pos.move_toward(target,dt*(1.15 if hunt else .85)))
		if to==null or absf(to.y-pos.y)>.31:
			actor.hide()
			retry=3.
			return false
		actor.global_position=to
		for pigment in actor.pigments:pigment.set_shader_parameter("stage_floor",to.y)
	return hunt and distance<1.25
