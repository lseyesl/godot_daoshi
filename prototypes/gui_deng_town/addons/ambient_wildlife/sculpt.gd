@tool
extends RefCounted
## All coordinates in metres. Animals face local +Z.
var st=SurfaceTool.new()
var material=StandardMaterial3D.new()

func _init():
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	material.vertex_color_use_as_albedo=true
	material.roughness=.87
	material.cull_mode=BaseMaterial3D.CULL_DISABLED

func tri(a,b,c,col):
	st.set_color(Color(col))
	for p in [a,b,c]:st.add_vertex(p)

func blob(center:Vector3,r:Vector3,col,n:=8,rot:=Basis.IDENTITY):
	var prev=[]
	for j in 6:
		var lat=PI*(j/5.-.5)
		var row=[]
		for i in n:
			var t=TAU*i/n
			row.append(center+rot*(r*Vector3(cos(t)*cos(lat),sin(lat),sin(t)*cos(lat))))
		if j:
			for i in n:
				if j>1:tri(prev[i-1],prev[i],row[i],col)
				if j<5:tri(prev[i-1],row[i],row[i-1],col)
		prev=row

func rod(a:Vector3,b:Vector3,r:float,end:float,col,n:=6):
	var d=(b-a).normalized()
	var x=d.cross(Vector3.UP if absf(d.y)<.95 else Vector3.RIGHT).normalized()
	var y=d.cross(x)
	for i in n:
		var u=x*cos(TAU*i/n)+y*sin(TAU*i/n)
		var v=x*cos(TAU*(i+1)/n)+y*sin(TAU*(i+1)/n)
		tri(a+r*u,b+end*v,a+r*v,col)
		if end>0.:
			tri(a+r*u,b+end*u,b+end*v,col)
			tri(b,b+end*v,b+end*u,col)
		tri(a,a+r*u,a+r*v,col)

func finish():
	st.generate_normals()
	st.set_material(material)
	return st.commit()
