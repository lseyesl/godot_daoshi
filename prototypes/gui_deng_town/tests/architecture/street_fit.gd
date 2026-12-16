extends SceneTree
const PROFILE=preload("res://scripts/street_profile.gd")
var failures=0

func _initialize():
	call_deferred("run")

func check(ok,message):
	if not ok:
		failures+=1
		push_error(message)

func run():
	check_eaves(4.46,3.82)
	check_eaves(7.4,5.9)
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 6:await physics_frame
	var land=town.get_node("Valley")
	var streets=town.get_node("Town/Terraces")
	check(streets.roof_forms.min()>0,"Missing roof profile")
	var bits=Vector3i.ZERO
	var details={"shelf":0,"seal":0,"valance":0}
	var categories=[0,0,0,0,0]
	for i in streets.fronts.size():
		var f=streets.fronts[i]
		categories[f.kind]+=1
		bits+=Vector3i(f.drain_runs,f.shards,f.steps)
		for detail in f.traces:details[detail]+=1
		if f.kind==f.Type.HOME:continue
		for j in streets.plots.size():
			if i!=j:check(Geometry2D.intersect_polygons(f.footprint(f.reach),streets.plots[j]).is_empty(),"Projection crosses neighbouring house")
	for i in streets.projections.size():
		for j in i:check(Geometry2D.intersect_polygons(streets.projections[i],streets.projections[j]).is_empty(),"Overlapping extensions")
	check(categories.min()>0 and bits.x>0 and bits.y>0 and bits.z>0,"Missing architectural treatment")
	check(details.values().min()>0 and streets.dye_wall,"Missing story traces")
	print("Roof profiles ",streets.roof_forms," facades ",categories," projections ",streets.projections.size())
	print("Channel segments / shards / steps ",bits," traces ",details)
	var maps=preload("res://terrain/soil/maps.gd").MAPS
	for key in maps:
		check(maps[key].get_width()==1024,"Missing soil "+key)
		if DisplayServer.get_name()!="headless":
			var binding=land.terrain.material.get_shader_param(key)
			print(key," ",binding)
			check(binding!=null and (binding==maps[key].get_rid() if binding is RID else binding==maps[key]),"Unbound "+key)
	for part in ["door","window"]:
		var item=load("res://scenes/parts/joinery/"+part+".tscn").instantiate()
		check(item.mesh.get_aabb().size.z>.3,part+" needs relief")
		check(item.mesh.get_aabb().size.y>=item.H,part+" height")
		item.free()
	check(streets.aged.size()==45,"One roof per street house")
	for key in streets.aged:
		var bounds=streets.aged[key]
		check(bounds.size.x<=key.x+.001 and bounds.size.z<=key.y+.001,"Eaves outside plot "+str(key))
		check(bounds.size.x>key.x-.2 and bounds.size.z>key.y-.2,"Short roof "+str(key))
	var groups=streets.find_children("Roof_*","MeshInstance3D",false,false)
	var total=0
	for group in groups:
		check(group.mesh.surface_get_material(0).cull_mode==BaseMaterial3D.CULL_DISABLED,"Missing roof underside")
		total+=group.mesh.surface_get_array_index_len(0)/3
	check(groups.size()<30 and total>0 and total==streets.roof_triangles,"Roof merge lost geometry")
	check(streets.door_styles.min()>0 and streets.door_styles.reduce(func(a,b):return a+b)==45,"Door styles")
	check(streets.window_styles.min()>0,"Missing window style")
	check(town.walk.kerb_count>500 and town.walk.leaf_count>500,"Incomplete verge placement")
	print("Roof cells ",groups.size()," triangles ",total," door/window counts ",streets.door_styles,streets.window_styles)
	print("Contacts ",town.walk.kerb_count," kerbs ",town.walk.leaf_count," leaves")
	var contacts=preload("res://scripts/paving_contacts.gd").new(streets.get_node("Paving").mesh)
	var contact=contacts.frame(Vector2(-15.,3.6),Vector2.LEFT,.235)
	check(contact.basis.x.y>.3 and contact.basis.is_conformal(),"High lane kerb tilt")
	check(contacts.frame(Vector2(8,-22.5),Vector2.LEFT,.1)==Transform3D.IDENTITY,"Scatter over river")
	var faces=streets.get_node("Paving").mesh.get_faces()
	var steep=0
	var buried=0
	var peak=0.
	var wrong=0
	var worst=Vector3.ZERO
	for i in range(0,faces.size(),3):
		var a=faces[i]
		var b=faces[i+1]
		var c=faces[i+2]
		var n=(c-a).cross(b-a).normalized()
		if n.y<=0:
			wrong+=1
		var mid=(a+b+c)/3.
		if mid.y<PROFILE.ground(Vector2(mid.x,mid.z),land):buried+=1
		var slope=acos(clampf(n.y,-1.,1.))
		if slope>peak:
			peak=slope
			worst=mid
		if slope>PI/4:steep+=1
	print("Roof plots ",streets.aged.size()," triangles ",faces.size()/3," buried ",buried," inverted ",wrong," steep ",steep," max degrees ",rad_to_deg(peak)," at ",worst)
	check(not buried and not wrong and not steep,"Road surface")
	for i in range(100):
		var p=Vector2(-13.-.05*i,4.)
		check(absf(PROFILE.surface(p,land)-PROFILE.surface(p+Vector2.LEFT*.05,land))<.03,"High lane staircase")
	print("Street fit failures ",failures)
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(int(failures>0))

# Every top edge of a front/rear infill panel must also be an edge
# of an underside triangle. An AABB match alone cannot catch light leaks.
func check_eaves(span,depth):
	var kit=preload("res://scenes/parts/joinery/street_roof.gd")
	var roof=kit.build(span,depth,2,19)
	var vertices=roof.get_faces()
	var plane_z=depth*.5-kit.OVERHANG
	var counts={}
	for i in range(0,vertices.size(),3):
		for j in 3:
			var a=vertices[i+j]
			var b=vertices[i+(j+1)%3]
			if not is_equal_approx(absf(a.z),plane_z) or not is_equal_approx(a.z,b.z):continue
			if minf(a.y,b.y)<0. or absf(a.x-b.x)<.01:continue
			if maxf(absf(a.x),absf(b.x))>span*.5-kit.OVERHANG+.001:continue
			var key=[a,b] if a.x<b.x else [b,a]
			counts[key]=counts.get(key,0)+1
	var seams=0
	for edge in counts:
		# Two underside strips, the vertical tile lip and the wall infill.
		if counts[edge]==4:seams+=1
	check(seams==2*(ceili((span-.18)/.24)-2),"Open eaves on %.2f x %.2f"%[span,depth])
