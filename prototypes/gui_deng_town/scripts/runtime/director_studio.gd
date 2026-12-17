extends "res://addons/director_system/studio.gd"

func prepare_stage():
	stage.capture_mouse=false

func stage_ready():
	super.stage_ready()
	subject=stage.player
	view=stage.player.camera
	figure=stage.player.model
	eye_height=stage.player.model.settings.interaction_height+.12
	camera_mode(2)
	rain=preload("res://addons/weather_system/weather.gd").new()
	rain.listener_path=NodePath("../Player")
	stage.add_child(rain)
	stage.sky.weather_path=stage.sky.get_path_to(rain)
	levels.clear()
	for z in stage.soundscape.mixer.zones:levels[z]=Vector2(z.day_db,z.night_db)
	fields.hour.set_value_no_signal(stage.clock.hour)
	fields.rain.set_value_no_signal(0.)
	fields.fog.set_value_no_signal(stage.town_environment.fog_density)
	fields.light.set_value_no_signal(1.)
	fields.sound.set_value_no_signal(0.)
	register_actor("沈照",subject)
	register_actor("掌柜",stage.innkeeper)
	for ghost in stage.apparitions.get_children():
		if ghost.has_method("apply_visibility"):register_actor(str(ghost.name),ghost)
	for group in stage.wildlife.habitats:register_actor(str(group.name),group)

var rain
var base_light:=0.
var graded_light:=-1.
var levels={}

func apply_control(key,value):
	match key:
		"hour":
			stage.clock.hour=value
			stage.set_apparitions_night(stage.clock.is_night())
			stage.refresh_clock(0.)
		"rain":
			rain.target_rain=value
			rain.intensity=value
		"sound":
			for z in levels:
				z.day_db=levels[z].x+value
				z.night_db=levels[z].y+value
			rain.volume_db=clampf(-7.+value,-60.,0.)
	stage.update_hillside_lighting()
	grade()

func grade():
	if overrides.has("fog"):stage.town_environment.fog_density=overrides.fog
	if overrides.has("light"):
		if not is_equal_approx(stage.sky_light.light_energy,graded_light):base_light=stage.sky_light.light_energy
		graded_light=base_light*overrides.light
		stage.sky_light.light_energy=graded_light

func _physics_process(_dt):
	super._physics_process(_dt)
	if not stage:return
	if overrides.has("hour"):stage.clock.hour=overrides.hour
	grade()

func event(key):
	if key=="flash":stage.sky.strike()

func apply_mark(id):
	super.apply_mark(id)
	var actor=actors[id]
	if actor.has_method("apply_visibility"):
		actor.apply_visibility(directions[id].shown)
		actor.figure.transform=actor.initial_transform

func perform(actor,action):
	var release=action=="release"
	if actor==subject:
		actor.set_physics_process(release and mode!=0)
		if release:actor.idle()
		else:actor.model.play_action("idle" if action=="hold" else action,0.,1.,true)
	elif actor.has_method("apply_visibility"):
		if release:
			actor.night_active=not stage.clock.is_night()
			actor.set_night_active(stage.clock.is_night())
		elif actor.visual:actor.visual.play_action("idle" if action=="hold" else action,0.,1.,true)
	elif actor.has_method("respond"):
		actor.behavior=action if action in ["rest","guide"] else ""
		actor.respond(action if action in ["watch","scatter","freeze"] else "")
