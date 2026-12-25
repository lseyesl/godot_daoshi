extends RefCounted
## Optional encounter. Only the returned passenger slip survives a cycle.
const Audio=preload("res://scripts/town_audio.gd")
var boat
var tree
var knock
var token:MeshInstance3D
var heard:=false
var nearby:=false
var answering:=false
var phase:=0.
var repeat:=0.

func bind(t):
	boat=t.get_node_or_null("Valley/NorthLake/Sampan")
	tree=t.get_node_or_null("Valley/NorthLake/LoneTree")
	if not boat or not tree:return
	knock=Audio.emitter(t,"WetOar",boat.get_parent().to_global(boat.PIER+Vector3(2,0,-3)),28.,10.)
	knock.stream=preload("res://assets/foley/ferry-worker.ogg")
	knock.pitch_scale=.73
	token=MeshInstance3D.new()
	token.mesh=BoxMesh.new()
	token.mesh.size=Vector3(.18,.39,.025)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("d4bb7b")
	mat.emission_enabled=true
	mat.emission=Color("aec9a2")
	token.material_override=mat
	token.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	token.hide()
	t.add_child(token)
	for i in 2:
		var mark=MeshInstance3D.new()
		mark.mesh=BoxMesh.new()
		mark.mesh.size=Vector3(.024,.21,.03)
		mark.position.x=.032 if i else -.032
		var ink=StandardMaterial3D.new()
		ink.albedo_color=Color("83261a")
		mark.material_override=ink
		token.add_child(mark)

func reset():
	nearby=false
	heard=false
	answering=false
	repeat=0.
	if token:
		token.hide()
		knock.stop()

func at_pier(t):
	return boat and t.player.global_position.distance_to(boat.get_parent().to_global(boat.PIER))<6.

func close(t):
	return tree and t.player.vessel==boat and boat.global_position.distance_to(tree.global_position)<11.

func listens(t):
	return tree and (at_pier(t) or t.player.vessel==boat) and not t.state.run.has("wet_slip") and not t.state.memory.has("passengers")

func can_cast(t):
	return heard and close(t) and absf(boat.speed)<.45 and listens(t)

func reveal(t):
	t.state.run.wet_slip=true
	t.score.cue("lake_slip")
	knock.global_position=t.player.global_position+Vector3.BACK
	knock.play()
	repeat=.83

func hint(t):
	if not tree:return ""
	if t.state.run.has("wet_slip") and t.player.vessel:return "湿船票 · 返埠系缆后再看"
	if not t.clock.is_night() or not listens(t):return ""
	if t.survival.skills.timers[1]>0.:return "符力未散，水下无声"
	if not heard:return "水下叩船 · A 摇铃听音" if t.player.xr else "水下叩船 · B 摇铃听音"
	if not close(t):return "回响在孤树下 · 乘船靠近"
	if t.survival.fires.count<=1:return "只余一火 · 复火后再试"
	if absf(boat.speed)>=.45:return "松桨，等船停稳再画符"
	return ("B" if t.player.xr else "按左杆" if t.using_gamepad else "C")+" 画镇魂符 · 耗一火"

func advance(t,a,dt):
	if not token:return
	phase+=dt
	var aboard=t.player.vessel==boat
	if heard and close(t) and a.notice_time>0. and a.notice.contains("孤树下有桨声"):
		a.notice_time=0.
		a.notice=""
	var pier=at_pier(t)
	var carrying=t.state.run.has("wet_slip")
	if carrying and pier and not aboard:
		t.state.run.erase("wet_slip")
		t.state.memory.passengers=true
		t.score.cue("lake_home")
		a.say("船票浮出一行字　去时一人，回来两人。已记入手记")
		a.notice_time=5.
		carrying=false
	if repeat>0.:
		repeat-=dt
		if repeat<=0.:knock.play()
	var here=pier or aboard
	if here and not nearby and t.clock.is_night() and a.available(t):
		knock.global_position=boat.get_parent().to_global(boat.PIER+Vector3(2,0,-3))
		knock.play()
		if t.state.memory.has("passengers"):
			a.say("空船尾，又响了两声。")
			repeat=.83
	if not here:heard=false
	nearby=here and t.clock.is_night()
	token.visible=aboard and (carrying or (heard and t.clock.is_night()))
	if token.visible:
		token.global_position=boat.to_global(Vector3(.62,1.36,.51)) if carrying else tree.global_position+tree.global_position.direction_to(boat.global_position)*3.5+Vector3.UP*1.45
		token.position.y+=.05*sin(phase*3.)
		token.rotation.y=boat.rotation.y+.16*sin(phase)
