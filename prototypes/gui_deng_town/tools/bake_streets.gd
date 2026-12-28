extends SceneTree
## Run offline from an imported project. Never use a cached town as input.
const Archive=preload("res://scripts/world/street_archive.gd")
const Roads=preload("res://scripts/world/baked_roads.gd")
const Buildings=preload("res://scripts/runtime/baked_static.gd")
const Roof=preload("res://scenes/parts/joinery/street_roof.gd")
var shared:Dictionary={}

func _initialize():
	call_deferred("run")

func run():
	if not ClassDB.class_exists("Terrain3D"):
		push_error("Install Terrain3D before rebuilding both street catalogs.")
		quit(1)
		return
	var signature:=Archive.fingerprint()
	if signature.is_empty():
		quit(1)
		return
	for terrain in [true,false]:
		var town=load("res://scenes/main.tscn").instantiate()
		town.set_meta("bake_static",true)
		town.capture_mouse=false
		town.get_node("Valley").use_terrain_3d=terrain
		root.add_child(town)
		var ok:=bake(town,terrain,signature)
		town.queue_free()
		await process_frame
		if not ok:
			push_error("Street bake failed, check generated files before committing.")
			quit(1)
			return
	quit()

func bake(town,terrain:bool,signature:String)->bool:
	var streets=town.get_node("Town/Terraces")
	if streets.baked or streets.compact or streets.roof_recipes.size()!=49 or streets.approaches.size()!=47:return false
	if (town.get_node("Valley").terrain!=null)!=terrain:return false
	var folder:=Archive.folder(terrain)
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:return false
	if shared.is_empty():shared=Buildings.bake(town,Archive.ROOT)
	var roads:=Roads.bake(streets,folder)
	if not shared or not roads:return false
	# Only roofs differ in XR. Reuse the same placement, weathering seed,
	# woodwork, distant meshes, occluder, roads and collision.
	var compact:={}
	var triangles:=0
	for r in streets.roof_recipes:
		var mesh=Roof.build(r[0],r[1],r[2],r[3],r[4],false,true)
		triangles+=mesh.surface_get_array_index_len(0)/3
		streets.collect_part(mesh,r[5],true)
	for key in streets.panels:
		compact["Roof_%d_%d"%[key.x,key.z]]=streets.panels[key].commit()
	var cells:=[]
	for part in streets.get_children():
		if not part.has_meta("distant_tiles"):continue
		var name:=String(part.name)
		var proxy:ArrayMesh=part.get_meta("distant_tiles")
		var full:ArrayMesh=part.get_meta("full_tiles")
		var roof:=name.begins_with("Roof_")
		var near_path:=""
		if roof or full.surface_get_array_index_len(0)!=proxy.surface_get_array_index_len(0) or not identical(full,proxy):
			near_path=folder.path_join(name+".res")
			if ResourceSaver.save(full,near_path,ResourceSaver.FLAG_COMPRESS)!=OK:return false
		var xr_path:=near_path
		var bounds:AABB=part.custom_aabb
		var xr_bounds:=bounds
		if roof:
			var xr:ArrayMesh=compact[name]
			xr_bounds=proxy.get_aabb().merge(xr.get_aabb())
			xr_path=folder.path_join(name+"_xr.res")
			if ResourceSaver.save(xr,xr_path,ResourceSaver.FLAG_COMPRESS)!=OK:return false
		cells.append({"name":name,"roof":roof,"bounds":bounds,"xr_bounds":xr_bounds,
			"proxy":proxy,"full":near_path,"xr":xr_path})
	var archive:=Resource.new()
	archive.set_meta("street",{"version":Archive.VERSION,"source":signature,"terrain":terrain,
		"cells":cells,"walls":streets.get_node("SolidWalls").occluder,"roads":roads,
		"static":shared,"verges":town.walk.verge_data,"approaches":streets.approaches,"aged":streets.aged,
		"triangles":streets.roof_triangles,"xr_triangles":triangles})
	print(folder," cells ",cells.size()," roof triangles ",streets.roof_triangles," XR ",triangles)
	return not cells.is_empty() and ResourceSaver.save(archive,folder.path_join("catalog.res"),ResourceSaver.FLAG_COMPRESS)==OK

func identical(a:ArrayMesh,b:ArrayMesh)->bool:
	return a.surface_get_arrays(0)==b.surface_get_arrays(0) and a.surface_get_material(0)==b.surface_get_material(0)
