@tool
extends RefCounted
## Sample the actual shoe below each ankle. Keep bind positions and weights
## so that toe roll is measured after animation blending, not in rest pose.
const Limbs = preload("limbs.gd")
var rows := []
var hem := []
var heel := 0.0
var toe := 0.0
var height := 0.0
var foot := -1
var thigh := -1
var shin := -1
var length := 0.0

func setup(v, side:String):
	var s:Skeleton3D = v.skeleton
	var prefix := side.capitalize()
	foot = v.bone(prefix+"Foot")
	thigh = v.bone(prefix+"UpperLeg")
	shin = v.bone(prefix+"LowerLeg")
	if mini(foot,mini(thigh,shin)) < 0:return
	var basis:Transform3D = v.global_transform.affine_inverse()*s.global_transform
	var ankle:Vector3 = basis*s.get_bone_global_rest(foot).origin
	var knee:Vector3 = basis*s.get_bone_global_rest(shin).origin
	length = ankle.distance_to(knee)+knee.distance_to(basis*s.get_bone_global_rest(thigh).origin)
	var seen := {}
	var rest := PackedVector3Array()
	for m:MeshInstance3D in v.skin.find_children("*","MeshInstance3D",true,false):
		if not m.visible or not m.mesh or not m.skin:continue
		if m.get_node_or_null(m.skeleton) != s:continue
		var binds := []
		for i in m.skin.get_bind_count():
			var b := s.find_bone(m.skin.get_bind_name(i))
			if b < 0:b = m.skin.get_bind_bone(i)
			binds.append(b)
		for surface in m.mesh.get_surface_count():
			var data := m.mesh.surface_get_arrays(surface)
			var verts:PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			if verts.is_empty() or data[Mesh.ARRAY_BONES] == null:continue
			var joints:PackedInt32Array = data[Mesh.ARRAY_BONES]
			var weights:PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
			var stride := joints.size()/verts.size()
			for i in verts.size():
				var pt := basis*verts[i]-ankle
				if pt.y > .075 or absf(pt.x) > length*.24 or absf(pt.z) > length*.5:continue
				var row := []
				var influence := 0.0
				var shin_weight := 0.0
				for j in stride:
					var slot := i*stride+j
					var w := weights[slot]
					if w < .00001:continue
					var bind := joints[slot]
					if bind >= binds.size():continue
					var bone:int = binds[bind]
					if bone < 0 or bone >= s.get_bone_count():continue
					if bone == shin:shin_weight += w
					if bone == foot or Limbs.ancestor(s,bone,foot):influence += w
					row.append([bone,w,m.skin.get_bind_pose(bind)*verts[i]])
				if seen.has(pt):continue
				if influence < .5:
					if shin_weight >= .28:
						hem.append(row)
						seen[pt] = true
					continue
				seen[pt] = true
				rows.append(row)
				if v.settings.compact_sole:rest.append(pt)
				height = maxf(height,-pt.y)
				heel = minf(heel,pt.z)
				toe = maxf(toe,pt.z)
	if rest.size()>26:
		# Keep the outer support points in rest space with their original skin weights.
		var selected := {}
		for x in range(-1,2):
			for y in range(-1,2):
				for z in range(-1,2):
					var direction := Vector3(x,y,z)
					if direction == Vector3.ZERO:continue
					var best := 0
					for i in range(1,rest.size()):
						if direction.dot(rest[i])>direction.dot(rest[best]):best=i
					selected[best] = rows[best]
		rows = selected.values()
	if rows.is_empty():
		height = v.settings.ankle_height
		heel = -height*.5
		toe = height

func hem_gap(pose:Array, plane:Plane) -> float:
	var gap := INF
	for row in hem:
		var pt := Vector3.ZERO
		for part in row:pt += (pose[part[0]]*part[2])*part[1]
		gap = minf(gap,plane.distance_to(pt))
	return gap

func points(pose:Array) -> PackedVector3Array:
	var result := PackedVector3Array()
	if rows.is_empty():
		result.append(pose[foot].origin-Vector3.UP*height)
		return result
	result.resize(rows.size())
	for i in rows.size():
		var p := Vector3.ZERO
		for part in rows[i]:p += (pose[part[0]]*part[2])*part[1]
		result[i] = p
	return result
