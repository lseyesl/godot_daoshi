extends SceneTree
const SkyNode=preload("res://addons/day_night/sky.gd")
const Maps=preload("res://examples/environment/day_night/sky_maps/setup.gd")
var failures:=0
class InputWeather extends Node:
	var wind:=Vector2.ZERO
	var intensity:=0.
	var target_rain:=1.
func _initialize():call_deferred("run")
func check(ok:bool,name:String):
	if not ok:
		failures+=1
		push_error(name)
func baseline(s):
	return [s.atmosphere.fog_density,s.atmosphere.ambient_light_energy,s.atmosphere.tonemap_exposure,s.key.light_energy,s.key.rotation]
func run():
	var s=SkyNode.new()
	root.add_child(s)
	s.autonomous=false
	s.apply_at(0.)
	var original=baseline(s)
	s.quality=2
	s.apply_at(0.)
	check(original==baseline(s),"preserve default light")
	s.animation_time=10.
	var origin=s.drift_low
	s.frozen=true
	var angle=s.key.rotation
	for i in range(1,1441):
		s.apply_at(i/60.)
		check(angle.distance_to(s.key.rotation)<.05,"minute "+str(i))
		angle=s.key.rotation
		s._process(.001)
	check(s.drift_low==origin and s.hour==15.,"frozen external")
	check(s._material.get_shader_parameter("cloud_density")==1.,"cloud density independent of fog")
	s.frozen=false
	s.autonomous=true
	s.hour=23.99
	s._process(.25)
	check(s.hour<.1 and s.drift_low.distance_to(origin)<.02,"midnight drift")
	s.autonomous=false
	var w=InputWeather.new()
	s.add_child(w)
	s.weather_path=s.get_path_to(w)
	s.wind=Vector2.RIGHT
	var stopped=s.drift_low
	s._process(1.)
	check(stopped==s.drift_low,"weather zero wind")
	w.wind=Vector2.LEFT
	s.apply_at(0.)
	check(stopped==s.drift_low,"wind rotation")
	s._process(1.)
	check(s.drift_low.x<stopped.x,"wind direction")
	s.rain=.24
	for h in [0.,12.]:
		s.apply_at(h)
		var dry=baseline(s)
		for i in 5:
			w.intensity=1.
			s.apply_at(h)
			check(is_equal_approx(s.atmosphere.fog_density,dry[0]+s.storm_fog),"rain once")
			w.intensity=0.
			s.apply_at(h)
			check(dry==baseline(s),"rain baseline")
	w.free()
	s.apply_at(0.)
	check(is_equal_approx(s._material.get_shader_parameter("rain"),.24),"broken path manual")
	s.weather_path=NodePath()
	s.rain=0.
	var env=s.atmosphere
	var sources=[env.ambient_light_source,env.reflected_light_source,env.ambient_light_sky_contribution]
	Maps.install(s)
	for h in [0.,5.,12.,17.5,23.999]:
		s.apply_at(h)
		check(s.resident.size() in [1,2] and s.pair_mix>=0. and s.pair_mix<=1.,"maps "+str(h))
	check(s.pair_mix>.999,"midnight before")
	s.apply_at(.001)
	check(s.pair_mix<.001,"midnight after")
	s.cloudy_map=s.day_map
	s.storm_map=s.night_map
	s.rain=1.
	s.apply_at(16.)
	var weights=s._material.get_shader_parameter("weights")
	check(weights.y==1. and weights.z==1. and s.resident.size()==3,"cloudy and rain slots")
	s.rain=0.
	s.cloudy_map=null
	s.storm_map=null
	s.evening_map.path="res://not-present.exr"
	s.apply_at(17.5)
	check(s.resident.size()==2,"fallback neighbors")
	s.day_map=null
	s.apply_at(12.)
	check(s.resident.size()==1,"single")
	s.night_map=null
	s.apply_at(12.)
	check(s.resident.is_empty() and sources==[env.ambient_light_source,env.reflected_light_source,env.ambient_light_sky_contribution],"empty")
	Maps.install(s)
	s.apply_at(0.)
	s.hdri_enabled=false
	s.apply_at(0.)
	check(original==baseline(s) and s.resident.is_empty(),"disable maps")
	var pixels=Image.create(8,8,false,Image.FORMAT_L8)
	pixels.fill(Color.WHITE)
	s.moon_texture=ImageTexture.create_from_image(pixels)
	s.apply_at(0.)
	check(s._material.get_shader_parameter("textured") and s._material.get_shader_parameter("face_texture")==s.moon_texture,"custom moon")
	s.moon_texture=null
	s.phase_lighting=1.
	for phase in [0.,.25,.5,.75]:
		s.moon_phase=phase
		s.apply_at(0.)
		check(is_equal_approx(s.key.light_energy,s.moon_energy*(.5-.5*cos(TAU*phase))),"lunar "+str(phase))
	s.phase_lighting=0.
	s.lightning=true
	s.strike()
	s.apply_at(0.)
	check(s.key.light_energy>original[3],"flash")
	s.lightning=false
	check(original==baseline(s) and s.get_child_count(true)==2,"cancel")
	s.lightning=true
	s.storm_step(5.)
	s.strike()
	s.storm_step(2.)
	s.apply_at(0.)
	check(original==baseline(s),"elapsed")
	s.rain=1.
	s.apply_at(0.)
	s.storm_seed=11
	s.storm_step(.25)
	var wait=s.wait_time
	s.storm_seed=11
	s.storm_step(.25)
	check(wait>0. and s.wait_time==wait,"storm schedule")
	s.storm_step(wait+.01)
	check(s.flash_left>0.,"storm triggered")
	s.lightning=false
	s.restore()
	check(s.quality==0 and not s.lightning and not s.day_map,"restore defaults")
	s.free()
	var demo=load("res://addons/day_night/demo/sky.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	check(demo.get_node("Sky").get_child_count(true)==2,"demo")
	demo.free()
	print("Sky v2 failures ",failures)
	quit(int(failures>0))
