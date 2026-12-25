extends RefCounted
## Scene-specific pacing. Quest progression never waits on an optional sighting.
var rite := preload("res://scripts/bridge_ritual.gd").new()
var bridge := preload("res://scripts/bridge_echo.gd").new()
var active_ghost: Node3D
var cooldown := 0.
var focus := ""

func reset(town) -> void:
	if town.extra_step:town.extra_step.restart()
	town.discovery.reset(town)
	if town.horror_audio:town.horror_audio.reset(town)
	town.wildlife.reset()
	rite.reset(town)
	bridge.clear(town)
	bridge.spent = false
	bridge.remember(town)
	active_ghost = null
	cooldown = 0.
	focus = ""
	town.threshold.stop()
	town.soundscape.mixer.events_enabled = true

func phase(town, night: bool) -> void:
	if town.extra_step:town.extra_step.restart()
	if not night or town.innkeeper.night_active!=night:
		active_ghost = null
		cooldown = 0.
	if not night:
		rite.stop(town)
		bridge.clear(town)
		town.court_echo.clear()
		town.court_echo.spent = false
	for ghost in town.apparitions.get_children():
		ghost.set_night_active(night)
	town.innkeeper.set_night_active(night and not rite.released())

func priority(town, id: StringName) -> int:
	match id:
		&"PaperArtisan": return 3 if town.found.has("letter") else 0
		&"PaperEffigy": return 1
		&"FerryWorker": return 3 if town.ritual_done else 0
		&"RiverLight": return 1
		&"TempleKeeper": return 2
	return 0

func _sightings(town, delta: float, allowed: bool) -> void:
	var p = town.player
	if active_ghost:
		active_ghost.advance(p.global_position,p.camera,delta)
		if active_ghost.seen or not active_ghost.night_active:
			active_ghost = null
			cooldown = 4.
		return
	if not allowed or cooldown>0.:
		return
	if town.ritual_done and not rite.released() and p.global_position.distance_to(bridge.ORIGIN)<4.:
		return
	var keeper = town.innkeeper
	var heard: bool = keeper.started
	keeper.advance(p.global_position,p.camera,delta)
	if keeper.started and not heard:
		cooldown = 3.
		return
	var best := -1
	for ghost in town.apparitions.get_children():
		if ghost.seen or not ghost.night_active:continue
		if ghost.global_position.distance_squared_to(p.global_position)>ghost.radius*ghost.radius:continue
		var rank := priority(town,ghost.get_meta("actor_id",""))
		if rank<=best:
			continue
		if ghost.can_be_seen(p.global_position,p.camera):
			best = rank
			active_ghost = ghost
	if active_ghost:
		active_ghost.advance(p.global_position,p.camera,delta)

func advance(town, delta: float) -> void:
	cooldown = maxf(0.,cooldown-delta)
	var clock = town.clock
	clock.cue_remaining=maxf(0.,clock.cue_remaining-delta)
	var returning: bool = town.inner.age>=0.
	var reserved: bool = returning or town.inner.message_time>0. or clock.cue_remaining>0.
	if not returning:
		var was_reading: bool = town.echo_time>=0.
		town.advance_echo(delta)
		if was_reading and town.echo_time<0.:
			cooldown = maxf(cooldown,2.)
		if town.court_echo.elapsed>=0. or (town.echo_time<0. and not rite.active() and not reserved):
			town.court_echo.advance(delta,town.player,clock)
	var ledger: bool = town.echo_time>=0.
	var court: bool = town.court_echo.elapsed>=0.
	var free_slot: bool = not (reserved or ledger or court)
	rite.advance(town,delta)
	var crossing := rite.active()
	if clock.is_night() and not returning:
		_sightings(town,delta,free_slot and not crossing and not (town.survival and town.survival.room and town.survival.room.reserved(town)))
	focus = ""
	if reserved: focus = "ritual"
	elif ledger: focus = "ledger"
	elif court: focus = "court"
	elif crossing: focus = "bridge"
	elif active_ghost: focus = str(active_ghost.get_meta("actor_id",""))
	town.soundscape.mixer.events_enabled = focus.is_empty() and cooldown<=0.
	if town.extra_step:
		var available:bool=town.soundscape.mixer.events_enabled and bridge.elapsed<0. \
			and town.episodes.active_lot==0 and town.dwellings.inside==0 \
			and not town.discovery.voice.playing and town.discovery.line<=0. \
			and not town.soundscape.prop.playing and not town.field_guide.opened
		if town.extra_step.update(delta,available):
			focus="extra_step"
			town.soundscape.mixer.events_enabled=false
	var target := 0.
	if not returning:
		if town.player.unease or court: target = 1.
		elif crossing: target = .45+.5*smoothstep(0.,3.6,rite.elapsed)
		elif active_ghost: target = .75
		elif clock.is_night() and town.arrived: target = .10+.04*town.found.size()
	town.tension = move_toward(town.tension,target,delta*(1.8 if target>town.tension else .38))
