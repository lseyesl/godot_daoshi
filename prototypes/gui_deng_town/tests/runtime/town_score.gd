extends SceneTree
## Exercise the actual menu, streamed imports, and scene-owned score.
func _initialize():
	call_deferred("run")

func run():
	var game=preload("res://scenes/systems/game.tscn").instantiate()
	game.automatic="user://test-audio-"+str(OS.get_process_id())
	root.add_child(game)
	await process_frame
	assert(game.music.playing and game.music.current=="title" and game.music.stream.loop)
	game.listen()
	var list=game.panel.get_child(3)
	assert(list is ItemList and list.item_count==245)
	var paths={}
	for i in list.item_count:
		list.item_activated.emit(i)
		var clip=game.music.stream
		assert(clip and clip.get_length()>.01 and game.music.playing)
		assert(not paths.has(clip.resource_path))
		paths[clip.resource_path]=true
		if i<game.music.Catalog.MUSIC.size():assert(clip is AudioStreamOggVorbis and not clip.loop)
		game.music.silence()
		if i%12==0:await process_frame
	assert(paths.has("res://assets/music/score_night_ritual.ogg"))
	for effect in ["grass","bank","scurry"]:
		assert(paths.has("res://assets/foley/wildlife/"+effect+".wav"))
	game.home()
	game.options()
	assert(game.clicks.playing)
	game.close_options()
	await game.start("")
	assert(not game.music.playing)
	var t=game.town
	var s=t.score
	var mix=t.soundscape.mixer
	var outside=Vector3(0,100,0)
	var hour=t.clock.hour
	t.clock.hour=22.
	mix.advance(outside,0.,5.)
	s._physics_process(1.)
	assert(s.playing and s.current=="night_ritual" and s.stream.loop)
	assert(absf(s.stream.get_length()-46.)<.1 and absf(s.volume_db+17.)<.1)
	mix.advance(outside,0.,5.,1.)
	s._physics_process(1.)
	assert(absf(s.volume_db+31.)<.1)
	t.captions.show("quiet","Test",20)
	s._physics_process(1.)
	assert(absf(s.volume_db+43.)<.1)
	t.captions.clear("quiet")
	t.clock.cue_remaining=1.
	s._physics_process(.1)
	assert(not s.playing)
	t.clock.cue_remaining=0.
	s._physics_process(.1)
	assert(s.playing and s.current=="night_ritual")
	s.cue("bridge")
	s._physics_process(.1)
	assert(s.current=="bridge" and not s.stream.loop)
	t.clock.hour=hour
	mix.advance(outside,1.,5.)
	s._physics_process(.1)
	assert(not s.playing)
	t.book.open(t,"invitation")
	t.book.close()
	assert(s.pending=="letter")
	s.cue("gate_path")
	s._physics_process(.1)
	assert(s.playing and s.current=="gate_path")
	t.clock.cue_remaining=1.
	s._physics_process(.1)
	assert(not s.playing)
	t.clock.cue_remaining=0.
	t.captions.show("test","Test",20)
	s.cue("bridge")
	s._physics_process(.1)
	assert(not s.playing)
	t.captions.clear("test")
	s._physics_process(.1)
	assert(s.current=="bridge" and s.playing)
	t.encounter.chasing=true
	s._physics_process(.1)
	assert(s.current=="pursuit" and s.playing and s.stream.loop)
	t.encounter.chasing=false
	s._physics_process(.1)
	assert(not s.playing)
	s.cue("letter")
	game.menu()
	assert(s.pending=="" and not s.playing)
	game.discard()
	assert(game.music.playing and game.music.current=="title")
	game.music.silence()
	game.queue_free()
	paused=false
	await process_frame
	OS.delay_msec(400)
	print("PASS 245 unique audio streams, menu, cue priority, pursuit loop, pause and exit")
	quit()
