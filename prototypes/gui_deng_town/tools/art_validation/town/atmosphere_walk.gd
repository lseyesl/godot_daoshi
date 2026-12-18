extends "res://tests/runtime/story_walk.gd"
## Continuous control, no time or quest overrides. Optional on-demand viewport captures.
var out=""
var phases:Array[bool]=[]
func see(id,yaw,pitch=-.14):
	p.orbit_yaw=yaw
	p.orbit_pitch=pitch
	for j in 18:await physics_frame
	print(id," ",p.position," hour=",snappedf(town.clock.hour,.01)," shelter=",snappedf(town.soundscape.mixer.shelter,.01)," wildlife_db=",snappedf(town.arrival_air.birds.voices[int(town.clock.is_night())].volume_db,.1))
	if not out.is_empty():
		RenderingServer.force_draw(false)
		RenderingServer.force_draw(false)
		if root.get_texture().get_image().save_png(out+"/"+id+".png")!=OK:fail("capture")

func run():
	var args=OS.get_cmdline_user_args()
	args.erase("--first-person")
	args.erase("--xr-sim")
	var linger="linger" in args
	args.erase("linger")
	if "walk" in args:
		physics_frame.connect(func():Input.action_release("run"))
		args.erase("walk")
	if args:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	town=preload("res://scenes/main.tscn").instantiate()
	town.capture_mouse=false
	root.add_child(town)
	p=town.player
	town.clock.phase_changed.connect(func(night):phases.append(night))
	if out:
		for layer in town.find_children("*","CanvasLayer",true,false):layer.hide()
	await see("01-pass",0.)
	var valley=town.get_node("Valley")
	for pair in [[102,58],[56,26]]:
		var path=[]
		for z in range(pair[0],pair[1]-1,-2):path.append([valley.lane(z),z])
		await walk(path)
		if pair[0]==102:await see("02-bend",0.)
	await see("03-gate",0.)
	if town.arrival_air.birds.voices[0].volume_db>-30.:fail("bird layer too loud")
	var road=PLAN.ROADS[0][2]
	await walk(road.slice(0,2))
	await see("04-turn",.84)
	print("Gate sounds ",town.discovery.heard)
	if not town.discovery.heard.has("market_blind"):fail("missed blind")
	await walk(road.slice(2,4))
	await see("05-lane",-.9)
	await walk([road[4],[2,-4.3]])
	await see("06-inn",.43)
	await walk([road[5],[.65,-8.5]])
	await see("07-door",PI*.5)
	await walk([[-2.8,-8.45]])
	await see("08-desk",PI*.5,-.32)
	if town.clock.is_night() or town.soundscape.mixer.shelter<.95:fail("lost twilight or shelter")
	await see("08-place",2.7,-.39)
	if town.arrival_air.glow.light_energy<=0.:fail("missing window light")
	if not town.arrival_air.tea.steam.visible:fail("cold tea on arrival")
	if not linger:await action("ledger")
	await see("09-room",2.7,-.19)
	await see("10-seat",.36,-.2)
	for i in 4800:
		if town.clock.is_night() and town.clock.cue_remaining<=0.:break
		await physics_frame
	if not town.clock.is_night() or phases!=[true] or town.clock.cue_remaining>0.:fail("dusk cue")
	if town.found.has("ledger")==linger:fail("ledger state")
	await see("11-seat",.36,-.2)
	await see("11-place",2.7,-.39)
	if town.arrival_air.glow.visible or town.arrival_air.lining.emission_energy_multiplier>.001:fail("warmth persisted")
	if town.arrival_air.tea.steam.visible:fail("steam after dark")
	await see("12-exit",-PI*.5)
	await walk([[.65,-8.5],[2,-8.5],[2,-4.3]])
	await see("13-back",.43)
	await walk([road[4],road[3]])
	await see("14-lane",-.9)
	await see("15-road",-.15)
	await walk([road[2],road[1]])
	await see("16-turn",.84)
	if town.soundscape.mixer.shelter>.05:fail("indoor mix stuck")
	if linger:
		await walk(road.slice(2,5)+[[2,-4.3],road[5],[.65,-8.5],[-2.8,-8.45]])
		await see("17-revisit",2.7,-.39)
		if town.arrival_air.tea.steam.visible or town.arrival_air.glow.visible:fail("reheated on return")
		await action("ledger")
	town.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Route failed ",failed)
	quit(int(failed))
