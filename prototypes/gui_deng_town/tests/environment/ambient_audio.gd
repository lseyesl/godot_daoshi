extends SceneTree

const Mixer := preload("res://addons/ambient_audio/mixer.gd")
const Zone := preload("res://addons/ambient_audio/zone.gd")
var errors := 0
var events := []

func _initialize():
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func run():
	var mix := Mixer.new()
	mix.automatic = false
	mix.first_delay = 1.
	mix.interval = Vector2(2.,2.)
	mix.rotation.y = .8
	mix.position = Vector3(14.,2.,-5.)
	var clip := AudioStreamWAV.new()
	var data := PackedByteArray()
	data.resize(44100)
	clip.data = data
	for id in [Zone.Kind.ROOM,Zone.Kind.OUTDOOR,Zone.Kind.INDOOR,Zone.Kind.POINT,Zone.Kind.EVENT,Zone.Kind.EVENT]:
		var zone := Zone.new()
		zone.kind = id
		zone.day_stream = clip if id!=Zone.Kind.EVENT else null
		zone.night_stream = clip.duplicate() if id==Zone.Kind.OUTDOOR else clip
		zone.radius = 8.
		mix.add_child(zone,true)
		zone.owner = mix
	root.add_child(mix)
	mix.event_played.connect(func(zone): events.append(zone.name))
	var room := mix.zones[0]
	var birds = mix.zones[1].voices[0]
	var insects = mix.zones[1].voices[1]
	var indoors = mix.zones[2].voices[0]
	var river = mix.zones[3].voices[0]
	check(is_equal_approx(room.weight(mix.to_global(Vector3(3,0,0))),.5),"rotated boundary")
	check(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED and birds.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,"source mutation")
	mix.advance(mix.to_global(Vector3(6,0,0)),1.,5.)
	check(mix.shelter==0. and birds.playing and not insects.playing and river.playing,"outside day")
	mix.advance(mix.position,1.,.1)
	check(birds.volume_db < -18. and birds.volume_db > -32. and indoors.playing,"door transition")
	mix.advance(mix.position,1.,5.)
	check(absf(birds.volume_db+32.)<.01 and events.is_empty(),"room loss and day event mask")
	mix.events_enabled = false
	mix.advance(mix.position,0.,.05)
	check(events.is_empty() and insects.playing,"reserved story slot must keep background sound")
	mix.events_enabled = true
	mix.advance(mix.position,0.,.2)
	check(birds.playing and insects.playing and events.size()==1,"crossfade and first event")
	mix.advance(mix.position,0.,1.)
	check(events.size()==1,"cooldown")
	mix.advance(mix.position,0.,1.1)
	check(events.size()==2 and events[0]!=events[1],"repeat guard")
	mix.advance(Vector3.ZERO,0.,5.)
	check(not river.playing and not indoors.playing and not birds.playing and insects.playing,"out of range")
	var sequence := events.duplicate()
	events.clear()
	for i in 3:
		mix.rebuild()
	mix.advance(mix.position,0.,1.)
	mix.advance(mix.position,0.,2.)
	check(sequence==events and room.get_child_count(true)==0 and mix.zones[1].get_child_count(true)==2,"seed or rebuild")
	mix.stop_all()
	var packed := PackedScene.new()
	check(packed.pack(mix)==OK and ResourceSaver.save(packed,"user://ambient_test.tscn")==OK,"save")
	var copy = ResourceLoader.load("user://ambient_test.tscn","",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.add_child(copy)
	check(copy.zones.size()==6 and copy.zones[3].voices.size()==2 and copy.zones[3].radius==8.,"reload")
	mix.free()
	copy.free()
	# The audio thread runs on wall time even during fixed-FPS regression runs.
	await process_frame
	OS.delay_msec(350)
	await process_frame
	if not errors:
		print("PASS zones, door, attenuation, day/night crossfade, events, seed, rebuild, reload")
	quit(int(errors>0))
