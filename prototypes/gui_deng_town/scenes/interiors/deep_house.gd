@tool
extends Node3D
## One long gallery opening into a columned hall. Origin is the rear threshold.
const Timber=preload("res://scenes/parts/joinery/timber.gd")
var memory:=false
var lamp_spots:=[]
func build(remembered:bool):
	memory=remembered
	var m=Timber.new()
	var body:=StaticBody3D.new()
	body.set_meta("module_id","floor_gallery")
	add_child(body)
	var solid=func(p,size,tint):
		m.box(p,size,tint)
		var box:=CollisionShape3D.new()
		box.shape=BoxShape3D.new()
		box.shape.size=size
		box.position=p
		body.add_child(box)
	solid.call(Vector3(0,.08,6),Vector3(9,.2,12),"5e4432")
	solid.call(Vector3(0,3.43,6),Vector3(9,.22,12),"37241b")
	solid.call(Vector3(0,1.76,12),Vector3(9,3.25,.24),"846750")
	solid.call(Vector3(0,2.94,0),Vector3(1.65,.93,.23),"523323")
	var red:="84382c" if memory else "493329"
	for s in [-1,1]:
		solid.call(Vector3(s*2.66,1.65,0),Vector3(3.68,3.15,.23),"775944")
		solid.call(Vector3(s*4.5,1.73,6),Vector3(.23,3.22,12),"836d53")
		solid.call(Vector3(s*1.32,1.7,1.94),Vector3(.16,3.2,3.9),"775944")
		for j in 6:
			var p:=Vector3(s*(1.19 if j<2 else 3.12),.18,j*2+.95)
			solid.call(p+Vector3.UP*1.55,Vector3(.23,3.1,.23),red)
			m.box(p+Vector3.UP*.17,Vector3(.38,.34,.38),"635f53")
			var shade_pos:=p+Vector3(-s*.39,2.12,0)
			m.box(shade_pos,Vector3(.34,.49,.34),"ebc28a" if memory else "9c3723")
			for y in [-.25,.25]:m.box(shade_pos+Vector3.UP*y,Vector3(.37,.06,.37),"47291e")
			m.box(shade_pos+Vector3.UP*.6,Vector3(.032,.69,.032),"362519")
			if j%2==0:
				var light:=OmniLight3D.new()
				light.position=shade_pos+Vector3.DOWN*.33
				light.light_color=Color("ffc98b" if memory else "ee8045")
				light.omni_range=4.4
				light.light_energy=1.88
				add_child(light)
	for j in 12:
		m.box(Vector3(0,3.19,j+.46),Vector3(9,.21,.16),red)
		m.box(Vector3(0,.183,j+.5),Vector3(1.54,.005,.985),red)
	solid.call(Vector3(0,.64,10.85),Vector3(3.4,.92,.76),"502c21")
	for j in 9:
		var x=(j-4)*.35
		m.box(Vector3(x,1.46,10.88),Vector3(.21,.72,.14),"342221")
		m.box(Vector3(x,1.46,10.8),Vector3(.056,.49,.016),"cfa357" if memory else "74614a")
	var render=MeshInstance3D.new()
	render.mesh=m.finish()
	add_child(render)
