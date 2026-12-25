@tool
extends RefCounted
## Work entirely in the candidate's rest space before touching the live character.
static func local_transform(node:Node3D) -> Transform3D:
	var pose := node.transform
	var parent := node.get_parent()
	while parent is Node3D:
		pose = parent.transform*pose
		parent = parent.get_parent()
	return pose

static func measure(asset:Node3D,rig:Skeleton3D,map:BoneMap,p) -> Dictionary:
	var frame := Transform3D(Basis(Vector3.UP,deg_to_rad(p.yaw)).scaled(Vector3.ONE*p.model_scale),p.offset)
	var skeleton := frame*local_transform(rig)
	var points := {}
	for i in rig.get_bone_count():
		var role := map.find_profile_bone_name(rig.get_bone_name(i))
		if role!=&"":points[String(role)] = skeleton*rig.get_bone_global_rest(i).origin
	var bounds: Variant = null
	var triangles := 0
	for m: MeshInstance3D in asset.find_children("*","MeshInstance3D",true,false):
		if not m.mesh or not m.visible:continue
		# A streamed mesh can lose sole/crown extrema during simplification.
		var rest: AABB = m.get_meta("character_rest_bounds",m.mesh.get_aabb())
		var box: AABB = frame*local_transform(m)*rest
		bounds = box if bounds==null else bounds.merge(box)
		for i in m.mesh.get_surface_count():
			if not m.mesh is ArrayMesh or m.mesh.surface_get_primitive_type(i)==Mesh.PRIMITIVE_TRIANGLES:
				triangles += maxi(m.mesh.surface_get_array_index_len(i),m.mesh.surface_get_array_len(i))/3
	var data := {"triangles":triangles,"height":0.,"sole":0.,"arm":0.,"leg":0.,"width":0.,"ankle":0.,
		"skeleton_scale":skeleton.basis.get_scale().y}
	if bounds!=null:
		data.height = bounds.size.y
		data.sole = bounds.position.y
	if not points.has_all(["LeftUpperArm","RightUpperArm","Head"]):return data
	data.width = points.LeftUpperArm.distance_to(points.RightUpperArm)
	for side in ["Left","Right"]:
		for limb in ["Arm","Leg"]:
			var a:String = side+"Upper"+limb
			var b:String = side+"Lower"+limb
			var c:String = side+("Hand" if limb=="Arm" else "Foot")
			if not points.has_all([a,b,c]):continue
			var length:float = points[a].distance_to(points[b])+points[b].distance_to(points[c])
			data[limb.to_lower()] += length*.5
			if limb=="Leg":data.ankle += (points[c].y-data.sole)*.5
	data.eye = points.Head.y-data.sole
	return data

static func fit(p,data:Dictionary,errors:PackedStringArray):
	if data.height<=.01 or data.leg<=.01 or data.width<=.01 or not data.has("eye"):
		errors.append("Auto fit requires a mesh, head, shoulders and legs")
		return
	p.offset.y -= data.sole
	p.capsule_height = data.height*.925
	p.capsule_radius = clampf(data.width*.82,data.height*.125,data.height*.2)
	p.camera_height = data.eye*.95
	p.interaction_height = minf(data.eye*.78,data.height*.7)
	p.shoulder = p.capsule_radius+data.height*.16
	p.ankle_height = clampf(data.ankle,.01,data.height*.17)
