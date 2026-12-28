extends SceneTree
## Compare every triangle, including the shoulders at the river crossing.
const Roads=preload("res://scripts/world/baked_roads.gd")
var failures:=0

func _initialize():
	call_deferred("run")

func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)

func compare(actual,reference,weather):
	for key in Roads.FAMILIES:
		var road:MeshInstance3D=actual[key]
		var expected:MeshInstance3D=reference[key]
		check(road.get_meta("module_id")=="street","Missing road module")
		check(road.get_active_material(0)==weather.material(Roads.FAMILIES[key]),"Wrong weather binding "+key)
		check(road.mesh.get_faces()==expected.mesh.get_faces(),"Paving contacts differ "+key)
		check(road.mesh.surface_get_arrays(0)==expected.mesh.surface_get_arrays(0),"Paving attributes differ "+key)
		var path=key+"_col/CollisionShape3D"
		check(road.get_node(path).shape.get_faces()==expected.get_node(path).shape.get_faces(),"Collision differs "+key)

func detach(quarter)->Dictionary:
	var roads:={}
	for key in Roads.FAMILIES:
		roads[key]=quarter.get_node(key)
		quarter.remove_child(roads[key])
	return roads

func compare_verges(walk,quarter,procedural:bool):
	var record:Dictionary=walk.verge_data if procedural else quarter.baked.get("verges",{})
	check(not record.is_empty(),"Missing verge bake, rebuild the town first")
	if record.is_empty():return
	check(walk.kerb_count==record.kerbs and walk.leaf_count==record.frames.size()-2*record.kerbs,"Verge counts")
	check(walk.rng.state==record.finish,"Verge scatter not resumed")
	var state=walk.rng.state
	walk.rng.state=record.start
	var source=walk.build_verges(quarter.get_node("Paving").mesh)
	check(source==record,"Curb or leaf placements, tints, order or scatter changed")
	walk.rng.state=state
	print("Verge placements ",record.frames.size()," kerbs ",walk.kerb_count," leaves ",walk.leaf_count)

func run():
	var town=load("res://scenes/main.tscn").instantiate()
	var land=town.get_node("Valley")
	var procedural="--procedural-town" in OS.get_cmdline_user_args()
	if procedural:town.set_meta("bake_static",true)
	if "fallback" in OS.get_cmdline_user_args():land.use_terrain_3d=false
	root.add_child(town)
	var quarter=town.get_node("Town/Terraces")
	compare_verges(town.walk,quarter,procedural)
	var installed=detach(quarter)
	if quarter.baked:
		for key in Roads.FAMILIES:
			check(installed[key].mesh.surface_get_material(0)==null,"Unexpected procedural fallback "+key)
	var state=quarter.rng.state
	var start=Time.get_ticks_usec()
	quarter._build_road_surfaces(land)
	var build_us=Time.get_ticks_usec()-start
	var folder="user://roads-"+str(OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(folder)
	var manifest=Roads.bake(quarter,folder)
	var reference=detach(quarter)
	compare(installed,reference,quarter.weather)
	check(not Roads.install(quarter,{"path":folder+"/missing.res"}) and not quarter.has_node("Paving"),"Partial load")
	start=Time.get_ticks_usec()
	var ok=Roads.install(quarter,manifest)
	var load_us=Time.get_ticks_usec()-start
	check(ok,"Failed to restore roads")
	if ok:
		var restored=detach(quarter)
		compare(restored,reference,quarter.weather)
		for road in restored.values():road.free()
	check(state==quarter.rng.state,"Road cache changed prop scatter")
	for road in installed.values():road.free()
	for road in reference.values():road.free()
	if manifest.has("path"):DirAccess.remove_absolute(manifest.path)
	DirAccess.remove_absolute(folder)
	print("Road check terrain=",land.terrain!=null," generated us=",build_us," baked us=",load_us," failures=",failures)
	town.queue_free()
	await process_frame
	quit(int(failures>0))
