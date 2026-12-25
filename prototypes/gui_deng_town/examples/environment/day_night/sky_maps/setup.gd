extends RefCounted
const Slot=preload("res://addons/day_night/panorama.gd")
static func slot(id:String,h:float,ev:float):
	var result=Slot.new()
	result.path="res://examples/environment/day_night/sky_maps/"+id+"_puresky.hdr"
	result.time=h
	result.ev=ev
	return result

static func install(sky):
	sky.day_map=slot("kloofendal_48d_partly_cloudy",12.,-.62)
	sky.evening_map=slot("qwantani_dusk_1",17.5,-1.78)
	sky.night_map=slot("qwantani_night",0.,-1.65)
	sky.hdri_enabled=true
