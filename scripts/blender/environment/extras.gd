extends "collect.gd"
class Habitat extends "res://addons/ambient_wildlife/habitat.gd":
	var captured := {}
	func put(id:String,i:int,tr:Transform3D,p:=Vector3.ZERO,b:=Basis.IDENTITY):
		captured[id]=tr*Transform3D(b,p)
		super.put(id,i,tr,p,b)

func _initialize():
	for species in Habitat.SPECIES:
		var h = Habitat.new()
		h.species = species
		h.count = 1
		h.ink_strength = 0
		h.terrain_navigation = false
		h.rebuild()
		var st := SurfaceTool.new()
		if species == "cat":
			st.append_from(h.actor.rig.get_child(0).mesh,0,Transform3D.IDENTITY)
		else:
			for id in h.parts:
				if id=="distant":continue
				var mm:MultiMesh=h.parts[id].multimesh
				st.append_from(mm.mesh,0,h.captured[id])
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.87
		var arrays=st.commit_to_arrays()
		arrays[Mesh.ARRAY_WEIGHTS]=null
		arrays[Mesh.ARRAY_BONES]=null
		var visual := ArrayMesh.new()
		visual.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		visual.surface_set_material(0,mat)
		add(species,visual)
		h.free()
	save_pack("wildlife")
	sampan()
	save_pack("lake")
	group.free()
	quit()

func sampan():
	var hull = Timber.new()
	# The six metre boat retains the original deck, seat and sculling clearances.
	for s in [-1,1]:
		for i in 24:
			var t=(i-12)/12.
			var u=(i-11)/12.
			var p=Vector3(s*(.85-.67*t*t),.32+.46*pow(t,4),3*t)
			var q=Vector3(s*(.85-.67*u*u),.32+.46*pow(u,4),3*u)
			var c=Vector3(p.x*.67,-.29,p.z)
			var d=Vector3(q.x*.67,-.29,q.z)
			for k in 5:
				var a=p.lerp(c,k*.2)
				var b=q.lerp(d,k*.2)
				hull.quad(a,b,q.lerp(d,k*.2+.2),p.lerp(c,k*.2+.2),["68402a","573321","4d3023","422d24","3d2e28"][k])
				hull.beam(a,b,.027,.021,"35251b")
			hull.beam(p,q,.073,.082,"865938")
			if i%3==0:hull.beam(p,c,.044,.045,"906b47")
			hull.quad(c,d,Vector3(0,-.29,d.z),Vector3(0,-.29,c.z),"36261c")
		hull.box(Vector3(0,.28,s*3),Vector3(.37,1,.08),"50382a")
		hull.box(Vector3(0,.23,s*1.66),Vector3(1.2,.1,.31),"805538")
		for k in [-1,1]:
			hull.box(Vector3(.41*k,.147,s*1.66),Vector3(.082,.14,.26),"463020")
	for i in 20:
		var a=PI*i/20
		var b=PI*(i+1)/20
		var p=Vector3(.82*cos(a),.34+1.02*sin(a),-1.59)
		var q=Vector3(.82*cos(b),.34+1.02*sin(b),-1.59)
		for j in 4:
			var off=Vector3.BACK*(j*.6325)
			var run=Vector3.BACK*.6325
			hull.quad(p+off,q+off,q+off+run,p+off+run,["273336","333d3c","303b3a"][(i+j)%3])
		for j in 5:
			var off=Vector3.BACK*(j*.6325)
			hull.beam(p+off,q+off,.052,.052,"946b43")
	for i in 22:
		var z=(i-10.5)*.25
		hull.box(Vector3(0,.08,z),Vector3(1.34-.122*z*z,.063,.248),["503224","60402d","65432f"][i%3])
	var mesh=hull.finish()
	mesh.surface_get_material(0).cull_mode=BaseMaterial3D.CULL_DISABLED
	add("sampan",mesh)
	var oar=Timber.new()
	var a=Vector3(-.48,.52,-.7)
	var b=Vector3(.58,-.72,1.56)
	oar.beam(a,b,.052,.055,"926d49")
	oar.beam(a.lerp(b,.8),b,.15,.042,"714735")
	for i in 5:
		oar.beam(a.lerp(b,.18+i*.012),a.lerp(b,.19+i*.012),.062,.063,"49321f")
	add("oar",oar.finish())
	var rope=Timber.new()
	for i in 14:
		var p=Vector3(-1.58,1.2,2.16).lerp(Vector3(0,.76,3.),i/14.)
		var q=Vector3(-1.58,1.2,2.16).lerp(Vector3(0,.76,3.),(i+1)/14.)
		rope.beam(p-Vector3.UP*.21*sin(PI*i/14.),q-Vector3.UP*.21*sin(PI*(i+1)/14.),.044,.044,"957348" if i%2 else "a48155")
	add("mooring_line",rope.finish())
