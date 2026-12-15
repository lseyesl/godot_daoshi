extends SceneTree
func _initialize():
	var seq:=preload("res://addons/story_runtime/sequence.gd").new()
	var cues=preload("res://story/presentation.tres").duplicate(true)
	var ok:bool=seq.start(cues.tracks.hill)
	seq.paused=true
	ok=ok and seq.advance(10.).is_empty() and seq.elapsed==0.
	seq.paused=false
	ok=ok and seq.advance(5.2)==["speak","drop"]
	seq.cancel()
	ok=ok and seq.advance(4.).is_empty() and seq.start(cues.tracks.hill)
	ok=ok and seq.advance(7.)==["speak","drop","release"] and seq.advance(2.).is_empty()
	ok=ok and not seq.start([{"at":2.,"event":"a"},{"at":1.,"event":"b"}])
	cues.sounds.stone=[cues.stream("stone")]
	ok=ok and cues.stream("stone",6)!=null and cues.stream("unknown")==null
	ok=ok and cues.line("cross","unknown")==cues.line("cross") and cues.line("memory","unknown")==""
	var captions:=preload("res://addons/story_runtime/captions.gd").new()
	captions.label=Label.new()
	captions.show("scene","scene",40)
	captions.show("ambient","ambient",10)
	ok=ok and captions.label.text=="scene"
	captions.clear("scene")
	ok=ok and captions.label.text=="ambient"
	captions.label.free()
	if not ok:push_error("Timeline or presentation")
	else:print("PASS pause, cancel, retry, cue order, missing sound, branches, subtitle priority")
	quit(int(not ok))
