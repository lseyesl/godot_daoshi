extends SceneTree

var errors:=0
func _initialize():
	call_deferred("run")

func check(value:bool,label:String):
	if not value:
		push_error(label)
		errors+=1

func sample(t,at:Vector3,dt:=1.):
	t.player.global_position=at
	t.soundscape.mixer.events_enabled=true
	t.discovery.advance(t,dt)

func run():
	for scene in ["main","one_night","red_thread"]:
		var t=load("res://scenes/"+scene+".tscn").instantiate()
		root.add_child(t)
		for i in 16:await physics_frame
		t.set_physics_process(false)
		t.discovery.reset(t)
		var a=t.discovery
		var at:Vector3=t.player.global_position
		print(scene," spawn ",at)
		if scene=="main":
			sample(t,at)
			check(a.last=="letter_open","letter at spawn")
			sample(t,t.get_node("Valley").point(43.,0.,0.),6.)
			check(a.last=="letter_echo","echo down the road")
			a.reset(t)
			t.arrived=true
			at=t.walk.to_global(t.walk.TREE_BASE)
			sample(t,at)
			check(a.last=="arrival" and a.voice.playing,"arrival")
			t.captions.show("test","优先",18)
			sample(t,at)
			check(not a.voice.playing and not t.captions.entries.has("discovery"),"yield to story")
			t.captions.clear("test")
			sample(t,at,2.)
			check(not a.voice.playing,"no repeated arrival")
			at=t.item_nodes.ledger.global_position
			sample(t,at,3.)
			check(a.last=="book","ledger")
			t.found.ledger=true
			sample(t,t.item_nodes.letter.global_position,6.)
			check(a.last=="yard","yard")
			t.clock.hour=22.
			var window
			for h in t.dwellings.homes.values():
				if h.sash:
					window=h
					break
			check(window!=null,"sash available")
			var sill:Vector3=window.to_global(Vector3(-window.width*.5,1.5,window.depth*.5))
			t.dwellings.near_homes.assign([window])
			t.dwellings.inside=window.lot
			window.vented=true
			sample(t,sill,8.)
			check(a.last!="shutter","open sash")
			window.vented=false
			sample(t,sill,1.)
			check(a.last=="shutter","closed sash at night")
			t.dwellings.inside=0
			t.exploration.reset(t)
			check(a.heard.is_empty() and not a.voice.playing,"reset")
			sample(t,Vector3(48,9,-34))
			check(a.last=="grove","grove")
			sample(t,t.soundscape.temple.get_node("Markers/HallEntrance").global_position,8.)
			check(a.last=="temple","temple")
			sample(t,t.soundscape.town.get_node("Terraces/FerryWaitingShelter").global_position,8.)
			check(a.last=="boat","boat")
		elif scene=="one_night":
			t.arrived=true
			at=t.umbrella.props.rack.global_position
			t.umbrella.props.age=.52
			sample(t,at)
			check(a.last=="","wait for impact")
			t.umbrella.props.age=1.03
			sample(t,at)
			check(a.last=="rack" and a.voice.stream==a.SOUNDS.drop,"rack")
			t.state.run.umbrella=true
			t.umbrella.beat=t.umbrella.Beat.LISTEN
			sample(t,at,6.)
			check(not a.voice.playing,"knock silence")
			t.umbrella.reset()
			t.state.run.erase("umbrella")
			t.state.memory.umbrella_sent=true
			sample(t,t.item_nodes.ledger.global_position,6.)
			check(a.last=="book" and t.echo_caption.text.contains("水声停了"),"after farewell")
		else:
			sample(t,at)
			check(a.last=="medicine","drawer")
			t.stage=1
			sample(t,at)
			check(not a.voice.playing and not t.soundscape.mixer.events_enabled,"loom priority")
		t.queue_free()
		await process_frame
	OS.delay_msec(450)
	await process_frame
	print("Discovery errors ",errors)
	quit(int(errors>0))
