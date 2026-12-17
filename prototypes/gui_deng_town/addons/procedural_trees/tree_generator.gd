@tool
extends RefCounted
## One faceted, vertex-coloured mesh per tree. Keep colour draws independent
## of branch geometry so artists can change a palette without moving limbs.
enum Species { PINE, LOCUST, WILLOW, GINKGO }
const LEAVES := [
	["224942","34544a","476044","656b40","2e494d","4f603a"],
	["735033","85603a","693f27","985c30"],
	["53683b","788144","455f43","737434"],
	["c48c32","b3682b","d0a645","9f8c39"]
]
const BARK := ["574335","463832","635441","514944","655040"]
const GOLDEN_ANGLE := 2.399963
var shape := RandomNumberGenerator.new()
var pigment := RandomNumberGenerator.new()
var surface := SurfaceTool.new()
var bark: Color
var leaf: Color
var species: int
var simple: bool
var compact_ridge:=false
# Run the same shape and pigment streams for both meshes. Only omit microgeometry.
var reduce_detail := false
var omit_tuft := false

func build(kind: int, tree_seed: int, colour_seed := 0, distant := false) -> ArrayMesh:
	species = kind
	simple = distant
	shape.seed = tree_seed
	pigment.seed = hash([tree_seed, colour_seed])
	var palette: Array = LEAVES[kind]
	leaf = Color(palette[pigment.randi_range(0,palette.size()-1)])
	leaf = shade(leaf, pigment.randf_range(.83, 1.18))
	bark = Color(BARK[pigment.randi_range(0,BARK.size()-1)])
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = .96
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(mat)
	if simple and species == Species.PINE:
		grow_ridge_pine()
	else:
		grow()
	surface.generate_normals()
	return surface.commit()

func shade(tint: Color, value: float) -> Color:
	return Color(tint.r*value, tint.g*value, tint.b*value).clamp()

func triangle(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	if omit_tuft:return
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func radial(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func limb(a: Vector3, b: Vector3, r: float, tip: float, sides: int, tint: Color) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.FORWARD).normalized()
	var v := axis.cross(u)
	var last := u
	for i in range(1,sides+1):
		var angle := TAU*i/sides
		var next := u*cos(angle) + v*sin(angle)
		var tone := shade(tint,pigment.randf_range(.78,1.13))
		triangle(a+last*r,b+last*tip,a+next*r,tone)
		if tip>0:
			triangle(a+next*r,b+last*tip,b+next*tip,tone)
		last = next

# Offset ridges and uneven skirts give each foliage mass a different silhouette.
func crown(p: Vector3, width: float, depth: float, rise: float, tint: Color) -> void:
	var sides := 5 if simple else shape.randi_range(6,9)
	var phase := shape.randf()*TAU
	var high := p + Vector3.UP*rise + radial(phase)*width*.22
	var low := p - Vector3.UP*rise*.62
	var rim: Array[Vector3] = []
	for i in sides:
		var d := radial(phase+TAU*i/sides)
		rim.append(p+Vector3(d.x*width,0,d.z*depth)*shape.randf_range(.75,1.19)
			+ Vector3.UP*rise*shape.randf_range(-.36,.3))
	_crown_faces(p, high, low, rim, tint)

func _crown_faces(_p: Vector3, high: Vector3, low: Vector3, rim: Array[Vector3], tint: Color) -> void:
	var sides := rim.size()
	for i in sides:
		var a := rim[i]
		var b := rim[(i+1)%sides]
		triangle(high,a,b,shade(tint,pigment.randf_range(.96,1.27)))
		triangle(low,b,a,shade(tint,pigment.randf_range(.54,.79)))

func foliage(p: Vector3, size: float, light: float) -> void:
	var tone := shade(leaf, light*pigment.randf_range(.86,1.13))
	var flat := .44 if species == Species.PINE else .83
	var radius := size*(1.16 if reduce_detail and not simple else 1.)
	crown(p,radius,radius*.88,radius*flat,tone)
	if simple:
		return
	omit_tuft=reduce_detail
	for j in shape.randi_range(3,5):
		var offset := radial(j*GOLDEN_ANGLE+shape.randf()*.6)*size*.73
		var tuft := p+offset+Vector3.UP*size*shape.randf_range(-.16,.32)
		crown(tuft,size*.57,size*.52,size*flat*.63,shade(tone,pigment.randf_range(.83,1.22)))
		if species == Species.WILLOW:
			for strand in 2:
				var start := tuft + radial(strand*2.5)*size*.31
				willow_spray(start,offset)
		elif species == Species.GINKGO:
			for fan in 4:
				var dir := radial(fan*1.57+shape.randf())
				var stem := tuft + dir*size*.4
				var tip := stem + dir*.18 + Vector3.UP*shape.randf_range(.05,.2)
				var side := dir.cross(Vector3.UP)*.14
				var gold := shade(tone,pigment.randf_range(1.03,1.36))
				triangle(stem,tip-side,tip+dir*.06,gold)
				triangle(stem,tip+dir*.06,tip+side,gold)

	omit_tuft=false

func willow_spray(start: Vector3, offset: Vector3) -> void:
	var drop := minf(start.y-.75,shape.randf_range(1.1,2.62))
	var drift := radial(shape.randf()*TAU)*shape.randf_range(.12,.43)
	var a := start
	for j in 5:
		var t := (j+1)*.2
		var b := start+offset*.33*sin(t*1.9)+drift*t*t-Vector3.UP*drop*t
		var edge := offset.normalized().cross(Vector3.UP) * (.022-.014*t)
		triangle(a-edge,a+edge,b+edge,shade(leaf,.69))
		triangle(a-edge,b+edge,b-edge,shade(leaf,.69))
		for k in 3:
			var stem := a.lerp(b,k*.33)
			var dir := radial(k*GOLDEN_ANGLE+j*.65)
			var end := stem+dir*.13-Vector3.UP*shape.randf_range(.16,.37)
			var fold := stem.lerp(end,.35)+dir*.05
			var side := dir.cross(Vector3.UP)*.045
			var tone := shade(leaf,pigment.randf_range(.72,1.22))
			triangle(stem,fold-side,end,tone)
		a = b

func grow() -> void:
	var bare := species == Species.LOCUST
	var pine := species == Species.PINE
	var phase := shape.randf()*TAU
	var lean := radial(phase)*shape.randf_range(.24,1.38 if bare else .97)
	var height := shape.randf_range(4.6,6.8) if pine else shape.randf_range(4.2,5.65)
	var radius := shape.randf_range(.18,.23) * (1.25 if bare else 1.0)
	var base := Vector3.DOWN*(1.6 if simple else .36)
	if not simple:
		for i in 5:
			limb(Vector3.UP*.42,radial(i*1.257+phase)*shape.randf_range(.5,.95)-Vector3.UP*.14,
				radius*.68,.018,5,bark)
	var origin := base
	var r := radius*1.35
	var count := 6 if simple else 9
	var spread := shape.randf_range(.84,1.23)
	for i in count:
		var t := float(i+1)/count
		var sway := radial(phase+i*1.67)*t*shape.randf_range(.08,.33)
		var joint := Vector3.UP*height*t + lean*t*t + sway
		var next := radius*(1.0-t*.91)
		limb(origin,joint+(joint-origin).normalized()*next*.64,r,next,5 if simple else 7,bark)
		origin = joint
		r = next
		if t < .32:
			continue
		var angle := phase + GOLDEN_ANGLE*i + shape.randf_range(-.45,.45)
		var outward := radial(angle)
		var reach := spread*shape.randf_range(1.3,2.05)*(1.28-t*.81)
		var elbow := joint + outward*reach*.59 + Vector3.UP*shape.randf_range(.08,.49)
		var end := elbow + radial(angle+shape.randf_range(-.66,.66))*reach*.54
		end.y += shape.randf_range(.06,.38) if pine else shape.randf_range(.42,1.13)
		limb(joint,elbow,r*.79,r*.53,4,bark)
		limb(elbow,end,r*.58,.024,4,bark)
		if bare:
			omit_tuft=reduce_detail
			dead_fork(elbow,end,angle)
			omit_tuft=false
		else:
			var size := shape.randf_range(.72,1.08)*(1.18-.31*t)
			foliage(end,size,.72+.36*t)
			if not simple and i%2 == 0:
				var fork := elbow + radial(angle+1.12)*.65 + Vector3.UP*.33
				limb(elbow,fork,.055,.018,4,bark)
				foliage(fork,size*.65,.73+.31*t)
	if not bare:
		foliage(origin+Vector3.UP*.14,.83,1.13)

func dead_fork(elbow: Vector3, end: Vector3, angle: float) -> void:
	for side: int in [-1,1]:
		var a := elbow.lerp(end,shape.randf_range(.3,.8)) if side<0 else end
		var branch := radial(angle+side*shape.randf_range(.7,1.65))
		var b := a + branch*shape.randf_range(.23,.71) + Vector3.UP*shape.randf_range(.16,.78)
		limb(a,b,.044,.022,4,bark)
		limb(b,b+Vector3.UP*.41-branch*.17,.026,0,4,bark)
		limb(b,b+branch*.32+Vector3.UP*.12,.022,0,3,bark)
		if shape.randf()<.09:
			crown(b,.23,.24,.16,leaf)

# At a distance narrow twigs disappear. Overlap the foliage around the
# trunk and carry each off-centre pad on a visible, tapered bough.
func grow_ridge_pine() -> void:
	var phase := shape.randf()*TAU
	var height := shape.randf_range(4.7,6.7)
	var lean := radial(phase)*shape.randf_range(.24,1.05)
	var width := shape.randf_range(1.44,1.94)
	var root := Vector3.DOWN*1.6
	var bend := Vector3.UP*height*.41 + lean*.14
	var top := Vector3.UP*height + lean
	limb(root,bend+Vector3.UP*.09,.31,.18,5,bark)
	limb(bend,top,.19,.045,5,bark)
	var green := leaf.lerp(Color("203b38"),.39)
	var fullness := shape.randf_range(.17,.24)
	for i in 3:
		var t := .14 + i*.33 + shape.randf_range(-.06,.06)
		var joint := bend.lerp(top,t)
		var radius := width*(1.0-.13*i)*shape.randf_range(.91,1.13)
		var tint := shade(green,.68+.13*i)
		var dir := radial(phase+i*GOLDEN_ANGLE+shape.randf_range(-.4,.4))
		var centre := joint + dir*radius*.17
		crown(centre,radius,radius*.93,height*fullness,tint)
		var tip := joint+dir*radius*shape.randf_range(.87,1.21)+Vector3.UP*.18
		if compact_ridge:
			tip=joint.lerp(tip,.74)
		limb(joint-Vector3.UP*.45,tip,.152 if compact_ridge else .115,.063 if compact_ridge else .044,4,bark)
		crown(tip,radius*.73,radius*.64,radius*.54,shade(tint,1.06))
	crown(top,width*.54,width*.56,height*fullness,green)
