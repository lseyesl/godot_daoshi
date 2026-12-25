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
	var face=(b-a).cross(c-a).normalized()
	st.set_color(Color(col).darkened(.065*(1.+face.y)))
	var axis=(b-a).cross(c-a).abs().max_axis_index()
	for p in [a,b,c]:
		# Bind the brush to the unposed surface, including bones.
		var uv=Vector2(p.z,-p.y)
		if axis==1:uv=Vector2(p.z,p.x)
		elif axis==2:uv=Vector2(p.x,-p.y)
		st.set_uv(uv)
		st.add_vertex(p)

func blob(center:Vector3,r:Vector3,col,n:=8,rot:=Basis.IDENTITY):
	var prev=[]
	for j in 6:
		var lat=PI*(j/5.-.5)
		var row=[]
		for i in n:
			var t=TAU*i/n
			# Broader shoulders, tapered belly. Keep the original joint space and poles.
			var breadth=cos(lat)*(1.+.085*sin(lat))
			row.append(center+rot*(r*Vector3(cos(t)*breadth,sin(lat),sin(t)*breadth)))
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

## Sections along +Z: depth, height of centre, half-width, half-height.
## Paint a dorsal-to-ventral colour ramp directly onto the profile.
func loft(rows:Array,top:String,belly:String,n:=16):
	var previous=[]
	for row in rows:
		var ring=[]
		for k in n:
			var angle=TAU*k/n
			ring.append(Vector3(row[2]*cos(angle),row[1]+row[3]*sin(angle),row[0]))
		if previous:
			for k in n:
				var y=sin(TAU*(k-.5)/n)
				var c=Color(top).lerp(Color(belly),smoothstep(.26,.96,-y))
				if previous[k]!=previous[k-1]:tri(previous[k-1],ring[k-1],previous[k],c)
				if ring[k]!=ring[k-1]:tri(previous[k],ring[k-1],ring[k],c)
		previous=ring

## A curved tapered shaft with shared cross sections, for tails, toes and veins.
func arc(points:Array,widths:Array,col:String,n:=7):
	var prev=[]
	var axis=Vector3.UP
	for j in points.size():
		var d:Vector3=(points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
		if absf(d.dot(axis))>.99:axis=Vector3.RIGHT if absf(d.x)<.9 else Vector3.BACK
		var x=d.cross(axis).normalized()
		axis=x.cross(d)
		var ring=[]
		for k in n:ring.append(points[j]+(axis*cos(TAU*k/n)+x*sin(TAU*k/n))*widths[j])
		if j:
			for k in n:
				tri(prev[k-1],ring[k-1],prev[k],col)
				if widths[j]>0.:tri(prev[k],ring[k-1],ring[k],col)
		prev=ring

## Cambered vane around a central rib, with a narrow pointed tip.
func vane(a:Vector3,b:Vector3,width:float,col:String,edge:String,up:=Vector3.UP):
	var d=b-a
	var x=d.cross(up).normalized()*width
	var prev=a
	var l=a
	var r=a
	for j in range(1,8):
		var t=j/7.
		var center=a+d*t
		var mid=center+up*width*.24*sin(PI*t)
		var side=x*pow(maxf(0.,sin(PI*t)),.64)
		if j>1:
			tri(l,prev,mid,col)
			tri(prev,r,mid,edge)
		if j<7:
			tri(l,mid,center-side,col)
			tri(mid,r,center+side,edge)
		prev=mid
		l=center-side
		r=center+side
