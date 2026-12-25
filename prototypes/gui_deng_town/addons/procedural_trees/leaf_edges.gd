@tool
extends RefCounted
## One candidate per occupied leaf cell, chosen on the open side of the crown.
const STEPS := [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.UP,Vector3i.DOWN,Vector3i.FORWARD,Vector3i.BACK]
const LIMIT := 750
const PIVOT := .105

static func compute(data:Array, species:int, density:float, scale:float) -> Array:
	if species not in [0,1,2] or density<=0.: return []
	var pos:PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var tags:PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	var colors:PackedColorArray = data[Mesh.ARRAY_COLOR]
	var size:float = [.34,.44,.36][species]
	var cells := {}
	for i in pos.size():
		if tags[i].x<1.5 or (tags[i].x>=4. and species!=1): continue
		var key := Vector3i((pos[i]/size).floor())
		if not cells.has(key) or uv[i].length_squared()>uv[cells[key]].length_squared():
			cells[key] = i
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_custom_format(0,SurfaceTool.CUSTOM_RGBA_FLOAT)
	var count := 0
	# Prioritize the exposed cells across the entire tree before imposing the cap.
	# Otherwise the last branches in generator order lose all their leaves.
	var candidates := []
	for key:Vector3i in cells:
		var open := Vector3.ZERO
		var neighbors := 0
		for delta:Vector3i in STEPS:
			if cells.has(key+delta): neighbors += 1
			else: open += Vector3(delta)
		if neighbors==6: continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([key,species,647])
		var priority := rng.randf()/(1.-.085*neighbors)
		if priority <= density:
			candidates.append([priority,key,open])
	candidates.sort_custom(func(a,b): return a[0]<b[0])
	for entry in candidates:
		var key:Vector3i = entry[1]
		var open:Vector3 = entry[2]
		var i:int = cells[key]
		var p := pos[i]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([key,species,247])
		var radial := Vector3(uv[i].x,0,uv[i].y)
		var dir := (radial+open*.35).normalized()
		if dir.length_squared()<.01: dir = Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
		dir.y = rng.randf_range(-.21,.65) if species==0 else rng.randf_range(-.8,.75)
		if species==2: dir.y = rng.randf_range(-3.8,-1.8)
		if dir.length_squared()<.001: dir = Vector3.RIGHT
		dir = dir.normalized()
		var axis := dir.cross(Vector3.UP)
		if axis.length_squared()<.001: axis = Vector3.RIGHT
		axis = axis.normalized().rotated(dir,rng.randf_range(-1.35,1.35))
		var length := scale*rng.randf_range(.69,1.2)*float([.53,.76,.86][species])
		var aspect:float = [.85,.89,.56][species]
		var drop := maxf(dir.y*PIVOT,-dir.y*(1.-PIVOT))+.5*aspect*absf(axis.y)
		length = minf(length,(p.y-.04)/maxf(.01,drop))
		if length<.16: continue
		var tile := Vector2(rng.randi_range(0,3),species)
		var width := length*aspect
		surface.set_color(colors[i])
		surface.set_normal(Vector3(uv[i].x,.42+tags[i].y,uv[i].y).normalized())
		for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			surface.set_uv((tile+v)/Vector2(4,3))
			surface.set_uv2(Vector2(3.,clampf(tags[i].y+.075*v.y,0.,1.)))
			surface.set_custom(0,Color(p.x,p.y,p.z,v.y-PIVOT))
			surface.add_vertex(p+dir*length*(v.y-PIVOT)+axis*width*(v.x-.5))
		for k in [0,1,2,0,2,3]: surface.add_index(count*4+k)
		count += 1
		if count>=ceili(LIMIT*density): break
	return surface.commit_to_arrays() if count>0 else []

static func append(mesh:ArrayMesh, arrays:Array):
	if arrays.is_empty(): return
	var mat := ShaderMaterial.new()
	mat.shader = preload("sprays.gdshader")
	for param in ["shade","middle","light","species","bands","wind_strength","wind_direction"]:
		mat.set_shader_parameter(param,mesh.surface_get_material(0).get_shader_parameter(param))
	mat.set_shader_parameter("ink_sprig",preload("ink_sprig.svg"))
	mat.set_shader_parameter("atlas",preload("sprays.png"))
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.surface_set_material(1,mat)
