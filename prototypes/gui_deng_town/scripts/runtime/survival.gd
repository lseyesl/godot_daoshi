extends RefCounted
const Fires=preload("res://addons/player_survival/fires.gd")
const Keys=preload("res://addons/story_runtime/interaction.gd")
const Calls={"gate":"门外的脚步","tree":"槐上的纸响","ghost":"亡魂的召唤"}
var fires=Fires.new()
var refuge=preload("fire_refuge.gd").new()
var shadow=preload("fire_shadow.gd").new()
var fx=preload("fire_feedback.gd").new()
var message:=""
var remaining:=0.
var hint:=""
var released:=false

func bind(town):
	Keys.bind("answer_echo",KEY_F,JOY_BUTTON_Y)
	Keys.bind("burn_ward",KEY_G,JOY_BUTTON_DPAD_UP)
	refuge.bind(town)
	fx.bind(town.soundscape,town.player.model)
	fires.enabled=ProjectSettings.get_setting("guideng/survival/enabled",true)

func tell(text:String):
	message=text
	remaining=3.

func call_at(town)->String:
	var p=town.player
	var pos:Vector3=p.global_position
	if town.extra_step.ZONE.has_point(town.walk.to_local(pos)):
		return "gate"
	var tree:Vector3=town.walk.to_global(town.walk.TREE_BASE)
	if pos.distance_to(tree)<5. and shadow.clear_path(p,pos,tree.move_toward(pos,1.1)):
		return "tree"
	for ghost in town.apparitions.get_children()+[town.innkeeper]:
		if not ghost.night_active or not ghost.figure.is_visible_in_tree():continue
		var point:Vector3=ghost.figure.global_position
		if point.distance_to(pos)<5. and shadow.clear_path(p,pos,point):
			return "ghost"
	return ""

func blocked(town)->bool:
	return town.inner.age>=0. or town.inner.lowering>0. or town.field_guide.opened \
		or town.exploration.focus!="" or town.exploration.bridge.elapsed>=0. \
		or town.episodes.active_lot!=0 or town.dwellings.inside!=0 or town.echo_time>=0.

func advance(town,dt:float)->bool:
	hint=""
	if not fires.enabled:return false
	remaining=maxf(0.,remaining-dt)
	var night:bool=town.clock.is_night()
	var inside:bool=town.regions.inn.contains(town.player.global_position)
	var busy=blocked(town)
	var quiet=busy or town.discovery.line>0. or town.soundscape.prop.playing
	var down=Input.is_action_pressed("answer_echo")
	var key="Y" if town.using_gamepad else "F"
	var ward="十字键上" if town.using_gamepad else "G"
	if town.exploration.rite.released() and not released:
		released=true
		fires.cleanse()
	if not busy and (fires.count<3 or not fires.charm):
		var near=inside and refuge.near(town)
		var result=refuge.recover(fires,inside,near and Input.is_action_just_pressed("answer_echo"),Input.is_action_just_pressed("burn_ward"),dt)
		if result!="":tell(result)
		elif near:hint=key+" 上香 · 复火补符"
		elif inside and fires.count<3:hint="灯下歇息片刻可复火"
	else:refuge.rest=0.
	var active=night and not busy and not inside
	var source=call_at(town) if active and not quiet and fires.count>0 else ""
	if fires.answer(source,down,dt):
		fx.lost(fires.count,town.player.model.settings.interaction_height)
		tell(["三火已灭，快走！","右肩也凉了。它跟上来了。","左肩一冷。回客栈能复火。"][fires.count])
	var touching=false
	if active and fires.count<=1:
		touching=shadow.advance(town,fires.count==0,dt)
	else:shadow.clear()
	fx.advance(dt,fires.count,quiet or inside)
	if not busy:
		if remaining>0. and fires.held==0.:hint=message
		elif source!="":
			hint="按住 "+key+" 回应"+Calls[source]+" · "+("将灭最后一火，可能身亡" if fires.count==1 else "会熄一盏阳火")
			if fires.held>0.:hint+="  %.1f 秒  松开取消"%(Fires.HOLD-fires.held)
		if active and fires.count==0:
			hint="三火已灭 · "+("快跑，离它远些！" if touching else "离开身后的影子，奔向客栈")
		if active and fires.count<3 and fires.charm and fires.held==0.:hint+="  "+ward+" 燃符自救"
	return fires.danger(active,touching,dt)
