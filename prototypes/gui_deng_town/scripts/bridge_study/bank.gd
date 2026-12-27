extends MeshInstance3D
## One seeded shore mesh. Crown facets take moss, lower planes take wet ink.
var rng := RandomNumberGenerator.new()
var brush := SurfaceTool.new()

func _ready():
	rng.seed = 3624
	brush.begin(Mesh.PRIMITIVE_TRIANGLES)
	rock(Vector3(12.38,.02,-34.37),Vector3(1.43,1.27,1.16))
	rock(Vector3(12.14,-.02,-33.02),Vector3(1.34,1.24,1.03))
	rock(Vector3(11.12,-.01,-33.56),Vector3(.84,1.13,.83))
	rock(Vector3(3.13,-.67,-33.2),Vector3(.88,.92,.74))
	rock(Vector3(12.31,.26,-33.7),Vector3(1.46,1.22,1.25))
	rock(Vector3(11.42,-.32,-33.8),Vector3(1.1,1.16,1.23))
	rock(Vector3(2.15,-.48,-30.3),Vector3(1.23,.65,1.82))
	for i in 28:
		var r := rng.randf_range(.31,.91)
		rock(Vector3(rng.randf_range(11.54,12.85),-.57,rng.randf_range(-36.1,-31.6)),Vector3(r,r*1.32,r*.92))
	for i in 33:
		var r := rng.randf_range(.22,.79)
		var z := rng.randf_range(-33.8,-25.1)
		rock(Vector3(rng.randf_range(2.45,3.35),-.71,z),Vector3(r,r*1.24,r*.88))
	for i in 18:
		tuft(Vector3(2.24,.04,rng.randf_range(-33.6,-27.5)),rng.randf_range(.24,.62))
	mesh = brush.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("bank.gdshader")
	mat.set_shader_parameter("paper",preload("res://addons/material_library/textures/rough_plaster_brick_04.jpg"))
	material_override = mat

func face(a:Vector3,b:Vector3,c:Vector3,color:Color):
	brush.set_normal((c-a).cross(b-a).normalized())
	brush.set_color(color)
	for p in [a,b,c]: brush.add_vertex(p)

func rock(center:Vector3,size:Vector3):
	var offset := rng.randf()*TAU
	var last := []
	var stone := Color("718181").lerp(Color("344853"),rng.randf()*.67)
	for section in [Vector2(.85,-1),Vector2(1,.34),Vector2(.68,.84),Vector2(.34,1)]:
		var ring := []
		for i in 8:
			var a := offset+i*TAU/8.
			var r:float = section.x*rng.randf_range(.83,1.13)
			ring.append(center+size*Vector3(cos(a)*r+.13*section.y,section.y+rng.randf_range(-.12,.08),sin(a)*r))
		if last:
			for i in 8:
				face(last[i-1],last[i],ring[i],stone)
				face(last[i-1],ring[i],ring[i-1],stone)
		last = ring
	var cap := center+Vector3.UP*size.y
	for i in 8: face(last[i-1],last[i],cap,stone)
	if size.x>.53: tuft(cap-Vector3.UP*.06,size.x*.41)

func tuft(base:Vector3,height:float):
	for i in 13:
		var out := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
		var h := height*rng.randf_range(.42,1.3)
		var side := out.cross(Vector3.UP)*height*.047
		var p := base+out*.05
		var q := p+(out*.23+Vector3.UP*.64)*h
		var tip := p+(out*.81+Vector3.UP*rng.randf_range(.62,1.12))*h
		var leaf := Color("476646").lerp(Color("bdc75b"),rng.randf())
		face(p-side,p+side,q+side,leaf.darkened(.29))
		face(p-side,q+side,q-side,leaf.darkened(.29))
		face(q-side,q+side,tip,leaf)
