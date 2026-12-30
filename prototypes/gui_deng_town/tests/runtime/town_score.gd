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
		if i<128:assert(clip is AudioStreamOggVorbis and not clip.loop)
		game.music.silence()
		if i%12==0:await process_frame
	assert(paths.has("res://assets/foley/night_eaves.ogg"))
	for effect in ["grass","bank","scurry"]:
		assert(paths.has("res://assets/foley/wildlife/"+effect+".wav"))
	game.home()
	game.options()
	assert(game.clicks.playing)
	game.close_options()
	await game.start("")
	assert(not game.music.playing)
	var t=game.town
	var mix=t.soundscape.mixer
	var eaves=mix.get_node("NightEaves").voices[1]
	var outside=Vector3(0,100,0)
	assert(eaves.stream.loop and absf(eaves.stream.get_length()-60.)<.1)
	mix.advance(outside,0.,5.)
	assert(eaves.playing and absf(eaves.volume_db+21.)<.1)
	mix.advance(outside,0.,5.,1.)
	assert(absf(eaves.volume_db+35.)<.1)
	mix.advance(outside,1.,5.)
	assert(not eaves.playing)
	var s=t.score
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
