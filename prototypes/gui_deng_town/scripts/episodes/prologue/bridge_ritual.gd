extends RefCounted
## Hanging the lamp, releasing the keeper and taking the token are separate actions.
enum Stage { READY, BRIDGE, HILL, RELEASED, TAKEN }
var stage := Stage.READY
var hill := false
var elapsed := 0.
var timeline:=preload("res://addons/story_runtime/sequence.gd").new()
var drop_time:=-1.
var visited := false
var direction: Node3D
var beam: SpotLight3D
var token := Node3D.new()
var seal := Node3D.new()
var bell: AudioStreamPlayer3D
var tones: Array[AudioStream] = []
var swivel:AudioStreamPlayer3D
var prints: Array[MeshInstance3D] = []
var steps := 0
var caption := ""
var cord: MeshInstance3D
var drop:Vector3
const AUDIO := preload("res://scripts/town_audio.gd")

func active() -> bool:
	return stage==Stage.BRIDGE or stage==Stage.HILL

func released() -> bool:
	return stage>=Stage.RELEASED

func tone(muted: bool) -> AudioStreamWAV:
	# Separate handbell partials, with a short decay for a caught clapper.
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 24000
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var data := PackedByteArray()
	var frames := 13200 if muted else 64800
	data.resize(frames*2)
	for i in frames:
		var t := float(i)/stream.mix_rate
		var wave := sin(TAU*926.*t)+.5*sin(TAU*1423.*t)+.27*sin(TAU*2490.*t)
		var envelope := smoothstep(0.,.003,t)*exp(-t*(16. if muted else 2.25))
		data.encode_s16(i*2,roundi(15000.*wave*envelope))
	stream.data = data
	return stream

func lettering(parent: Node3D, text: String, size: float, color: Color) -> void:
	var ink := Label3D.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Noto Serif CJK SC","Microsoft YaHei","PingFang SC"])
	font.fallbacks=[preload("res://assets/type/traveller.otf")]
	ink.font = font
	ink.text = text
	ink.font_size = 64
	ink.pixel_size = size/64.
	ink.outline_size = 0
	ink.modulate = color
	ink.position.z = .019
	parent.add_child(ink)

func setup(town, bridge) -> void:
	drop = town.anchors.point("bridge.hook",Vector3(-.44,-2.52,.48))
	bell = AUDIO.emitter(town,"Handbell",bridge.ORIGIN+Vector3.UP*1.35,16.,4.)
	bell.volume_db = -7.
	tones = [tone(true),preload("res://assets/sfx/signal_ritual.ogg")]
	swivel=AUDIO.emitter(town,"LampTurn",bell.position,8.,2.)
	swivel.stream=preload("res://assets/sfx/foley_turn.ogg")
	swivel.volume_db=-13.
	town.add_child(token)
	token.name = "FerryToken"
	bridge.piece(token,Vector3.ZERO,Vector3(.22,.35,.033),Color("995326"))
	bridge.piece(token,Vector3(0,.152,0),Vector3(.23,.036,.035),Color("dda051"))
	lettering(token,"渡",.16,Color("ffdf96"))
	var light = town.point_light(Vector3.ZERO,Color("ffd181"),1.35,1.6)
	light.reparent(token,false)
	light.position = Vector3(0,.24,.11)
	token.rotation = Vector3(-1.29,-.38,0)
	token.hide()
	town.add_child(seal)
	seal.name = "CheckedOutLedger"
	seal.global_position = town.item_nodes.ledger.global_position+Vector3.UP*.05
	seal.rotation = Vector3(-PI/2.,-.1,0)
	bridge.piece(seal,Vector3.ZERO,Vector3(.49,.33,.022),Color("d4b478"))
	lettering(seal,"退房",.14,Color("ae2118"))
	seal.hide()
	for i in bridge.BEATS.size():
		var mark := MeshInstance3D.new()
		mark.mesh = bridge.sole(1. if i%2 else -1.)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bridge.span.add_child(mark)
		mark.position = Vector3(-.14-i*.54,.04,-1.27-.037*i+(.13 if i%2 else -.13))
		mark.rotation.y = PI-.065
		mark.hide()
		prints.append(mark)

func mount(town, bridge) -> void:
	cord = bridge.piece(town.hanging_lantern,Vector3.ZERO,Vector3(.019,.019,1.),Color("a53921"))
	cord.hide()
	direction = Node3D.new()
	town.hanging_lantern.add_child(direction)
	# The dark backing rotates with the beam, leaving the opposite face open.
	bridge.piece(direction,Vector3(-.185,-.09,0),Vector3(.018,.32,.35),Color("281c17"))
	bridge.piece(direction,Vector3(-.193,-.32,0),Vector3(.023,.19,.06),Color("9a3725"))
	beam = SpotLight3D.new()
	direction.add_child(beam)
	beam.position = Vector3(.22,-.12,0)
	beam.rotation_degrees = Vector3(-29,-90,0)
	beam.spot_angle = 26.
	beam.spot_range = 7.
	beam.light_color = Color("ffbd68")
	beam.light_energy = 4.5
	town.hook_light.light_energy = 2.15

func grip(town, weight: float) -> void:
	var visual = town.innkeeper.visual
	var hook: Vector3 = town.anchors.point("bridge.hook")
	if not visual or not visual.reach_hand("left",hook,weight) or visual.socket_index("left_hand")<0:
		cord.hide()
		return
	var start: Vector3 = town.lantern_prop.point("cord",Vector3(-.09,-.32,0))
	var palm: Vector3 = visual.socket_transform("left_hand").origin
	var end := start.lerp(palm,smoothstep(0.,.55,weight))
	cord.visible = start.distance_to(end)>.01
	if cord.visible:
		cord.global_transform = Transform3D(Basis.looking_at(end-start,Vector3.UP).scaled_local(Vector3(1,1,start.distance_to(end))),(start+end)*.5)

func turn(toward_hill: bool,audible:=false) -> void:
	if stage!=Stage.READY or not is_instance_valid(direction):
		return
	if audible and hill!=toward_hill:swivel.play()
	hill = toward_hill
	direction.rotation.y = -PI+.32 if hill else -.32

func available(town) -> bool:
	return town.quest.can_start("release",town.facts()) and stage==Stage.READY and town.clock.is_night() and town.echo_time<0. and town.clock.cue_remaining<=0. and town.court_echo.elapsed<0. and town.exploration.cooldown<=0. and town.inner.age<0. and town.exploration.active_ghost==null

func ring(town) -> void:
	if not available(town) or town.choose_target()!="ring":
		return
	if not timeline.start(town.cues.tracks["hill" if hill else "bridge"]):return
	drop_time=-1.
	stage = Stage.HILL if hill else Stage.BRIDGE
	elapsed = 0.
	steps = 0
	town.exploration.bridge.spent = false
	bell.stream = tones[int(hill)]
	bell.play()
	if hill:
		say(town,town.cues.line("hill"))

func say(town, text: String) -> void:
	caption = text
	town.captions.show("rite",text,40)

func collect(town) -> void:
	if stage!=Stage.RELEASED or not town.quest.can_start("token",town.facts()) or town.choose_target()!="token":
		return
	stage = Stage.TAKEN
	token.hide()
	town.soundscape.play_prop(drop,preload("res://assets/sfx/foley_token.ogg"),-8.)
	town.score.cue("bridge_token")
	town.refresh_journal()

func stop(town) -> void:
	if not active():
		return
	town.exploration.bridge.clear(town)
	bell.stop()
	for mark in prints:
		mark.hide()
	grip(town,0.)
	town.innkeeper.figure.transform = town.innkeeper.initial_transform
	town.innkeeper.apply_visibility(town.innkeeper.night_active)
	town.hanging_lantern.rotation.z = 0.
	beam.light_energy = 4.5
	token.hide()
	timeline.cancel()
	town.captions.clear("rite")
	stage = Stage.READY
	steps = 0
	elapsed = 0.

func reset(town) -> void:
	stop(town)
	stage = Stage.READY
	steps = 0
	hill = false
	direction = null
	beam = null
	cord = null
	visited = false
	seal.hide()
	token.hide()
	bell.stop()

func advance(town, delta: float) -> void:
	var bridge = town.exploration.bridge
	if stage==Stage.TAKEN and not visited:
		var ferry = town.actors.actor("FerryWorker")
		if town.player.global_position.distance_to(ferry.global_position)<4.:
			visited = true
			town.refresh_journal()
	if not active():
		return
	if not town.clock.is_night() or town.player.global_position.distance_to(bridge.ORIGIN)>8.:
		stop(town)
		return
	if timeline.paused:return
	var due:=timeline.advance(delta)
	elapsed=timeline.elapsed
	var keeper = town.innkeeper
	if stage==Stage.BRIDGE:
		bridge.advance(town,delta,true)
		var pull := smoothstep(.05,.65,elapsed)*(1.-smoothstep(1.,2.,elapsed))
		town.hanging_lantern.rotation.z = -.22*pull
		beam.light_energy = town.hook_light.light_energy*2.
		grip(town,pull)
		if "wrong" in due:
			say(town,town.cues.line("wrong"))
		if bridge.elapsed<0.:
			stop(town)
			town.score.cue("bridge_wrong")
		return
	while steps<prints.size() and elapsed>=bridge.BEATS[steps]:
		var mark := prints[steps]
		mark.show()
		bridge.step.global_position = mark.global_position
		bridge.step.pitch_scale = 1.
		bridge.step.volume_db = -8.-steps*.85
		town.cues.play(bridge.step,"stone",steps)
		steps += 1
	for i in steps:
		prints[i].transparency = smoothstep(3.7,5.8,elapsed)
	grip(town,smoothstep(0.,.35,elapsed)*(1.-smoothstep(.55,1.75,elapsed)))
	keeper.set_manifestation(1.-smoothstep(3.,5.55,elapsed))
	if "speak" in due:
		var version:String="" if town.passage.previous(town).is_empty() else town.inner.memory
		say(town,town.cues.line("keeper",version))
	if "drop" in due:drop_time=town.cues.tracks.hill[1].at
	if drop_time>=0.:
		token.show()
		token.global_position=town.hanging_lantern.global_position.lerp(drop,pow(clampf((elapsed-drop_time)/.85,0.,1.),2.))
	if "release" in due:
		token.global_position=drop
		stop(town)
		stage = Stage.RELEASED
		town.score.cue("bridge")
		keeper.set_night_active(false)
		token.show()
		seal.show()
		town.soundscape.play_prop(drop,AUDIO.LEDGER,-6.)
		town.refresh_journal()
