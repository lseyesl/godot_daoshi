extends SceneTree
## Release check. Read the same manifests the player uses, before spawning a
## town, so a hard resource dependency cannot silently defeat streaming.
const Archive=preload("res://scripts/world/street_archive.gd")
var failures:=0
var paths:={}

func check(valid:bool,label:String):
	if not valid:
		push_error(label)
		failures+=1

func inspect(terrain:bool,compact:bool):
	var data:=Archive.read(terrain,compact)
	check(not data.is_empty(),"Missing or stale street catalog "+Archive.folder(terrain))
	if data.is_empty():return
	paths[Archive.folder(terrain)+"/catalog.res"]=true
	paths[data.roads.path]=true
	for path in data.static.inn.shapes.values()+data.static.shapes.values():
		paths[path]=true
	check(data.verges.frames.size()==data.verges.slots.size(),"Verge batch incomplete")
	check(data.walls.get_indices().size()>0,"Missing occlusion faces")
	var names:={}
	var roofs:=0
	var triangles:=0
	var count:=0
	for cell in data.cells:
		check(not names.has(cell.name),"Duplicate cell "+cell.name)
		names[cell.name]=true
		var path:String=cell.xr if compact else cell.full
		var box:AABB=cell.xr_bounds if compact else cell.bounds
		check(box.grow(.001).encloses(cell.proxy.get_aabb()),"Proxy escapes cell "+cell.name)
		if path.is_empty():
			check(not cell.roof,"Missing roof detail")
			continue
		paths[path]=true
		check(not ResourceLoader.has_cached(path),"Eager detail load "+path)
		var mesh:=ResourceLoader.load(path,"ArrayMesh",ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
		if not mesh:
			check(false,"Missing detail "+path)
			continue
		check(box.grow(.001).encloses(mesh.get_aabb()),"Detail escapes cell "+cell.name)
		check(mesh.surface_get_material(0)!=null and cell.proxy.surface_get_material(0)!=null,"Missing material "+cell.name)
		count+=1
		if cell.roof:
			roofs+=1
			triangles+=mesh.surface_get_array_index_len(0)/3
	check(roofs>0 and triangles==(data.xr_triangles if compact else data.triangles),"Roof inventory")
	print(Archive.folder(terrain)," XR=",compact," cells=",names.size()," detail=",count," triangles=",triangles)

func _initialize():
	for terrain in [true,false]:
		for compact in [false,true]:inspect(terrain,compact)
	for path in paths:check(ResourceLoader.exists(path),"Missing "+path)
	for dir in [Archive.ROOT,Archive.folder(true),Archive.folder(false)]:
		for name in DirAccess.get_files_at(dir):
			if name.ends_with(".res"):check(paths.has(dir.path_join(name)),"Orphan street asset "+name)
	print("Street archive resources ",paths.size()," failures ",failures)
	quit(int(failures>0))
