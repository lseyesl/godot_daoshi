extends RefCounted
## Same instruments for tracked hands and the third-person performance.
var bell:Node3D
var tongue:Node3D
var brush:Node3D
var red:StandardMaterial3D

func build(left:Node3D,right:Node3D):
	bell=Node3D.new()
	left.add_child(bell)
	var brass=paint("d69b46",.42)
	var bronze=paint("754528",.35)
	red=paint("b4281c")
	# Match the belt bell's 88 mm mouth. Keep the handle centred in the fist.
	cylinder(bell,.0095,.0095,.112,0.,bronze)
	cylinder(bell,.016,.014,.017,.061,brass)
	cylinder(bell,.014,.013,.012,.047,red)
	cylinder(bell,.015,.026,.023,-.063,brass)
	cylinder(bell,.026,.041,.052,-.100,bronze)
	for row in [[-.077,.029],[-.110,.039],[-.127,.044]]:
		cylinder(bell,row[1],row[1],.006,row[0],brass)
	tongue=Node3D.new()
	bell.add_child(tongue)
	tongue.position.y=-.094
	cylinder(tongue,.0035,.0035,.045,-.022,bronze)
	cylinder(tongue,.009,.007,.013,-.046,brass)
	brush=Node3D.new()
	right.add_child(brush)
	cylinder(brush,.008,.009,.253,.012,paint("784129"))
	cylinder(brush,.011,.011,.024,-.11,brass)
	cylinder(brush,.011,.001,.043,-.1435,red)

func paint(color,metal:=0.):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=.48
	m.metallic=metal
	return m

func piece(parent,mesh,finish):
	var part=MeshInstance3D.new()
	part.mesh=mesh
	part.material_override=finish
	parent.add_child(part)
	return part

func cylinder(parent,top,bottom,height,y,finish):
	var c=CylinderMesh.new()
	c.radial_segments=12
	c.rings=1
	c.height=height
	c.top_radius=top
	c.bottom_radius=bottom
	piece(parent,c,finish).position.y=y
