extends SceneTree
const PROFILE=preload("res://scripts/street_profile.gd")
var failures=0

func _initialize():
	call_deferred("run")

func check(ok,message):
	if not ok:
		failures+=1
		push_error(message)

func run():
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:await physics_frame
	var land=town.get_node("Valley")
	var streets=town.get_node("Town/Terraces")
	var maps=preload("res://terrain/soil/maps.gd").MAPS
	for key in maps:
		check(maps[key].get_width()==1024,"Missing soil "+key)
		if DisplayServer.get_name()!="headless":
			var binding=land.terrain.material.get_shader_param(key)
			print(key," ",binding)
			check(binding!=null and (binding==maps[key].get_rid() if binding is RID else binding==maps[key]),"Unbound "+key)
	for part in ["door","window"]:
		var item=load("res://scenes/parts/joinery/"+part+".tscn").instantiate()
		check(item.mesh.get_aabb().size.z>.3,part+" needs relief")
		check(item.mesh.get_aabb().size.y>=item.H,part+" height")
		item.free()
	check(streets.aged.size()==45,"One roof per closed house")
	for key in streets.aged:
		var bounds=streets.aged[key].get_aabb()
		check(bounds.size.x<=key.x+.001 and bounds.size.z<=key.y+.001,"Eaves outside plot "+str(key))
		check(bounds.size.x>key.x-.2 and bounds.size.z>key.y-.2,"Short roof "+str(key))
	var faces=streets.get_node("Paving").mesh.get_faces()
	var steep=0
	var buried=0
	var peak=0.
	var wrong=0
	var worst=Vector3.ZERO
	for i in range(0,faces.size(),3):
		var a=faces[i]
		var b=faces[i+1]
		var c=faces[i+2]
		var n=(c-a).cross(b-a).normalized()
		if n.y<=0:
			wrong+=1
		var mid=(a+b+c)/3.
		if mid.y<PROFILE.ground(Vector2(mid.x,mid.z),land):buried+=1
		var slope=acos(clampf(n.y,-1.,1.))
		if slope>peak:
			peak=slope
			worst=mid
		if slope>PI/4:steep+=1
	print("Roof plots ",streets.aged.size()," triangles ",faces.size()/3," buried ",buried," inverted ",wrong," steep ",steep," max degrees ",rad_to_deg(peak)," at ",worst)
	check(not buried and not wrong and not steep,"Road surface")
	for i in range(100):
		var p=Vector2(-13.-.05*i,4.)
		check(absf(PROFILE.surface(p,land)-PROFILE.surface(p+Vector2.LEFT*.05,land))<.03,"High lane staircase")
	print("Street fit failures ",failures)
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(int(failures>0))
