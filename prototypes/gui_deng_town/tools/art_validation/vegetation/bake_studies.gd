extends "bake_masters.gd"
## Offline only. The normal catalog and the study packs never share a path.
const Sites=preload("res://scripts/world/masters/studies/placements.gd")

func _run():
	var args=OS.get_cmdline_user_args()
	var ok:=true
	for kind in Catalog.NAMES.size():
		if "--check-only" not in args and not write_tree(kind):
			push_error("Failed to bake "+Catalog.NAMES[kind])
			quit(1)
			return
		var levels:=Catalog.read_pack(Sites.path(kind))
		if levels.size()!=4:
			quit(1)
			return
		var counts=[]
		for i in levels.size():
			var mesh=levels[i]
			var count=mesh.surface_get_array_index_len(0)/3
			counts.append(count)
			if mesh.get_surface_count()!=1 or not _validate_shape(mesh,levels[0],kind) or count<=0 or (i and counts[i-1]<=count):
				push_error("%s LOD%d invalid shape or triangle count. Bounds %s"%[Catalog.NAMES[kind],i,mesh.get_aabb()])
				ok=false
		print(Catalog.NAMES[kind]," ",counts," ",levels[0].get_aabb())
	quit(int(not ok))

func write_tree(kind:int)->bool:
	var file="riverside" if kind in [0,2] else "courtyard"
	var source=load("res://scripts/world/masters/studies/"+file+".gd")
	if not source or not source.can_instantiate():return false
	var mat:=ShaderMaterial.new()
	mat.shader=load("res://scripts/world/masters/studies/wash.gdshader")
	mat.set_shader_parameter("brush_atlas",preload("res://scripts/world/brush_tree.gd").ATLAS)
	mat.set_shader_parameter("ink_sprig",preload("res://addons/procedural_trees/ink_sprig.svg"))
	mat.set_shader_parameter("species",kind)
	var levels:Array[ArrayMesh]=[]
	var box:=AABB()
	for i in 4:
		var builder=source.new()
		builder.tag_parts=true
		builder.tier=i
		builder.landmark=kind==1
		builder.reduce_detail=i>0
		var raw=builder.build(kind,831+kind)
		var tool:=SurfaceTool.new()
		tool.create_from(raw,0)
		tool.index()
		var mesh:=tool.commit()
		mesh.resource_name="Study %s LOD%d"%[Catalog.NAMES[kind],i]
		mesh.surface_set_material(0,mat)
		box=box.merge(mesh.get_aabb())
		levels.append(mesh)
	# Keep visibility and switching bounds invariant, including bent willow
	# tips at the maximum supported gust strength of two.
	for mesh in levels:mesh.custom_aabb=box.grow(.6)
	var pack:=Resource.new()
	pack.resource_name="Town study "+Catalog.NAMES[kind]
	pack.set_meta("levels",levels)
	return ResourceSaver.save(pack,Sites.path(kind),ResourceSaver.FLAG_COMPRESS)==OK
