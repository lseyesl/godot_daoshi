extends RefCounted
# Chamfered granite blocks. Reuse shapes across flights, with independent weathering.
const STONE = preload("res://terrain/stone/wet.gd")
var variants=[]
var random=RandomNumberGenerator.new()

func _init():
	random.seed=3678
	for tint in ["a9b4b7","b3baba","9fa9ae","94a29b","879187"]:
		var surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		surface.set_material(STONE.make(false,Color(tint)))
		var outline=[Vector2(-.46,-.5),Vector2(.47,-.5),Vector2(.5,-.42),Vector2(.5,.44),
			Vector2(.46,.5),Vector2(-.47,.5),Vector2(-.5,.43),Vector2(-.5,-.41)]
		var rim=[]
		var lip=[]
		for v in outline:
			rim.append(Vector3(v.x,random.randf_range(-.13,-.065),v.y))
			lip.append(Vector3(v.x*random.randf_range(.965,.983),0,v.y*random.randf_range(.86,.95)))
		for j in 8:
			var a=rim[j-1]
			var b=rim[j]
			var c=lip[j-1]
			var d=lip[j]
			var e=Vector3(a.x,-1,a.z)
			var f=Vector3(b.x,-1,b.z)
			for pt in [Vector3.ZERO,c,d,c,a,b,c,b,d,a,e,f,a,f,b]:
				surface.add_vertex(pt)
		surface.generate_normals()
		var mesh=surface.commit()
		variants.append(mesh)

func row(builder,p:Vector3,w:float,depth:float,yaw:float,curbs:bool):
	var orientation=Basis(Vector3.UP,yaw)
	var side=orientation.x
	var kerb=.21 if curbs else 0.
	var span=w-kerb*2.
	var pieces=3 if span>2.9 else 2
	var last=-span*.5
	for j in pieces:
		var end=span*((j+1.)/pieces-.5)
		if j<pieces-1:end+=random.randf_range(-.19,.19)
		var center=p+side*((last+end)*.5)+Vector3.UP*random.randf_range(-.007,.007)
		var size=Vector3(end-last-.009,.43,depth-.005)
		builder.stamp(variants[random.randi_range(0,3)],Transform3D(orientation.scaled_local(size),center))
		last=end
	if curbs:
		for signum in [-1,1]:
			var center=p+side*signum*(w-kerb)*.5+Vector3.UP*.065
			builder.stamp(variants[4],Transform3D(orientation.scaled_local(Vector3(kerb,.84,depth)),center))
