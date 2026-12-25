@tool
extends RefCounted
## Optional long garments use a separate weighted joint. Move the cloth,
## never the planted ankle or the whole pelvis, to clear a stair riser.
var joint := -1
var rim := []
var planes: Array[Plane] = []

func setup(v):
	var s: Skeleton3D = v.skeleton
	joint = s.find_bone("SkirtLift")
	if joint < 0:return
	var samples := {}
	for mesh in v.skin.find_children("*","MeshInstance3D",true,false):
		if not mesh.skin:continue
		var binds := []
		for i in mesh.skin.get_bind_count():
			var b := s.find_bone(mesh.skin.get_bind_name(i))
			binds.append(b if b>=0 else mesh.skin.get_bind_bone(i))
		if not joint in binds:continue
		for surface in mesh.mesh.get_surface_count():
			var data = mesh.mesh.surface_get_arrays(surface)
			var verts:PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var weights:PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
			var indices:PackedInt32Array = data[Mesh.ARRAY_BONES]
			var stride := weights.size()/verts.size()
			for i in verts.size():
				var point := verts[i]
				if point.y>.24:continue
				var bucket := roundi(atan2(point.x,point.z)*32./PI)
				if samples.has(bucket) and samples[bucket][0]<=point.y:continue
				var influence := 0.
				var row := []
				for k in range(i*stride,(i+1)*stride):
					if weights[k]<.00001:continue
					var bind := indices[k]
					if binds[bind]==joint:influence+=weights[k]
					row.append([binds[bind],weights[k],mesh.skin.get_bind_pose(bind)*point])
				if influence>.45:samples[bucket]=[point.y,influence,row]
	rim = samples.values()

func sample(v,space:PhysicsDirectSpaceState3D,query:PhysicsRayQueryParameters3D):
	planes.clear()
	if rim.is_empty():return
	for offset in [-.38,.0,.38]:
		var probe:Vector3 = v.global_position + v.global_basis.z.normalized()*offset
		query.from = probe + Vector3.UP*.32
		query.to = probe - Vector3.UP*.32
		var hit := space.intersect_ray(query)
		if hit and hit.normal.y>.7 and absf(hit.position.y-probe.y)<.24:
			planes.append(Plane(hit.normal,hit.position))

func solve(s:Skeleton3D,weight:float):
	if planes.is_empty():return
	var pose := {}
	var lift := 0.
	for row in rim:
		var p := Vector3.ZERO
		for item in row[2]:
			if not pose.has(item[0]):
				pose[item[0]]=s.global_transform*s.get_bone_global_pose(item[0])
			p+=item[1]*(pose[item[0]]*item[2])
		for plane in planes:
			lift=maxf(lift,(.007-plane.distance_to(p))/(plane.normal.y*row[1]))
	if lift>0.:
		var frame := s.get_bone_global_pose(joint)
		frame.origin+=s.global_basis.inverse()*Vector3.UP*minf(lift,.32)*weight
		s.set_bone_global_pose(joint,frame)
