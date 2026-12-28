extends RefCounted
## Keep both ribbons and their exact walking surfaces together. The mesh is
## shared by frontage contacts and the lantern walk before the first frame.
const FAMILIES := {"Paving":4,"RoadBed":2}

static func bake(quarter,folder:String)->Dictionary:
	var root:=Node3D.new()
	root.name="Roads"
	for key in FAMILIES:
		var original:MeshInstance3D=quarter.get_node(key)
		var road:=MeshInstance3D.new()
		road.name=key
		road.set_meta("module_id","street")
		# Remove per-town shaders and weather masks from the serialized mesh.
		road.mesh=original.mesh.duplicate()
		road.mesh.surface_set_material(0,null)
		root.add_child(road)
		road.add_child(original.get_node(key+"_col").duplicate(0))
	for node in root.find_children("*","",true,false):
		node.owner=root
	var packed:=PackedScene.new()
	var result:=packed.pack(root)
	root.free()
	var path:=folder.path_join("roads.res")
	if result!=OK or ResourceSaver.save(packed,path,ResourceSaver.FLAG_COMPRESS)!=OK:
		push_error("Could not bake street surfaces")
		return {}
	return {"path":path}

static func install(quarter,roads:Dictionary)->bool:
	var path=roads.get("path","")
	if not path is String or path.is_empty() or not ResourceLoader.exists(path):return false
	var packed:=ResourceLoader.load(path,"PackedScene") as PackedScene
	if not packed or not packed.can_instantiate():return false
	var root:=packed.instantiate()
	if not root:return false
	# Validate both before mounting either. A failed bake must not double
	# collision when the procedural path takes over.
	for key in FAMILIES:
		var road:=root.get_node_or_null(key) as MeshInstance3D
		var hit:=root.get_node_or_null(key+"/"+key+"_col/CollisionShape3D") as CollisionShape3D
		if not road or not road.mesh is ArrayMesh or road.mesh.get_surface_count()!=1 \
				or not hit or not hit.shape is ConcavePolygonShape3D:
			root.free()
			return false
	# The temporary packed root is never attached to the scene tree.
	for child in root.find_children("*","",true,false):
		child.owner=null
	for key in FAMILIES:
		var road:=root.get_node(key) as MeshInstance3D
		root.remove_child(road)
		# Never mutate a shared mesh when two chapters coexist during loading.
		road.set_surface_override_material(0,quarter.weather.material(FAMILIES[key]))
		quarter.add_child(road)
	root.free()
	return true
