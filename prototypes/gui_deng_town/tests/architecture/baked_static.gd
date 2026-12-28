extends SceneTree
## Compare baked geometry against the editable kit before the first physics tick.
const Static=preload("res://scripts/runtime/baked_static.gd")
var failures:=0

func _initialize():call_deferred("run")

func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)

func compare_mesh(actual:Mesh,expected:Mesh,label:String):
	check(actual.get_surface_count()==expected.get_surface_count(),label+" surfaces")
	var a=actual.surface_get_arrays(0)
	var b=expected.surface_get_arrays(0)
	for index in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX,Mesh.ARRAY_TEX_UV2]:
		check(a[index]==b[index],label+" channel "+str(index))
	check(actual.surface_get_material(0)!=expected.surface_get_material(0),label+" shared scene material")

func compare_town(town,live,data):
	var frame=town.get_node("Town/Architecture")
	check(frame.get_meta("baked_inn",false),"Inn cache miss")
	check(town.weather.part_paths==live.weather.part_paths,"Weather part ids")
	check(town.weather.surface_count==live.weather.surface_count,"Weather surface count")
	for surface in frame.find_children("InnSurface*","MeshInstance3D",false,false):
		var family:=int(String(surface.name).trim_prefix("InnSurface"))
		check(surface.mesh.surface_get_material(0)==town.weather.material(family),"Wrong weather binding")
		compare_mesh(surface.mesh,live.get_node(town.get_path_to(surface)).mesh,surface.name)
	var batches=town.get_node("StaticVisualBatches")
	check(batches.get_meta("baked_cells",0)==data.cells.size() and data.cells.size()>0,"Temple cache miss")
	var inverse=batches.global_transform.affine_inverse()
	var instances:=0
	for key in data.cells:
		var drawing=batches.get_node(key)
		var multi:MultiMesh=drawing.multimesh
		var reference:MultiMesh=live.get_node(town.get_path_to(drawing)).multimesh
		check(multi.instance_count==reference.instance_count,key+" count")
		compare_mesh(multi.mesh,reference.mesh,key)
		for i in multi.instance_count:
			var visual=town.get_node(data.cells[key].paths[i])
			check(not visual.visible and visual.mesh==multi.mesh,key+" duplicate kit")
			var tr:Transform3D=inverse*visual.global_transform
			check(multi.custom_aabb.grow(.001).encloses(tr*multi.mesh.get_aabb()),key+" bounds")
			if DisplayServer.get_name()!="headless":
				check(multi.get_instance_transform(i).is_equal_approx(tr),key+" buffer")
			instances+=1
	# Validate that hand-edited placements fall back without hiding source meshes.
	var cell=data.cells.values()[0]
	for path in cell.paths:
		var part=town.get_node(path)
		part.mesh=load(cell.mesh)
		part.show()
	check(Static.match_sources(town,cell,inverse).size()==cell.paths.size(),"Recognise original layout")
	town.get_node(cell.paths[0]).position.x+=.25
	check(Static.match_sources(town,cell,inverse).is_empty(),"Reject moved temple kit")
	for path in data.inn.paths.values():frame.get_node(path).show()
	var moved=frame.get_node(data.inn.paths[1])
	moved.position.x+=.25
	check(not Static.install_inn(frame,town.weather,data.inn) and moved.visible,"Reject moved inn kit")
	print("Inn sources ",data.inn.parts.size()," temple batches ",data.cells.size()," instances ",instances)

func run():
	var scene=load("res://scenes/main.tscn")
	var town=scene.instantiate()
	root.add_child(town)
	var data=town.get_node("Town/Terraces").baked.get("static",{})
	check(not data.is_empty(),"Run tools/bake_streets.gd before the static check")
	if data:
		var live=scene.instantiate()
		live.set_meta("bake_static",true)
		root.add_child(live)
		compare_town(town,live,data)
		live.queue_free()
	town.queue_free()
	await process_frame
	OS.delay_msec(400)
	print("Static batches failures ",failures)
	quit(int(failures>0))
