@tool
extends RefCounted
## Build one indexed, flat-shaded mesh per reusable part. Exterior faces -Z.
var relief:=1.
var width_scale:=1.
var st=SurfaceTool.new()
func _init():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)

func quad(a,b,c,d,tint):
	st.set_color(Color(tint))
	for p in [a,b,c,c,d,a]:st.add_vertex(p)

func box(center,size,tint,angle=0.):
	var tr=Transform3D(Basis(Vector3.BACK,angle).scaled_local(size),center)
	st.set_color(Color(tint))
	for face in box_faces:
		st.add_vertex((tr*face)*Vector3(width_scale,1,relief))

func beam(a,b,width,height,tint):
	var tr=Transform3D(Basis.looking_at((b-a).normalized(),Vector3.UP),(a+b)*.5)
	tr=tr.scaled_local(Vector3(width,height,a.distance_to(b)+.014))
	st.set_color(Color(tint))
	for face in box_faces:st.add_vertex((tr*face)*Vector3(width_scale,1,relief))

static var box_faces=BoxMesh.new().get_faces()

func finish():
	st.generate_normals()
	st.index()
	var paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.roughness=.86
	st.set_material(paint)
	return st.commit()
