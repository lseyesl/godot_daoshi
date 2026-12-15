extends RefCounted

static func width_at(p:Vector2,half:float)->float:
	var market=1.-smoothstep(1.2,5.8,p.distance_to(Vector2(-5.,11.)))
	var junction=1.-smoothstep(.6,3.6,p.distance_to(Vector2(-13.,3.)))
	return half+.64*market+.22*junction

static func drains(routes:Array)->Array:
	return preload("res://addons/procedural_paths/street.gd").drains(routes,width_at,Vector2i(1,1))
