extends Node3D
## South approach, wet gorge and enclosing ridges. Coordinates follow town.tscn.
const FIELD = preload("res://terrain/landform.gd")
const DRESSING = preload("res://terrain/ridge_dressing.gd")
@export var use_terrain_3d := true
var terrain: Node3D
const TREE = preload("res://addons/procedural_trees/detailed_tree.gd")
@export_group("Procedural trees")
@export var forest_seed := 93712
@export var colour_seed := 212
@export_range(0.0, 2.0, .05) var ridge_density := 1.0
@export_range(0.0, 1.0, .05) var dead_fraction := .22
var ridge_meshes := {}
const SPAN = preload("res://scenes/parts/bridges/bridge_span.tscn")
const RAIL = preload("res://scenes/parts/bridges/bridge_rail.tscn")
const ABUTMENT = preload("res://scenes/parts/bridges/bridge_abutment.tscn")
const LAMP = preload("res://scenes/parts/props/lantern.tscn")
const START_Z := 104.0
const ROAD_WIDTH := 3.6
var fallback := FIELD.new()
const LAKE=preload("res://terrain/north_lake.gd")
const NORTH_BANK := -51.0
const SOUTH_BANK := 15.0

var rng := RandomNumberGenerator.new()
var ground := SurfaceTool.new()
const RIVER = preload("res://addons/river_water/river.gd")
var main_river: RIVER
var tributary: RIVER
var stone_finish=preload("res://terrain/stone/wet.gd").make(false,Color("968d79"))
var path := SurfaceTool.new()
var stone := SurfaceTool.new()
var checkpoints:=preload("res://addons/story_runtime/checkpoints.gd").new()
var phase:="approach"
var last_safe := Vector3.ZERO
var woods := Node3D.new()

static func lane(z: float) -> float:
	return FIELD.lane(z)

static func grade(z: float) -> float:
	return FIELD.grade(z)

func river(z: float) -> float:
	return FIELD.river(z)

func margin(x: float,z: float) -> float:
	return FIELD.margin(x,z)

func height(x: float, z: float) -> float:
	if terrain:
		return terrain.data.get_height(Vector3(x,0,z))
	return LAKE.ground(x,z,fallback.height(x,z)) if LAKE.cleared(x,z) else fallback.height(x,z)

# Keep procedural rocks and tree crowns out of the south approach houses.
func reserved_ground(x:float,z:float,pad:=0.)->bool:
	if LAKE.cleared(x,z,pad):return true
	if z<16. or z>30.:return false
	for lot in preload("res://terrain/plan.gd").BUILDINGS:
		if not lot.has("front") or lot.front[1]<10.:continue
		var local=Vector2(x-lot.front[0],z-lot.front[1]).rotated(deg_to_rad(lot.yaw))
		if absf(local.x)<lot.width*.5+pad and local.y> -pad and local.y<lot.depth+pad:return true
	return false

func _ready() -> void:
	rng.seed = 17409
	woods.name = "RidgeForest"
	add_child(woods)
	for surface in [ground, path, stone]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
	if use_terrain_3d and ClassDB.class_exists("Terrain3D"):
		terrain = load("res://terrain/foothills.tscn").instantiate()
		terrain.clipmap_target = self
		add_child(terrain)
		var slopes := DRESSING.new()
		slopes.name = "Slopes"
		add_child(slopes)
		# Scatter against the original slopes to preserve the random sequence elsewhere.
		slopes.exclusion=reserved_ground
		slopes.populate(terrain,forest_seed,ridge_density,colour_seed)
		LAKE.carve(terrain)
	else:
		if use_terrain_3d:
			push_warning("Terrain3D unavailable. Using the original valley mesh.")
		build_basin()
		finish(ground, "Gorge", true)
	build_road()
	build_bridge()
	finish(path, "PilgrimRoad", true)
	finish(stone, "Waystones", false)
	build_water()
	plant()
	var lake=preload("res://scripts/world/north_lake.gd").new()
	lake.name="NorthLake"
	add_child(lake)
	lake.build(self)
	last_safe = Vector3(lane(START_Z), grade(START_Z)+.18, START_Z)
	checkpoints.remember(last_safe,phase)

func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	for tri in [[a,b,c],[a,c,d]]:
		surface.set_color(tint.darkened(rng.randf_range(0, .14)))
		for p: Vector3 in tri:
			surface.add_vertex(p)

func finish(surface: SurfaceTool, title: String, solid: bool) -> void:
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .96
	if title == "Gorge":material=preload("res://terrain/soil/maps.gd").fallback()
	if title == "Waystones":material=stone_finish
	if title == "PilgrimRoad":
		material=preload("res://terrain/stone/wet.gd").make(true,Color("988e7c"))
	surface.set_material(material)
	surface.generate_normals()
	var model := MeshInstance3D.new()
	model.name = title
	model.mesh = surface.commit()
	add_child(model)
	if solid:
		model.set_meta("module_id", "earth")
		model.create_trimesh_collision()
		var shape := model.get_child(0).get_child(0) as CollisionShape3D
		shape.shape.backface_collision = true

func build_basin() -> void:
	var prev: Array[Vector3] = []
	var rows := range(-150, -66, 4) + range(-66, 144, 2) + range(144, 232, 4)
	rows.append_array([-51, 15, 31, 33, 38, 39])
	rows.sort()
	for z: int in rows:
		var row: Array[Vector3] = []
		var center := river(z)
		# Match the exact town quay widths. Bend just the columns near the water.
		for u: float in range(-176,-34,5) + range(-34,4,2) + [4,5,8,11,12,13,14,15] + range(16,154,2) + range(154,244,5):
			var x := u + (center-8) * (1.0-smoothstep(4, 50, absf(u-8)))
			row.append(Vector3(x,height(x,z),z))
		if prev:
			for i in range(1,row.size()):
				var a := prev[i-1]
				var b := prev[i]
				var c := row[i]
				var d := row[i-1]
				var mid := (a+b+c+d)*.25
				var banks = fallback.terraces.banks(mid.z)
				if mid.z > NORTH_BANK and mid.z < SOUTH_BANK and mid.x > banks.x and mid.x < banks.y:
					continue
				var steep := maxf(absf(a.y-c.y),absf(b.y-d.y))
				var tint := Color("374438") if steep < 1.1 else Color("343f41")
				if steep < .45 and mid.z > 18:
					tint = Color("535039")
				quad(ground,a,b,c,d,tint)
		prev = row

func build_water() -> void:
	# Remove all static tiles before town.gd batches repeated meshes.
	for part in get_node("../Town/GroundAndWater").get_children():
		var module = part.get_meta("module_id","")
		if module in ["bridge_span","bridge_rail","bridge_abutment"]:
			var edges = fallback.terraces.banks(-22.5)
			part.position.x = edges.x if part.position.x<8 else edges.y
			if module != "bridge_abutment":
				# Bake the new span into collision vertices, never stretch a physics body.
				var ratio = (edges.y-edges.x)/7.
				for mesh in part.find_children("*","MeshInstance3D",true,false):
					mesh.scale.x *= ratio
					mesh.position.x *= ratio
				for col in part.find_children("*","CollisionShape3D",true,false):
					col.shape = col.shape.duplicate()
					if col.shape is BoxShape3D:
						col.position.x *= ratio
						var along = col.basis.x * Vector3(ratio,1,1)
						col.shape.size.x *= along.length()
						col.rotation.z = atan2(along.y,along.x)
						continue
					var pts = col.shape.points
					for k in pts.size(): pts[k].x *= ratio
					col.shape.points = pts
		if module == "river":
			part.get_parent().remove_child(part)
			part.queue_free()
	main_river = RIVER.new()
	main_river.name = "MainRiver"
	main_river.cross_section = 1
	main_river.deep=Color("122826")
	main_river.shallow=Color("374d43")
	main_river.width = 16.
	main_river.mouth_center = Vector2(12.2,35.5)
	main_river.mouth_radius = 4.45
	main_river.curve = Curve3D.new()
	var distances := {}
	for z in range(-150,229):
		main_river.curve.add_point(Vector3(river(z),-.89,z))
		if z >= -108 and z <= 20:
			distances[z] = main_river.curve.get_baked_length()
	var profile := Curve.new()
	profile.max_value=5.
	profile.add_point(Vector2(0,1))
	for z in distances:
		var banks = fallback.terraces.banks(z)
		var span = 2.*maxf(8.-banks.x,banks.y-8.)+1.6
		var ratio := lerpf(1.,span/16.,smoothstep(-56,-51,z)*(1.-smoothstep(15,20,z)))
		if z< -53:ratio=maxf(ratio,(LAKE.radius(z)+2.4)/8.)
		profile.add_point(Vector2(distances[z]/main_river.curve.get_baked_length(),ratio))
	profile.add_point(Vector2(1,1))
	main_river.width_profile = profile
	add_child(main_river)
	var edges=fallback.terraces.banks(-22.5)
	var obstacles=[Vector3(edges.x,-22.5,1.45),Vector3(edges.y,-22.5,1.45)]
	for post in [9.2,12.8]:
		for z in [-32.,-27.]:obstacles.append(Vector3(post,z,.23))
	main_river.bake_obstacles(Rect2(-1,-34,19,22),obstacles,Vector2.DOWN)
	tributary = RIVER.new()
	tributary.name = "SouthFork"
	tributary.width = 9.0
	tributary.speed = .36
	tributary.amplitude = .019
	tributary.curve = Curve3D.new()
	tributary.curve.add_point(Vector3(-16,-.89,35.5))
	tributary.curve.add_point(Vector3(12.2,-.89,35.5))
	add_child(tributary)

func point(z: float, side: float, y: float) -> Vector3:
	return Vector3(lane(z)+side,grade(z)+y,z)

func build_road() -> void:
	# A separate seed keeps all pre-existing terrain and forest instances stable.
	var litter=preload("res://scenes/parts/joinery/timber.gd").new()
	var edge_rng=RandomNumberGenerator.new()
	edge_rng.seed=20511
	for z in range(15,115):
		# The town ribbon now owns the first nine metres. Preserve planting RNG.
		if z<24:
			for i in 8:rng.randf()
			continue
		if z >= 32 and z < 39:
			continue
		var w := ROAD_WIDTH*.5
		quad(path,point(z,-w,.043),point(z,w,.043),point(z+1,w,.043),point(z+1,-w,.043),Color("655944"))
		for side: int in [-1,1]:
			for j in 12:
				var t=z+edge_rng.randf()
				var offset=side*edge_rng.randf_range(1.57,2.38)
				var loc=point(t,offset,.0)
				loc.y=height(loc.x,loc.z)
				if absf(offset)<w:loc.y=maxf(loc.y,grade(t)+.047)
				if not is_finite(loc.y):continue
				var size=edge_rng.randf_range(.034,.14)
				var rot=Basis(Vector3.UP,edge_rng.randf()*TAU)
				var a=rot.x*size
				var b=rot.z*size*.46
				var color=["645445","746249","514537","885c31","646047"][edge_rng.randi_range(0,4)]
				litter.quad(loc-a,loc+b,loc+a,loc-b,color)
				litter.quad(loc-a,loc+Vector3.UP*size*.29,loc+a,loc+b,color)
			var edge := side * rng.randf_range(1.35,1.65)
			quad(stone,point(z,edge,.056),point(z,edge+.21,.056),
				point(z+.92,edge+.21,.056),point(z+.92,edge,.056),Color("58564b"))
	var flecks=MeshInstance3D.new()
	flecks.mesh=litter.finish()
	flecks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flecks)
	for z in [22, 43, 62, 83, 101]:
		var side := 2.24 if z%2 else -2.24
		var pos := point(z,side,0)
		block(pos+Vector3.UP*.04,Vector3(.71,.24,.71))
		block(pos+Vector3.UP*.32, Vector3(.52,.72,.52))
		block(pos+Vector3.UP*.75, Vector3(.68,.14,.68))
		place(LAMP,pos+Vector3.UP*1.13)
		var light := OmniLight3D.new()
		add_child(light)
		light.position = pos+Vector3.UP*1.35
		light.light_color = Color("ffb266")
		light.omni_range = 5.0
		light.light_energy = 1.4
		light.set_meta("ambient_flame",true)
	# The town marker faces the approaching traveller.
	var base := point(48,-2.48,0)
	block(base+Vector3.UP*.14,Vector3(1.25,.34,.85))
	block(base+Vector3.UP*1.38,Vector3(.89,2.25,.48))
	block(base+Vector3.UP*2.52,Vector3(1.04,.14,.64))
	var nameplate := Label3D.new()
	nameplate.text = "歸\n燈\n鎮"
	nameplate.font_size = 92
	nameplate.pixel_size = .005
	nameplate.modulate = Color("321d17")
	nameplate.outline_size = 0
	nameplate.shaded = true
	add_child(nameplate)
	nameplate.position = base+Vector3(0,1.44,.248)

func block(at: Vector3, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = stone_finish
	var body := MeshInstance3D.new()
	body.mesh = mesh
	add_child(body)
	body.position = at
	body.create_trimesh_collision()

func place(scene: PackedScene, at: Vector3, yaw := 0.0) -> Node3D:
	var item: Node3D = scene.instantiate()
	woods.add_child(item)
	item.position = at
	item.rotation.y = yaw
	return item

func build_bridge() -> void:
	# Rotate the original modular bridge as a unit over the side channel.
	var start := Vector3(1,0,32)
	place(SPAN,start,-PI/2)
	place(ABUTMENT,start,-PI/2)
	place(ABUTMENT,Vector3(3.5,0,39),PI/2)
	for dx in [.085,2.415]:
		place(RAIL,start+Vector3.RIGHT*dx,-PI/2)

func plant() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = forest_seed
	# Ridge trees share a small library, batched by variant and spatial cell.
	# They need no individual bodies outside the playable area.
	for i in range(0 if terrain else int(1750*ridge_density)):
		var x := random.randf_range(-42,158)
		var z := random.randf_range(-82,132)
		var d := margin(x,z)
		if d < 2.5 or d > 26 or absf(x-river(z)) < 6:
			continue
		var variant := random.randi_range(0,11)
		if not ridge_meshes.has(variant):
			ridge_meshes[variant] = preload("town_trees.gd").ridge(hash([forest_seed,variant]),colour_seed)
		if LAKE.cleared(x,z):
			random.randf()
			random.randf()
			continue
		var tree := Node3D.new()
		tree.set_meta("module_id","ridge_%d" % variant)
		woods.add_child(tree)
		tree.position = Vector3(x,height(x,z)-.45,z)
		tree.rotation.y = random.randf()*TAU
		tree.scale = Vector3.ONE*random.randf_range(.95,1.73)
		var visual := MeshInstance3D.new()
		visual.name = "Visual"
		visual.mesh = ridge_meshes[variant]
		tree.add_child(visual)
	# Independent stream keeps close trees stable when changing ridge density.
	random.seed = hash([forest_seed,"road"])
	for station in range(21,114,3):
		for side: int in [-1,1]:
			var z := station + random.randf_range(-1.14,1.14)
			if (z > 28 and z < 42) or random.randf()<.13:
				continue
			var x := lane(z)+side*random.randf_range(3.95,7.2)
			var y := height(x,z)
			if y < 0 or absf(x-river(z)) < 5.5:
				continue
			var bare := random.randf() < dead_fraction
			var kind := TREE.Species.LOCUST if bare else TREE.Species.PINE
			var angle := random.randf()*TAU
			if reserved_ground(x,z,2.5):continue
			var trunk := StaticBody3D.new()
			woods.add_child(trunk)
			trunk.position = Vector3(x,y-.18,z)
			trunk.rotation.y = angle
			var shape := CylinderShape3D.new()
			shape.radius = .27 if bare else .21
			shape.height = 2.1
			var collider := CollisionShape3D.new()
			collider.shape = shape
			collider.position.y = 1.05
			trunk.add_child(collider)
			var model := MeshInstance3D.new()
			preload("res://scripts/world/town_trees.gd").assign(model,kind,hash([forest_seed,station,side]),colour_seed)
			model.position.y=-.12
			if not bare:
				# Vary the stand without changing the seeded placement stream.
				var h=hash([station,side,forest_seed])
				model.scale=Vector3(.89+(h%25)*.01,.91+((h>>8)%22)*.01,.94+((h>>16)%16)*.01)
			trunk.add_child(model)
	replace_town_trees()

func replace_town_trees() -> void:
	# Retain the authored positions and colliders. Unique IDs keep the static
	# batcher from replacing all differently shaped trees with its first mesh.
	var kinds := {"tree":TREE.Species.PINE, "tree_black_pine":TREE.Species.PINE,
		"tree_ginkgo":TREE.Species.GINKGO, "tree_dead_locust":TREE.Species.LOCUST,
		"tree_willow":TREE.Species.WILLOW}
	for model: MeshInstance3D in get_node("../Town").find_children("Visual","MeshInstance3D",true,false):
		var part := model.get_parent() as Node3D
		var key := String(part.get_meta("module_id",""))
		if not kinds.has(key):
			continue
		var tree_seed := hash([forest_seed,key,part.global_position])
		preload("res://scripts/world/town_trees.gd").assign(model,kinds[key],tree_seed,colour_seed)
		model.scale = Vector3(.82,.93,.82)
		part.set_meta("module_id","town_tree_%d" % tree_seed)

# Deep water and inaccessible ridge tops share the same recovery mechanism.
# Do not clear the player's journal or replay the opening on a fall.
func check_bounds(player: CharacterBody3D) -> void:
	var p := player.position
	var distance := -1. if LAKE.inside(p) else margin(p.x, p.z)
	if p.y < -.92:
		if p.z > 31 and p.z < 40 and p.x < 12.2:
			tributary.ripple(p)
		elif absf(p.x-river(p.z)) < 8 or (p.z< -53. and LAKE.shore(p.x,p.z)<1.):
			main_river.ripple(p)
	# The upper pools sit well above the main river's recovery plane.
	var underwater := false
	if p.x>10 and p.z<14:
		var brook:Vector3=fallback.terraces.nearest(Vector2(p.x,p.z),fallback.terraces.stream,false)
		underwater=brook.x<0 and p.y<brook.y-.28
	if p.y < -.92 or distance > 6.5 or underwater:
		var probe:=func(point:Vector3):
			return checkpoints.clear_at(player,player.capsule,player.body.position,point)
		var safe:=checkpoints.recover(phase,player.spawn,probe)
		if safe.is_finite():
			last_safe=safe
			player.reset_at(safe)
		else:
			push_error("No valid recovery point for "+phase)
	elif player.is_on_floor() and distance < -.5 and p.y >= -.18 and player.get_floor_normal().y > .94:
		checkpoints.remember(p+Vector3.UP*.06,phase)
		last_safe=checkpoints.history.back().point
