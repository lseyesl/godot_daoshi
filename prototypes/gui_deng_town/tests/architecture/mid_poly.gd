extends SceneTree
## Also runs when just one plugin directory is installed in an empty project.
func _initialize():
	call_deferred("run")

func stats(n):
	var total := 0
	var shapes := 0
	var geometry := []
	var children = [n] if n is MeshInstance3D else n._output.get_children()
	for child in children:
		var mesh:Mesh
		var copies := 1
		if child is MeshInstance3D: mesh=child.mesh
		if child is MultiMeshInstance3D:
			mesh=child.multimesh.mesh
			copies=child.multimesh.instance_count
			geometry.append(hash(child.multimesh.buffer))
		if not mesh: continue
		var points=mesh.get_faces()
		for p in points: assert(p.is_finite())
		total+=points.size()/3*copies
		geometry.append(hash(points))
	if not n is MeshInstance3D:
		shapes=n._output.find_children("*","CollisionShape3D",true,false).size()
	return [total,shapes,hash(geometry)]

func run():
	var packages := OS.get_cmdline_user_args()
	if packages.is_empty(): packages=PackedStringArray(["buildings","roofs","paths","rocks","scatter","paint"])
	for name in packages:
		if name=="paint":
			var colors=load("res://addons/art_style/painted.gd").mid_palette()
			assert(colors.size()==6)
			for mat in colors.values(): assert(mat.get_shader_parameter("strokes").get_width()>0)
			print("PASS shared palette")
			continue
		var node=load("res://addons/procedural_%s/%s.gd"%[name,"scatter" if name=="scatter" else name.trim_suffix("s")]).new()
		root.add_child(node)
		await process_frame
		await process_frame
		assert(not node.mid_poly)
		var old=stats(node)
		node.mid_poly=true
		await process_frame
		var high=stats(node)
		assert(high[0]>0 and high[2]!=old[2] and high[1]==old[1])
		if name=="roofs": assert(high[0]<old[0])
		var scene := PackedScene.new()
		assert(scene.pack(node)==OK)
		var file="user://mid_"+name+".tscn"
		assert(ResourceSaver.save(scene,file)==OK)
		node.free()
		node=ResourceLoader.load(file,"",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
		root.add_child(node)
		await process_frame
		await process_frame
		assert(node.mid_poly and stats(node)==high)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		node.mid_poly=false
		await process_frame
		assert(stats(node)==old)
		node.mid_poly=true
		await process_frame
		assert(stats(node)==high)
		if name=="scatter":
			for kind in 4:
				node.cover=kind
				await process_frame
				var before=stats(node)
				node.rebuild()
				assert(stats(node)==before)
			var custom=BoxMesh.new()
			node.meshes.assign([custom])
			node.rebuild()
			assert(node._output.get_child(0).multimesh.mesh==custom)
		if name=="rocks":
			for kind in 4:
				node.form=kind
				var detail=stats(node)
				node.refresh()
				assert(stats(node)==detail)
		if name=="paths":
			node.curve.set_point_position(1,Vector3(1,1,8))
			node.stairs=true
			var other=node.get_script().new()
			other.priority=5
			other.position=Vector3(-3,.45,4)
			other.rotation.y=PI/2.
			root.add_child(other)
			await process_frame
			node.rebuild()
			assert(not node._cuts.is_empty())
			var collision=node._faces.duplicate()
			node.mid_poly=false
			node.rebuild()
			assert(not collision.is_empty() and node._faces==collision)
			other.free()
		if name=="roofs":
			for form in 5:
				node.form=form
				await process_frame
				var full=stats(node)
				node.damage=.53
				await process_frame
				assert(stats(node)[0]<full[0])
				node.damage=.08
				await process_frame
				assert(stats(node)==full)
		print("PASS ",name," ",old," -> ",high)
		node.free()
	quit()
