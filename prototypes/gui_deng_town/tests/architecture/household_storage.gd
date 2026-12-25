extends SceneTree
const Timber=preload("res://scenes/parts/joinery/timber.gd")
const Storage=preload("res://scenes/interiors/household_storage.gd")
const Kit=preload("res://scenes/interiors/furniture_kit.gd")
var errors=0
var cases=0

func inspect(builder,label,space):
	var mesh=builder.m.finish()
	var area=mesh.get_aabb()
	var bounds=AABB(Vector3(-space.x*.5,0,-space.z*.5),space)
	if not bounds.grow(.001).encloses(area) or absf(area.position.y)>.001 or mesh.get_surface_count()!=1:
		push_error("%s %s outside %s"%[label,area,bounds])
		errors+=1
	cases+=1
	print(label," triangles ",mesh.get_faces().size()/3," ",area)

func build(grade,kind):
	var m=Timber.new()
	var details={"goods":preload("res://scenes/interiors/soft_goods.gd").new(m),"dye":"625643","trim":"987657","habit":"working"}
	return Storage.new({"mesh":m,"furniture":Kit.new(m,kind,grade),"trade":kind,"details":details})

func _initialize():
	for grade in 3:
		for habit in ["fold","stock","working"]:
			var cabinet=build(grade,"stage")
			cabinet.details.habit=habit
			cabinet.cabinet(Vector3.DOWN*.18,1.58,4,4)
			if ("半开衣柜" in cabinet.names)!=(habit!="fold"):
				errors+=1
			inspect(cabinet,habit,Vector3(1.58,1.596,.52))
		for rotate in [false,true]:
			var b=build(grade,"cradle")
			b.bed(Vector3.ZERO,rotate)
			inspect(b,b.names[0],Vector3(.86,2.04,1.86) if rotate else Vector3(1.86,2.04,.86))
		for size in [Vector3(.656,.537,.342),Vector3(1.23,.518,.61)]:
			var c=build(grade,"silk")
			c.chest(Vector3.ZERO,size.x,size.z,size.y)
			inspect(c,c.names[0],size)
	for trade in ["net","mill"]:
		var b=build(2,trade)
		b.bin(Vector3.ZERO)
		inspect(b,b.names[0],Vector3(.425,.55,.419))
	print("Storage cases ",cases," errors ",errors)
	quit(int(errors>0))
