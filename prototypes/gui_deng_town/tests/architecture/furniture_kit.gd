extends SceneTree

const Kit=preload("res://scenes/interiors/furniture_kit.gd")
const Timber=preload("res://scenes/parts/joinery/timber.gd")
var errors=0

func inspect(name:String,m,bounds:Vector3):
	var mesh=m.finish()
	var area=mesh.get_aabb()
	var allowed=AABB(Vector3(-bounds.x*.5,0,-bounds.z*.5),bounds).grow(.001)
	var faces=mesh.get_faces()
	if absf(area.position.y)>.001 or not allowed.encloses(area) or mesh.get_surface_count()!=1 or faces.is_empty():
		push_error("%s out of bounds %s"%[name,area])
		errors+=1
	for i in range(0,faces.size(),3):
		if (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).length_squared()<1.e-14:
			push_error(name+" degenerate triangle")
			errors+=1
			break
	print(name," triangles ",faces.size()/3," bounds ",area)

func _initialize():
	for model in Kit.TABLES:
		var m=Timber.new()
		Kit.new(m,"meal",1).support(Vector3.ZERO,.83,.82,.48,model)
		inspect(model,m,Vector3(.83,.48,.82))
	for grade in 3:
		var m=Timber.new()
		var kit=Kit.new(m,"paper",grade)
		kit.writing(Vector3.ZERO)
		inspect(kit.desk+kit.lamp,m,Vector3(.77,1.016,.91))
		m=Timber.new()
		kit=Kit.new(m,"paper",grade)
		kit.stool(Vector3.ZERO,.333,.34)
		inspect(kit.seat,m,Vector3(.333,.398,.34))
	print("Furniture errors ",errors)
	quit(int(errors>0))
