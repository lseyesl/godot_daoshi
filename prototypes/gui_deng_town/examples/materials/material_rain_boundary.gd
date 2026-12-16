@tool
extends Node3D
## Clip the existing rain particle curtain at the division between the two yards.
func environment_shapes(target:Node3D)->Array:
	var points:=PackedVector2Array()
	for v in [Vector3(0,0,-25),Vector3(25,0,-25),Vector3(25,0,25),Vector3(0,0,25)]:
		var p:=target.to_local(to_global(v))
		points.append(Vector2(p.x,p.z))
	return [{"kind":"shelter","points":points}]
