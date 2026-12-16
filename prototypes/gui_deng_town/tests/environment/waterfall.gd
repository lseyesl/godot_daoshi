extends SceneTree
const FALL := preload("res://addons/procedural_waterfall/waterfall.gd")
var failed := false

func check(ok: bool, description: String) -> void:
	if not ok:
		push_error(description)
		failed = true

func _initialize():
	call_deferred("run")

func run():
	var scene := Node3D.new()
	root.add_child(scene)
	scene.rotation.y = .7
	scene.position = Vector3(15,7,9)
	var rock := MeshInstance3D.new()
	rock.name = "Rock"
	rock.mesh = BoxMesh.new()
	rock.scale = Vector3(10,1,10)
	rock.position = Vector3(0,-4,2)
	scene.add_child(rock)
	rock.owner = scene
	var fall := FALL.new()
	fall.name = "Fall"
	fall.obstacles = [NodePath("../Rock")]
	scene.add_child(fall)
	fall.owner = scene
	var marker := Marker3D.new()
	fall.add_child(marker)
	marker.owner = scene
	var original := fall.mesh.get_faces()
	check(fall.impacts.size()==4,"expected one hit per stream")
	for point in fall.impacts:
		check(is_equal_approx(point.y,-3.5),"contact off rock surface")
	for i in 3:
		fall.rebuild()
	check(original==fall.mesh.get_faces(),"unstable seed")
	check(fall.get_child_count(true)==2 and marker.get_parent()==fall,"effects or authored child changed")
	rock.position.x = 60.
	fall.rebuild()
	check(fall.impacts.is_empty() and fall._effects.get_child_count()==1,"stale rock spray")
	fall.stream_seed += 1
	await process_frame
	check(original!=fall.mesh.get_faces(),"seed ignored")
	fall.streams = 2
	fall.drop_height = 14
	fall.reach = 5
	fall.width = 7
	await process_frame
	check(fall.mesh.get_faces().size()<original.size() and fall.mesh.get_aabb().size.y>14.,"geometry edits")
	var dry_mesh := fall.mesh
	fall.set_rain(1.,1.)
	check(fall.mesh==dry_mesh and fall.flow==1.,"rain must not rebuild mesh")
	fall.set_rain(0.,2.)
	check(is_equal_approx(fall.flow,.68),"dry reset")
	fall.base_flow = 0.
	check(not fall._effects.visible,"spray without water")
	fall.base_flow = .5
	rock.position.x = 0.
	var packed := PackedScene.new()
	check(packed.pack(scene)==OK and ResourceSaver.save(packed,"user://cascade.tscn")==OK,"save scene")
	var reopened = ResourceLoader.load("user://cascade.tscn","",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.add_child(reopened)
	var copy = reopened.get_node("Fall")
	check(copy.impacts.size()==2 and copy.get_child_count(true)==2 and copy.streams==2,"reopen scene")
	copy.daylight = .2
	check(copy.mesh.surface_get_material(0)!=fall.mesh.surface_get_material(0),"material shared")
	scene.free()
	reopened.free()
	if not failed:
		print("PASS waterfall geometry, placed rock contacts, effects, rain, rebuild and scene round trip")
	quit(int(failed))
