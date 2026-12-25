extends SceneTree
## godot --headless --script tools/art_validation/vegetation/bake_masters.gd
## Append -- --check-only to verify the shipped resources without the generator.
const Catalog = preload("res://scripts/world/masters/catalog.gd")

func _initialize():
	call_deferred("_run")

func _run():
	if "--check-only" not in OS.get_cmdline_user_args():
		if not _bake():
			quit(1)
			return
	if not _check():
		push_error("Baked tree catalog verification failed")
		quit(1)
		return
	print("PASS four species, descending geometry, hysteresis, reuse and wind isolation")
	quit()

func _bake() -> bool:
	var generator := load("res://scripts/world/masters/specimen.gd") as Script
	if not generator or not generator.can_instantiate(): return false
	if DirAccess.make_dir_recursive_absolute(Catalog.DIRECTORY) != OK: return false
	for kind in Catalog.NAMES.size():
		var levels: Array[ArrayMesh] = []
		for level in Catalog.DISTANCES.size()+1:
			var mesh: ArrayMesh = generator.make(kind, level)
			if not mesh or not mesh.get_surface_count(): return false
			if kind==1:mesh=preload("res://scripts/world/masters/scholar.gd").fit(mesh)
			levels.append(mesh)
		var pack := Resource.new()
		pack.set_meta("levels", levels)
		var path: String = Catalog.DIRECTORY + Catalog.NAMES[kind] + ".res"
		var err := ResourceSaver.save(pack, path, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			push_error(path + ": " + error_string(err))
			return false
	return true

func _check() -> bool:
	var a := Catalog.new()
	var b := Catalog.new()
	root.add_child(a)
	root.add_child(b)
	a.position = Vector3(12, 0, 5)
	b.strength(.3)
	for kind in Catalog.NAMES.size():
		var levels := Catalog.load_levels(kind)
		if levels.size() != 4: return false
		var counts := []
		for mesh in levels:
			if not _validate_shape(mesh,levels[0],kind): return false
			var count := 0
			for s in mesh.get_surface_count():
				if not mesh.surface_get_material(s): return false
				count += maxi(mesh.surface_get_array_index_len(s), mesh.surface_get_array_len(s))/3
			counts.append(count)
		print(Catalog.NAMES[kind], " triangles ", counts)
		for i in 3:
			if counts[i] <= counts[i+1] or counts[i+1] <= 0: return false
		var tree := a.plant(kind, Transform3D.IDENTITY)
		var peer := a.plant(kind, Transform3D.IDENTITY)
		var other := b.plant(kind, Transform3D.IDENTITY)
		a.strength(1.2)
		for p in [[0.,0],[8.5,0],[9.1,1],[8.5,1],[18.5,1],[19.1,2],[18.5,2],
				[35.5,2],[36.1,3],[35.5,3],[34.9,2],[17.9,1],[7.9,0],[80.,3],[0.,0]]:
			var delta_eye := Vector3.RIGHT * float(p[0])
			a.update_view(a.global_position + delta_eye)
			b.update_view(b.global_position + delta_eye)
			if tree.mesh != levels[p[1]] or peer.mesh != tree.mesh or other.mesh != tree.mesh: return false
			for s in tree.mesh.get_surface_count():
				var material := tree.get_active_material(s) as ShaderMaterial
				if not material: continue
				if material != peer.get_active_material(s) or material == tree.mesh.surface_get_material(s): return false
				if not is_equal_approx(material.get_shader_parameter("wind_strength"), 1.2): return false
				if not is_equal_approx(other.get_active_material(s).get_shader_parameter("wind_strength"), .3): return false
		tree.free()
		peer.free()
		other.free()
	a.free()
	b.free()
	return true

# Bounds include the transparent borders on the brush cards. Compare model
# extents, not the enlarged culling bounds used for gusts.
func _validate_shape(mesh:ArrayMesh, reference:ArrayMesh, kind:int)->bool:
	var ratio=mesh.get_aabb().size/reference.get_aabb().size
	if not ratio.is_finite() or absf(ratio.y-1.)>.06 or maxf(absf(ratio.x-1.),absf(ratio.z-1.))>.18:
		push_error("Unexpected silhouette extent ratio %s" % ratio)
		return false
	var arrays=mesh.surface_get_arrays(0)
	var pinned=false
	var moving=false
	for i in mesh.surface_get_array_len(0):
		if not arrays[Mesh.ARRAY_VERTEX][i].is_finite():return false
		if not arrays[Mesh.ARRAY_NORMAL][i].is_normalized():return false
		if not is_equal_approx(arrays[Mesh.ARRAY_TEX_UV2][i].x,4.):continue
		var weight=arrays[Mesh.ARRAY_COLOR][i].a
		pinned=pinned or weight>.99
		moving=moving or weight<(.01 if kind==2 else .55)
	return pinned and moving
