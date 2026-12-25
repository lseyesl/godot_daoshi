extends Node3D
const ROCK = preload("res://addons/procedural_rocks/rock.gd")
const FIELD = preload("landform.gd")
const CLIFF_START := 24
var exclusion:Callable
var feet := {}
var batches := {}
var meshes := {}
var obstacles := StaticBody3D.new()

func populate(terrain: Node3D, key: int, density: float, colour_seed := 212) -> void:
	obstacles.name = "TrailRocks"
	add_child(obstacles)
	var gen := RandomNumberGenerator.new()
	gen.seed = key
	for i in 16:
		meshes[i] = ROCK.build(i%3,gen.randi(),Vector3.ONE,.28 if i%3==2 else gen.randf_range(.35,.95))
	for i in 8:
		meshes[i+16] = preload("res://scripts/world/town_trees.gd").ridge(gen.randi(),colour_seed)
	place_cliffs(terrain,key)
	gen.seed = hash([key,"trail"])
	for i in 360:
		var z := gen.randf_range(18,117)
		if z>30 and z<41:
			continue
		var side := 1 if gen.randf()>.5 else -1
		var x := FIELD.lane(z)+side*gen.randf_range(4.7,12.)
		var big := absf(x-FIELD.lane(z))>7.4
		var s := gen.randf_range(1.,3.8) if big else gen.randf_range(.25,1.3)
		scatter(terrain,Vector3(x,0,z),gen.randi_range(0,4)*3+(0 if big else 1),gen.randf()*TAU,Vector3(s,s*1.42,s))
	for i in 290:
		var z := gen.randf_range(-88,112)
		if z > -53 and z < 20 or z > 30 and z < 41:
			continue
		var x := FIELD.river(z)+(1 if gen.randf()>.5 else -1)*gen.randf_range(4.5,6.2)
		if absf(x-FIELD.lane(z))<4:
			continue
		var s := gen.randf_range(.5,2.6)
		scatter(terrain,Vector3(x,0,z),gen.randi_range(0,4)*3+2,gen.randf()*TAU,Vector3(s,s,s))
	gen.seed = hash([key,"pines"])
	var stems := {}
	var grove := FastNoiseLite.new()
	grove.seed = key
	grove.frequency = .038
	for i in int(10100*density):
		var p := Vector3(gen.randf_range(-86.,202.),0,gen.randf_range(-125.,164.))
		if FIELD.margin(p.x,p.z)<3. or absf(p.x-FIELD.river(p.z))<6.:
			continue
		var normal: Vector3 = terrain.data.get_normal(p)
		if not normal.is_finite() or normal.y < .71 or terrain.data.get_height(p)>70:
			continue
		if gen.randf() > lerpf(.26,1.,smoothstep(-.48,.16,grove.get_noise_2d(p.x,p.z))):
			continue
		if not reserve_root(stems, p):
			continue
		scatter(terrain,p,gen.randi_range(16,23),gen.randf()*TAU,Vector3.ONE*gen.randf_range(.68,1.56))
	# Sparse variations share a draw per cell and finish. Keep dense stands
	# instanced and leave the cliff batches intact for terrain validation.
	var sparse:={}
	for cell: Vector3i in batches:
		if cell.y<16 and batches[cell].size()<=4:
			var finish=int(cell.y%3==2)
			var group=Vector3i(cell.x,finish,cell.z)
			if not sparse.has(group):
				var tool=SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				tool.set_material(meshes[cell.y].surface_get_material(0))
				sparse[group]=tool
			for placement in batches[cell]:
				sparse[group].append_from(meshes[cell.y],0,placement)
			continue
		var draw := MultiMeshInstance3D.new()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = meshes[cell.y]
		multi.instance_count = batches[cell].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i,batches[cell][i])
		draw.multimesh = multi
		add_child(draw)
	for tool in sparse.values():
		var patch=MeshInstance3D.new()
		patch.mesh=tool.commit()
		add_child(patch)
	batches.clear()

func scatter(terrain: Node3D,p: Vector3,id: int,yaw: float,size: Vector3) -> void:
	if exclusion.is_valid() and exclusion.call(p.x,p.z,maxf(size.x,size.z)*.65):return
	p.y = terrain.data.get_height(p)
	if not is_finite(p.y):
		return
	var placement := Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),p)
	if id >= CLIFF_START:
		for v: Vector3 in feet[id]:
			var base := placement*v
			var ground: float = terrain.data.get_height(base)
			if not is_finite(ground) or ground < base.y+.45:
				return
	var cell := Vector3i(floori(p.x/64),id,floori(p.z/64))
	if not batches.has(cell):
		batches[cell] = []
	batches[cell].append(placement)
	if id < 16 and size.y > .65 and FIELD.margin(p.x,p.z) < 8.:
		# Bake the nonuniform scale into the hull instead of scaling a physics body.
		var hull := ConvexPolygonShape3D.new()
		var vertices: PackedVector3Array = meshes[id].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		hull.points = Transform3D(placement.basis,Vector3.ZERO) * vertices
		var hit := CollisionShape3D.new()
		hit.position = p
		hit.shape = hull
		obstacles.add_child(hit)

# Search across batch boundaries so adjacent cells cannot double plant.
const ROOT_SPACING := 2.85
func reserve_root(stems: Dictionary, p: Vector3) -> bool:
	var point := Vector2(p.x,p.z)
	var cell := Vector2i((point/ROOT_SPACING).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			for other: Vector2 in stems.get(cell+Vector2i(x,y),[]):
				if point.distance_squared_to(other) < ROOT_SPACING*ROOT_SPACING:
					return false
	if not stems.has(cell):
		stems[cell] = []
	stems[cell].append(point)
	return true

# Estimate the prevailing slope across a rock, ignoring single-texel bumps.
func place_cliffs(terrain: Node3D, key: int) -> void:
	var gen := RandomNumberGenerator.new()
	gen.seed = hash([key,"cliffs"])
	for i in 12:
		var id := CLIFF_START+i
		meshes[id] = ROCK.build(3,gen.randi(),Vector3.ONE,gen.randf_range(.03,.24))
		# Cache the bottom ring once per template, not per instance.
		var vertices: PackedVector3Array = meshes[id].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var ring := PackedVector3Array()
		for v in vertices:
			if v.y < -.7 and not ring.has(v):
				ring.append(v)
		feet[id] = ring
	var data = terrain.data
	for i in 1050:
		var centre := Vector3(gen.randf_range(-69,177),0,gen.randf_range(-107,148))
		var margin := FIELD.margin(centre.x,centre.z)
		if margin < 10 or margin > 57:
			continue
		var fall := Vector3(
			data.get_height(centre-Vector3.RIGHT*3)-data.get_height(centre+Vector3.RIGHT*3),0,
			data.get_height(centre-Vector3.BACK*3)-data.get_height(centre+Vector3.BACK*3))
		if not fall.is_finite() or fall.length() < 3.1:
			continue
		var downhill := fall.normalized()
		var tangent := Vector3.UP.cross(downhill)
		var yaw := atan2(downhill.x,downhill.z)+gen.randf_range(-.28,.28)
		var scale := gen.randf_range(3.4,8.9)
		var aspect := gen.randf_range(.57,1.16)
		for j in gen.randi_range(2,5):
			var offset := ((j+1)>>1) * (1 if j%2 else -1)
			var p := centre + tangent*offset*scale*.46 + downhill*gen.randf_range(-1.2,1.2)
			var w := scale*gen.randf_range(.78,1.17)/(1.+.28*absf(offset))
			var depth := w*gen.randf_range(.38,.7)
			var h := maxf(w*aspect*gen.randf_range(.61,1.2),depth*.92)
			if FIELD.margin(p.x,p.z)<maxf(9.,w) or absf(p.x-FIELD.river(p.z))<7.+w*.65:
				continue
			scatter(terrain,p,gen.randi_range(CLIFF_START,CLIFF_START+11),yaw+gen.randf_range(-.16,.16),Vector3(w,h,depth))
