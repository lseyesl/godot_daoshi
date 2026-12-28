extends SceneTree
const Signs=preload("res://scripts/world/inscriptions.gd")
var failures:=0
func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failures+=1

func _initialize():call_deferred("run")

func run():
	var t=load("res://scenes/systems/campaign.tscn").instantiate()
	root.add_child(t)
	for i in 10:await physics_frame
	t.set_physics_process(false)
	var player=t.player
	player.set_physics_process(false)
	var boards={}
	for n in t.find_children("*","Label3D",true,false):
		if not Signs.BOARDS.has(n.text):continue
		check(n.font==Signs.FACES[Signs.BOARDS[n.text][0]],"Wrong font "+n.text)
		for c in n.text.replace("\n",""):
			check(n.font.has_char(c.unicode_at(0)),"Missing glyph "+c)
		boards[n.text]=true
	check(boards.size()==Signs.BOARDS.size(),"Missing town signs")
	print("Boards ",boards.size()," families ",Signs.FACES.size())
	if not player.xr:
		check(player.face.active=="spent" and player.return_pose.active,"Arrival pose")
		var walking=player.recover_breath(.1,true,false)
		check(walking<1. and walking>.8,"Opening pace")
		var remaining=player.breath_left
		player.recover_breath(.1,false,false)
		check(remaining-player.breath_left>.1,"Rest should recover faster")
		player.recover_breath(7.,false,false)
		check(player.breath_left==0. and not player.return_pose.active and player.face.active=="neutral","Rest")
	else:
		check(not player.return_pose.active and player.recover_breath(.1,true,false)==1.,"XR comfort")
	var w=t.wildlife
	var flock=w.habitats[19]
	check(flock.species=="crow" and flock.detail==0 and flock.root.is_visible_in_tree(),"Crows at spawn")
	var a=t.survival.skills
	check(a.ring(t),"Bell")
	a.advance(t,.4)
	check(flock.activity==flock.Activity.FLEE,"Visible flock missed bell")
	a.clear()
	for id in [19,20,21,22,18]:
		var h=w.habitats[id]
		h.hour=22. if h.species=="rat" else 15.
		h.rain=0.
		h.quiet=true
		h.reset_activity()
		var close=h.global_position+Vector3.BACK
		var far=h.global_position+Vector3.BACK*9.
		h.advance(.05,h.global_position+Vector3.BACK*(h.alert_radius+.4))
		check(h.activity==h.Activity.WATCH,"No warning "+h.name)
		var max_height=0.
		for i in 126:
			h.advance(.05,close)
			max_height=maxf(max_height,h.motion.centers[0].y)
		print(h.name," ",h.global_position," shelter ",h.motion.centers[0]," target ",h.route," peak ",max_height)
		check(h.activity==h.Activity.SHELTER and h.motion.centers[0].length()>.55,"No retreat "+h.name)
		if h.species in ["crow","sparrow"]:check(max_height>1.,"Flight "+h.name)
		if h.species in ["sparrow","crow"]:
			for i in 53:h.advance(.05,far)
			check(h.activity==h.Activity.RETURN,"Did not leave shelter "+h.name)
			h.advance(.05,close)
			check(h.activity==h.Activity.FLEE and h.fright>.5 and h.motion.centers[0].y>.7,"Interrupted flight "+h.name)
			for i in 60:h.advance(.05,close)
		for i in 180:h.advance(.05,far)
		check(h.activity==h.Activity.FORAGE and not h.near,"No return "+h.name)
		if h.species in ["sparrow","rat"]:
			h.hour=12. if h.species=="rat" else 23.
			h.advance(.1,far)
			check(not h.root.visible,"Schedule "+h.name)
		h.respond("watch")
		h.startle()
		check(h.activity==h.Activity.FORAGE,"Override during anomaly")
		h.respond("")
	check(t.survival.fires.count==3,"Fire debt on arrival")
	t.inner.return_to_gate(t)
	if not player.xr:check(player.breath_left>0. and player.face.active=="spent","Rebirth")
	check(t.survival.fires.count==3,"Rebirth fire count")
	var path="user://arrival-check.bin"
	check(t.save_game(path)==OK and t.load_game(path),"Save and resume")
	check(player.breath_left==0. and not player.return_pose.active,"Resume replayed the opening")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Arrival failures ",failures)
	t.queue_free()
	await process_frame
	OS.delay_msec(400)
	quit(int(failures>0))
