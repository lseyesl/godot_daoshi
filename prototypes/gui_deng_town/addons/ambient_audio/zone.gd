@tool
extends Node3D
## Direct child of AmbientMixer. Room bounds are in local metres.
enum Kind { ROOM, OUTDOOR, INDOOR, POINT, EVENT }
@export var kind: Kind = Kind.ROOM:
	set(value):
		kind = value
		_preview()
@export var room_size := Vector3(6,3,5):
	set(value):
		room_size = value.abs().max(Vector3.ONE*.01)
		_preview()
@export_range(.01,8.,.01) var feather := .65
@export_range(.1,200.,.1) var radius := 12.:
	set(value):
		radius = maxf(.1,value)
		_preview()
@export_range(.1,40.,.1) var unit_size := 3.
@export var day_stream: AudioStream
@export var night_stream: AudioStream
@export_range(-80.,6.) var day_db := -18.
@export_range(-80.,6.) var night_db := -18.
@export_range(0.,60.) var indoor_loss := 14.
@export_range(0.,120.) var start_offset := 0.
@export var preview_bounds := true:
	set(value):
		preview_bounds = value
		_preview()

var voices: Array[Node] = []
var _guide: MeshInstance3D

func _ready() -> void:
	_preview()

func _preview() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if not _guide:
		_guide = MeshInstance3D.new()
		add_child(_guide,false,Node.INTERNAL_MODE_BACK)
		_guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guide.visible = preview_bounds and kind in [Kind.ROOM,Kind.POINT,Kind.EVENT]
	if not _guide.visible:
		return
	var lines := ImmediateMesh.new()
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color("69dcc6") if kind==Kind.ROOM else Color("efa55d")
	lines.surface_begin(Mesh.PRIMITIVE_LINES,ink)
	var bounds := AABB(-room_size*.5,room_size)
	for axis in 3:
		if kind==Kind.ROOM:
			for i in 8:
				if (i & (1<<axis)) == 0:
					lines.surface_add_vertex(bounds.get_endpoint(i))
					lines.surface_add_vertex(bounds.get_endpoint(i | (1<<axis)))
		else:
			for i in 32:
				for j in [i,i+1]:
					var point := Vector3.ZERO
					point[axis] = radius*cos(j*TAU/32.)
					point[(axis+1)%3] = radius*sin(j*TAU/32.)
					lines.surface_add_vertex(point)
	lines.surface_end()
	_guide.mesh = lines

func weight(at: Vector3) -> float:
	if kind==Kind.ROOM:
		var d := to_local(at).abs()-room_size*.5
		return 1.-smoothstep(-feather,feather,maxf(d.x,maxf(d.y,d.z)))
	if kind in [Kind.POINT,Kind.EVENT]:
		return 1.-smoothstep(.78*radius,radius,global_position.distance_to(at))
	return 1.

func rebuild() -> void:
	for voice in voices:
		voice.stop()
		voice.free()
	voices.clear()
	if kind==Kind.ROOM or Engine.is_editor_hint():
		return
	for clip in [day_stream,night_stream]:
		var voice
		if kind in [Kind.POINT,Kind.EVENT]:
			voice = AudioStreamPlayer3D.new()
			voice.unit_size = unit_size
			voice.max_distance = radius
		else:
			voice = AudioStreamPlayer.new()
		if clip and not (kind!=Kind.EVENT and day_stream==night_stream and voices.size()==1):
			var local: AudioStream = clip.duplicate()
			var looping := kind!=Kind.EVENT
			if local is AudioStreamWAV:
				local.loop_mode = AudioStreamWAV.LOOP_FORWARD if looping else AudioStreamWAV.LOOP_DISABLED
				local.loop_end = roundi(local.get_length()*local.mix_rate)
			elif local is AudioStreamOggVorbis or local is AudioStreamMP3:
				local.loop = looping
			voice.stream = local
		voice.volume_db = -80.
		add_child(voice,false,Node.INTERNAL_MODE_BACK)
		voices.append(voice)

func mix_loop(amount: float, daylight: float, shelter: float, blend: float) -> void:
	for i in voices.size():
		var voice = voices[i]
		if not voice.stream:
			continue
		var gain := db_to_linear(day_db if i==0 else night_db)*amount
		if day_stream==night_stream:
			gain = db_to_linear(lerpf(night_db,day_db,daylight))*amount
		else:
			gain *= sqrt(daylight if i==0 else 1.-daylight)
		if kind!=Kind.INDOOR:
			gain *= db_to_linear(-indoor_loss*shelter)
		voice.volume_linear = lerpf(voice.volume_linear,gain,blend)
		if gain>.0001 and not voice.playing:
			voice.play(fposmod(start_offset,maxf(.001,voice.stream.get_length())))
		elif gain<=.0001 and voice.volume_linear<.0002:
			voice.stop()

func _exit_tree() -> void:
	for voice in voices:
		voice.stop()
