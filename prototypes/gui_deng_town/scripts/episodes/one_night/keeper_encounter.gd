extends RefCounted
## Owns the keeper's position only between the drum and the bridge ritual.
const WALK_SPEED := 1.18
const CHASE_SPEED := 2.45

func move_pose(visual, action:String, blend:float, speed:float):
	var pace:float = visual.pace(action, 0., 0.)
	visual.play_action(action, blend, speed / pace if pace > 0. else 1.)

var home:Transform3D
var path:=PackedVector3Array()
var elapsed:=0.
var active:=false
var chasing:=false
var pursuit:=0.
var paper:MeshInstance3D
var hidden:=0.
var windup:=0.
var retreat:=-1.

func begin(town):
	var k=town.innkeeper
	home=k.global_transform
	var room=town.regions.inn.anchor
	path=PackedVector3Array()
	for local in [Vector3(1.35,.105,0),Vector3(2.36,.105,0),Vector3(3.68,.1,0),Vector3(3.68,.1,-3.5)]:
		path.append(room.to_global(local))
	path.append(home.origin+Vector3(-1.65,.11,9.62))
	path.append(home.origin+Vector3(-4.65,.11,9.52))
	path.append(home.origin+Vector3(-6.55,.11,7.52))
	path.append(home.origin+Vector3(-4.55,.11,4.52))
	path.append(home.origin)
	k.global_position=path[0]
	path.remove_at(0)
	k.rotation.y=PI*.5
	k.figure.rotation.y=0.
	k.started=true
	k.apply_visibility(false)
	active=true
	chasing=false
	pursuit=0.
	hidden=0.
	windup=0.
	retreat=-1.
	elapsed=0.

func finish(town):
	if not active:return
	var k=town.innkeeper
	if is_instance_valid(paper):
		paper.queue_free()
		paper=null
	k.visual.reach_hand("left",Vector3.ZERO,0.)
	town.captions.clear("danger")
	k.global_transform=home
	k.figure.transform=k.initial_transform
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
		move_pose(k.visual,"walk",.15,WALK_SPEED)
	elapsed+=delta
	k.set_manifestation(smoothstep(0.,1.15,elapsed))
	if retreat>=0.:
		retreat-=delta
		k.set_manifestation(smoothstep(0.,.85,retreat))
		if is_instance_valid(paper):paper.visible=retreat>.55
		if retreat<=0.:finish(town)
		return
	if not chasing and town.exchange.active and town.exchange.elapsed>0. and town.exchange.elapsed<5.3 and watching(town) and clear_path(town):
		chasing=true
		town.captions.show("danger",town.chapter.dusk_dialogue[0].event,55)
		k.play_arrival()
	if chasing:
		pursue(town,delta)
		return
	var target:=path[0]
	var offset:Vector3=target-k.global_position
	k.rotation.y=lerp_angle(k.rotation.y,atan2(offset.x,offset.z),minf(1.,delta*6.))
	k.global_position=k.global_position.move_toward(target,delta*WALK_SPEED)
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
	if offset.length()>1.051:
		move_pose(k.visual,"run",.1,CHASE_SPEED)
		k.global_position+=offset.normalized()*minf(offset.length()-1.05,delta*CHASE_SPEED)
	else:
		k.visual.play_action("idle",0.)

func can_seal(town) -> bool:
	return chasing and retreat<0. and town.player.global_position.distance_to(town.innkeeper.global_position)<2.25 and clear_path(town) and watching(town)

func seal(town):
	if not can_seal(town):return false
	var k=town.innkeeper
	var prop=town.exploration.bridge
	paper=prop.piece(k,Vector3(0,1.165,.17),Vector3(.105,.335,.008),Color("ffca54"))
	for i in 5:
		var bar=prop.piece(paper,Vector3(0,.12-.048*i,.006),Vector3(.082-.009*i,.012,.004),Color("a52512"))
		bar.rotation.z=.52 if i%2 else -.52
	prop.piece(paper,Vector3(0,-.025,.006),Vector3(.012,.26,.004),Color("942114"))
	town.soundscape.play_prop(k.global_position,preload("res://assets/sfx/foley_seal.ogg"),-3.)
	withdraw(town,"符纸贴住了他的衣襟。快走。",2.6)
	return true

func withdraw(town,line:String,delay:float):
	town.captions.show("danger",line,62)
	retreat=delay
	town.score.cue("inn_seal" if paper else ("inn_hide" if hidden>=1.15 else "inn_escape"))
	chasing=false
	town.innkeeper.visual.play_action("idle")

func pursue(town,delta:float):
	var k=town.innkeeper
	var p=town.player
	pursuit+=delta
	if pursuit>2.:town.captions.clear("danger")
	var distance:float=p.global_position.distance_to(k.global_position)
	if not clear_path(town) or distance>16.:
		hidden+=delta
		k.visual.play_action("idle",0.)
		if hidden>=1.15:withdraw(town,"脚步声停了。",.85)
	elif pursuit>=12.:
		withdraw(town,"他松开了手。",1.)
	else:
		hidden=0.
		approach(town,delta)
		if distance<1.45:
			if windup==0.:
				town.soundscape.play_prop(k.global_position,town.PLAYER.STEPS.stone[0],-1.)
			windup+=delta
			k.visual.reach_hand("left",p.global_position+Vector3.UP*1.35,smoothstep(.12,.75,windup))
			if windup>=1.65:
				town.retry_dusk()
			return
	if windup>0.:
		k.visual.reach_hand("left",Vector3.ZERO,0.)
		windup=0.
