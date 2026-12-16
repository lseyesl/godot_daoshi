extends Node3D
## Preview the two faces at the original yard hook without consuming the item.
var beam:=SpotLight3D.new()
var shade:MeshInstance3D
var lamp:Node3D
var turntable:=Node3D.new()

func setup(town):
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
	town.state.run.trial_hill=hill
	refresh(town)
	town.soundscape.play_prop(global_position,town.AUDIO.LANTERN,-12.)
