extends Node3D
## Preview the two faces at the original yard hook without consuming the item.
var beam:=SpotLight3D.new()
var shade:MeshInstance3D
var lamp:Node3D
var turntable:=Node3D.new()

# One sound source per step so the previous tail stays where the foot landed.
const HILL_STEPS = [
	preload("res://assets/foley/stone-step-1.ogg"),
	preload("res://assets/foley/stone-step-2.ogg"),
	preload("res://assets/foley/stone-step-3.ogg")
]
const RIVER_STEPS = [
	preload("res://assets/foley/earth-step-1.ogg"),
	preload("res://assets/foley/earth-step-2.ogg"),
	preload("res://assets/foley/river-light.ogg")
]
var voices:Array[AudioStreamPlayer3D]=[]
var elapsed:=-1.
var beat:=0
var toward_hill:=false

func setup(town):
	for i in 3:
		var voice=town.AUDIO.emitter(self,"TrialStep%d"%i,Vector3.ZERO,8.,2.)
		voice.volume_db=-6.
		voices.append(voice)
	lamp=town.LANTERN.instantiate()
	add_child(lamp)
	add_child(turntable)
	shade=town.exploration.bridge.piece(turntable,Vector3(-.185,-.09,0),Vector3(.018,.32,.35),Color("281c17"))
	turntable.add_child(beam)
	beam.position=Vector3(.22,-.12,0)
	beam.rotation_degrees=Vector3(-9,-90,0)
	beam.spot_angle=21.
	beam.spot_attenuation=.42
	beam.spot_range=3.9
	beam.light_color=Color("ffbd68")
	beam.light_energy=12.
	hide()

func nearby(town) -> bool:
	return town.found.has("old_lantern") and not town.clock.is_night() and not town.ritual_done and town.visible_from_player(global_position)

func refresh(town):
	visible=nearby(town)
	if visible:
		turntable.rotation.y=PI if town.state.run.get("trial_hill",false) else 0.

func turn(town,hill:bool):
	silence(town)
	toward_hill=hill
	elapsed=0.
	town.last_page="old_lantern"
	town.state.run.trial_hill=hill
	refresh(town)
	town.soundscape.play_prop(global_position,town.AUDIO.LANTERN,-12.)

func silence(town):
	elapsed=-1.
	beat=0
	for voice in voices:voice.stop()
	town.captions.clear("trial")

func advance(town,delta:float):
	if elapsed<0.:return
	if not visible or elapsed+delta>=4.:
		silence(town)
		return
	elapsed+=delta
	if beat>=3 or elapsed<.34+beat*.51:return
	var voice:=voices[beat]
	voice.position=Vector3((-1. if toward_hill else 1.)*(.48+beat*.59),-.6,0)
	voice.stream=HILL_STEPS[beat] if toward_hill else RIVER_STEPS[beat]
	voice.play()
	beat+=1
	if beat==1:
		town.captions.show("trial","山墙边，有人踩上了石阶。" if toward_hill else "河岸边，有人踩过了湿泥。",18)
	elif beat==3:
		town.state.run["heard_hill" if toward_hill else "heard_river"]=true
		town.captions.show("trial","第三步。脚步声往高处去了。" if toward_hill else "扑通一声。脚步断了。",18)
