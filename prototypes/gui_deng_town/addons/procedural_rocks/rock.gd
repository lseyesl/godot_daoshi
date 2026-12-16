@tool
extends MeshInstance3D

@export_enum("Slate ledge","Boulder","River stone","Cliff spur") var form := 0:
	set(value):
		form = value
		refresh()
@export var rock_seed := 172:
	set(value):
		rock_seed = value
		refresh()
@export var dimensions := Vector3(3,4,2):
	set(value):
		dimensions = value.abs().max(Vector3.ONE*.01)
		refresh()
@export_range(0,1,.01) var moss := .56:
	set(value):
		moss = value
		refresh()

@export var mid_poly := false:
	set(value):
		mid_poly = value
		refresh()

func _ready() -> void:
	refresh()

func refresh() -> void:
	if is_inside_tree():
		mesh = build(form,rock_seed,dimensions,moss,mid_poly)

static func face(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

static func build(kind: int, key: int, size: Vector3, cover: float, detailed := false) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .62 if kind==2 else .94
	st.set_material(mat)
	var cliff := kind == 3
	var sides := rng.randi_range(6,9)
	var outline: Array[Vector3] = []
	for j in sides:
		var t := TAU*(j+rng.randf_range(-.17,.17))/sides
		outline.append(Vector3(cos(t),0,sin(t))*rng.randf_range(.42,.59))
	var shear := Vector3(rng.randf_range(-.28,.28),0,rng.randf_range(-.19,.19))
	var widths: Array = [[1.08,1.,.91,.97,.82,.68],[.73,1.,.91,.56],[.63,.95,1.,.76,.43],[1.24,1.04,.9,.5]][kind]
	var heights: Array = [[-.36,.07,.4,.44,.77,.92],[-.32,.14,.54,.74],[-.27,.02,.18,.29,.36],[-1.56,-.14,.26,.58]][kind]
	var stone := Color("394448").lerp(Color("716e65"),rng.randf_range(.05,.84))
	# +Z points downhill. Recess the crest and extend the foot below the slope.
	var rake := 0.
	if cliff:
		widths[3] = rng.randf_range(.37,.78)
		shear = Vector3(rng.randf_range(-.36,.36),0,-rng.randf_range(.18,.42))
		rake = rng.randf_range(-.35,.35)
		stone = Color("48464a").lerp(Color("736960"),rng.randf())
	var cap := stone.lerp(Color("505831"),cover)
	var foot := Vector3(0,float(heights[0]),.06) if cliff else Vector3.DOWN*.38
	var prev: Array[Vector3] = []
	for layer in heights.size():
		var ring: Array[Vector3] = []
		for dir in outline:
			var h: float = heights[layer]
			var tilt := dir.z*.13 + dir.x*.08
			if cliff:
				tilt = (dir.x*rake-dir.z*.37)*(.25 if layer==0 else 1.)
			var centre := foot if cliff and layer == 0 else shear*h+Vector3.UP*h
			ring.append((dir*(float(widths[layer])+rng.randf_range(-.053,.053))+centre+Vector3.UP*tilt)*size)
		if layer:
			# One continuous ledge with a recessed seam. No extra RNG draws.
			if detailed and layer==heights.size()-2:
				var below := prev
				for t in [.42,.49,.54]:
					var inset:Array[Vector3]=[]
					for j in sides:
						var dir:Vector3 = outline[j]
						var delta := -.046 if t==.49 else .012
						inset.append(below[j].lerp(ring[j],t)+dir*size*delta)
					for j in sides:
						var k := (j+1)%sides
						var vein := stone.darkened(.34 if t==.49 else .08)
						face(st,prev[j],prev[k],inset[k],vein)
						face(st,prev[j],inset[k],inset[j],vein.darkened(.05))
					prev=inset
			for j in sides:
				var k := (j+1)%sides
				var tint := stone.darkened(rng.randf_range(.01,.18))
				if kind==0 and layer==3:
					tint = stone.darkened(.32)
				elif layer==heights.size()-1:
					tint = tint.lerp(cap,.52)
				face(st,prev[j],prev[k],ring[k],tint)
				face(st,prev[j],ring[k],ring[j],tint.darkened(.04))
		else:
			for j in sides:
				face(st,ring[(j+1)%sides],ring[j],foot*size,stone)
		prev = ring
	var top := (Vector3.UP*(float(heights.back())+.05)+shear*float(heights.back()))*size
	for j in sides:
		face(st,prev[j],prev[(j+1)%sides],top,cap.darkened(rng.randf_range(.0,.13)))
	st.generate_normals()
	return st.commit()
