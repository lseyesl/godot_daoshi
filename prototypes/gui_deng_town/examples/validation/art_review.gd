extends Node3D

func set_validation_hour(hour: float) -> void:
	var day := smoothstep(6.,8.,hour)*(1.-smoothstep(17.,18.,hour))
	$Key.light_color = Color("7191bd").lerp(Color("ffebc7"),day)
	$Key.light_energy = .38+day*.6
	$Key.rotation_degrees.y = (hour-12.)*6.

func validation_geometry(checks) -> void:
	var plots := []
	var floor_y: float = $Floor.global_position.y+$Floor.mesh.size.y*.5
	for stone in [$West,$East]:
		var bounds: AABB = stone.global_transform*stone.get_aabb()
		checks.grounded(stone.name,bounds.position,floor_y)
		var start := Vector2(bounds.position.x,bounds.position.z)
		var end := Vector2(bounds.end.x,bounds.end.z)
		plots.append(PackedVector2Array([start,Vector2(end.x,start.y),end,Vector2(start.x,end.y)]))
	checks.footprints(plots)
