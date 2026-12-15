extends RefCounted

static func jitter(rng: RandomNumberGenerator, centre: Vector2, radius: Vector2) -> Vector2:
	return centre + Vector2(rng.randf_range(-radius.x,radius.x), rng.randf_range(-radius.y,radius.y))

static func available(grid: Dictionary, p: Vector2, spacing: float) -> bool:
	var cell := Vector2i((p/spacing).floor())
	for x in range(-1,2):
		for y in range(-1,2):
			for other in grid.get(cell+Vector2i(x,y), []):
				if p.distance_squared_to(other) < spacing*spacing:
					return false
	return true
