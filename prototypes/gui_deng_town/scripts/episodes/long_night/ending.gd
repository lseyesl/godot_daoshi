extends Node3D
## A return to the same road. No control lock and no new quest prerequisite.
var t
var echo
var age:=-1.
var beat:=-1
var lines=[]
var inscription

func bind(town):
	t=town
	inscription=Label3D.new()
	inscription.font=preload("res://assets/type/traveller.otf")
	inscription.font_size=66
	inscription.outline_size=6
	inscription.pixel_size=.0024
	inscription.modulate=Color("f3cb8a")
	inscription.text="沈 照\n沈 照"
	inscription.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	add_child(inscription)
	inscription.position=t.inner.EAST+Vector3.UP*.77
	inscription.hide()

func finish(imprint):
	if not t.state.permanent.has_all(t.witnesses.IDS) or imprint not in ["names","words"]:return
	if t.state.permanent.get("keeper","")==imprint:return
	t.state.permanent.keeper=imprint
	t.last_page="keeper"
	lines=["信背四个名字都淡了。还有第五个。" if imprint=="names" else "口供末尾有一句，灯是我重新挂的。",
		"十七年前，我把他们引上了断桥。叫到沈照时，我也应了。",
		"他们能走。我得留在这里，等下一个我来接灯。"]
	echo=preload("res://addons/character_system/visual.gd").new()
	echo.profile=t.player.model.profile
	add_child(echo)
	echo.position=t.player.spawn+Vector3(.55,.03,-4.2)
	echo.rotation.y=PI
	var ground=t.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(echo.position+Vector3.UP*2.,echo.position-Vector3.UP*3.,1))
	if ground:echo.position.y=ground.position.y
	t.soundscape.play_prop(echo.position,t.AUDIO.LETTER,-4.)
	age=0.
	t.score.cue("end_"+imprint,14.)
	beat=-1

func clear():
	if is_instance_valid(echo):echo.queue_free()
	t.captions.clear("ending")
	age=-1.

func advance(delta):
	inscription.visible=t.inner.armed and t.clock.is_night() and t.state.permanent.get("bow",false) and t.player.global_position.distance_to(t.inner.EAST)<4.
	if age<0. or t.book.visible:return
	age+=delta
	t.quiet_left=4.
	if echo.visible and (age>8. or t.player.global_position.distance_to(echo.position)<1.65):
		echo.hide()
		t.soundscape.play_prop(echo.position,t.AUDIO.LETTER,-7.)
	var next=int(age/4.5)
	if next>=lines.size():
		clear()
		t.score.cue("ending")
	elif next!=beat:
		beat=next
		t.captions.show("ending",lines[beat],58)

func page():
	var names=t.state.permanent.keeper=="names"
	return {"id":"keeper","title":"接灯人","source":"山口  /  信背拓印","body":("四人都已应声。\n第五个名字是沈照。" if names else "口供最末是我的手印。\n桥灯是我重新挂起的。")+"\n十七年前，断桥上也有我。\n我替亡者应声，也应了自己。","remark":"他们可以走。\n我会永远留在归灯镇。"}
