extends "collect.gd"

func _initialize():
	for file in DirAccess.get_files_at("res://scenes/buildings"):
		if not file.ends_with(".tscn"):continue
		var house=load("res://scenes/buildings/"+file).instantiate()
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for visual in house.find_children("*","MeshInstance3D",true,false):
			var tr=visual.transform
			var parent=visual.get_parent()
			while parent!=house:
				tr=parent.transform*tr
				parent=parent.get_parent()
			var m=visual.mesh
			if not m:continue
			for i in m.get_surface_count():
				var arrays=m.surface_get_arrays(i)
				var mat=visual.get_active_material(i)
				var tint=mat.albedo_color.srgb_to_linear() if mat is StandardMaterial3D else Color.WHITE
				var ids=arrays[Mesh.ARRAY_INDEX]
				if ids==null:ids=range(arrays[Mesh.ARRAY_VERTEX].size())
				var normal=tr.basis.inverse().transposed()
				for j in ids:
					var col=tint
					if arrays[Mesh.ARRAY_COLOR]!=null:col*=arrays[Mesh.ARRAY_COLOR][j]
					st.set_color(col)
					st.set_normal((normal*arrays[Mesh.ARRAY_NORMAL][j]).normalized())
					st.add_vertex(tr*arrays[Mesh.ARRAY_VERTEX][j])
		var timber = Timber.new()
		if file.begins_with("ferry"):
			for side in [-1,1]:
				timber.box(Vector3(side*1.39,2.60,0),Vector3(.15,.19,3.93),"573320")
				timber.box(Vector3(0,2.52,side*1.66),Vector3(3.52,.22,.19),"673b25")
				for k in [-1,1]:
					var p=Vector3(1.56*side,2.37,k*1.66)
					timber.box(p,Vector3(.36,.18,.32),"6b442e")
					timber.beam(p,Vector3(1.18*side,2.78,1.52*k),.17,.17,"58321e")
					timber.box(Vector3(1.18*side,2.74,k*1.5),Vector3(.35,.14,.41),"805039")
		if file.begins_with("watch_pavilion") or file.begins_with("market_gate"):
			for z in [0.,-3.]:
				for x in [0.,3.]:
					var end=1. if x==0 else -1.
					timber.beam(Vector3(x,2.35,z),Vector3(x+end*.46,2.92,z),.112,.12,"7b4e30")
				timber.box(Vector3(1.5,3.02,z),Vector3(3.6,.17,.17),"562f20")
			for x in [0.,3.]:
				timber.box(Vector3(x,3.04,-1.5),Vector3(.19,.22,3.5),"633921")
		if file.begins_with("ferry") or file.begins_with("watch_pavilion") or file.begins_with("market_gate"):
			var detail = timber.finish().surface_get_arrays(0)
			for vertex in detail[Mesh.ARRAY_INDEX]:
				st.set_normal(detail[Mesh.ARRAY_NORMAL][vertex])
				st.set_color(detail[Mesh.ARRAY_COLOR][vertex])
				st.add_vertex(detail[Mesh.ARRAY_VERTEX][vertex])
		st.index()
		var paint=StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo=true
		paint.cull_mode=BaseMaterial3D.CULL_DISABLED
		paint.roughness=.9
		st.set_material(paint)
		var assembled = st.commit()
		assert(assembled.get_aabb().size.y>2.5 and assembled.get_faces().size()>3000,file)
		add(file.get_basename(),assembled)
		house.free()
	drum()
	save_pack("buildings")
	group.free()
	quit()

func drum():
	var m=Timber.new()
	for side in [-1,1]:
		m.box(Vector3(side*.25,.365,0),Vector3(.105,.44,.5),"573425")
		m.box(Vector3(side*.25,.16,0),Vector3(.138,.05,.57),"3f261d")
		m.box(Vector3(side*.25,.45,0),Vector3(.12,.035,.52),"a07949")
	m.box(Vector3(0,.53,0),Vector3(.715,.13,.59),"512b20")
	m.box(Vector3(0,.35,0),Vector3(.48,.065,.07),"764331")
	for i in 36:
		var a=Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/36.)
		var b=Vector3.RIGHT.rotated(Vector3.BACK,TAU*(i+1)/36.)
		for s in [-1,1]:
			var p=Vector3(0,.86,0)
			for j in 5:
				var q=Vector3.BACK*s*.051
				var r=.346-.002*j*j
				var t=.346-.002*(j+1)*(j+1)
				m.quad(p+a*r+q*j,p+b*r+q*j,p+b*t+q*(j+1),p+a*t+q*(j+1),["60231e","953123","9b3727","912d22","3e2018"][j])
			p.z=s*.255
			m.quad(p,p+.296*a,p+.296*b,p,"ccb588")
			m.beam(p+.303*a,p+.303*b,.026,.03,"472b20")
			if i%2==0:m.box(p+a*.28,Vector3.ONE*.019,"b48948")
	add("evening_drum",m.finish())
