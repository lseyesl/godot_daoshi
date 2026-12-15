extends RefCounted
## Geometry probes are supplied by the host in a shared coordinate system.
var counts := {}
var issues := []

func record(category: String, label: String, ok: bool, detail := "") -> void:
	counts[category] = counts.get(category,0)+1
	if not ok:
		issues.append({"type":category,"object":label,"detail":detail})

func grounded(label: String, point: Vector3, floor_y: float, depth := 0., tolerance := .01) -> void:
	var gap := point.y+depth-floor_y
	record("接地",label,is_finite(gap) and absf(gap)<=tolerance,"%s 高差 %.4f m"%[point,gap])

func seam(label: String, point: Vector3, floor_y: float, cover := .09) -> void:
	var shortfall := point.y+cover-floor_y
	record("接缝",label,is_finite(shortfall) and shortfall<=.00001,"%s 需再下沉 %.4f m"%[point,shortfall])

func footprints(polygons: Array) -> void:
	for i in polygons.size():
		for j in i:
			var overlap := Geometry2D.intersect_polygons(polygons[i],polygons[j])
			record("投影穿插","%d / %d"%[i,j],overlap.is_empty(),str(overlap))
