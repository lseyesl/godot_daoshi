extends RefCounted
## Main-town atmosphere only. No progress flags or independent timers.
var birds
var leaves
var bird_day:float
var leaf_day:float

func bind(town):
	var mixer=town.soundscape.mixer
	birds=mixer.get_node("Wildlife")
	leaves=mixer.get_node("Leaves")
	bird_day=birds.day_db
	leaf_day=leaves.day_db

func pace(town)->float:
	# A short, finite twilight on the approach. Browsing cannot stall night.
	var pos=town.player.global_position
	if town.arrived and town.clock.hour>=17.5 and town.clock.hour<18. and not town.found.has("ledger"):
		if absf(pos.x)<10. and pos.z>=-12. and pos.z<=19.:
			return .15
	return 1.

func advance(town):
	var pos=town.player.global_position
	var road=1.-smoothstep(8.,18.,absf(pos.x))
	var hush=road*smoothstep(1.,23.,pos.z)*(1.-smoothstep(37.,86.,pos.z))
	birds.day_db=bird_day-16.*hush
	leaves.day_db=leaf_day-6.*hush
