extends SceneTree
const Kit=preload("res://scenes/interiors/furniture_kit.gd")
const Effects=preload("res://scenes/interiors/personal_effects.gd")
const Timber=preload("res://scenes/parts/joinery/timber.gd")
const Goods=preload("res://scenes/interiors/soft_goods.gd")
var cases=0
var errors=0
var peak=0

func sample(kind,grade,habit,slot):
	var m=Timber.new()
	var kit=Kit.new(m,kind,grade)
	var details={"goods":Goods.new(m),"dye":"654737","trim":"a69a74","habit":habit}
	var effects=Effects.new({"mesh":m,"furniture":kit,"details":details,"trade":kind})
	var size:Vector3
	var low=0.
	match slot:
		"meal":
			effects.leftovers(Vector3.ZERO)
			size=Vector3(.594,.14,.53)
		"under":
			effects.tucked(Vector3.ZERO,1.21)
			size=Vector3(.93,.293,.52)
		"drying":
			effects.clothes(Vector3.ZERO,1.52,.52)
			size=Vector3(1.52,1.18,.52)
			low=-.31
		"desk":
			effects.personal_desk(Vector3.ZERO)
			size=Vector3(.77,.55,.91)
		"shoes":
			effects.shoes(Vector3.ZERO)
			size=Vector3(.47,.12,.61)
		"chest":
			effects.chest(Vector3.ZERO,.656)
			size=Vector3(.656,.342,.342)
		_:
			effects.rear(Vector3.ZERO,1.32,.52,slot)
			size=Vector3(1.32,1.18,.52)
			low=-.31
	var mesh=m.finish()
	var area=mesh.get_aabb()
	var allowed=AABB(Vector3(-size.x*.5,low,-size.z*.5),size)
	var valid=allowed.grow(.002).encloses(area) and mesh.get_surface_count()==1
	if slot=="desk":
		var lamp=Vector3(-.07,0,.17)
		for v in mesh.get_faces():
			if Vector2(v.x-lamp.x,v.z-lamp.z).length()<.12:valid=false
	if not valid or effects.names.is_empty():
		errors+=1
		push_error("%s %s %s %s %s"%[kind,grade,habit,slot,area])
	cases+=1
	peak=maxi(peak,mesh.get_faces().size()/3)
	return hash(mesh.surface_get_arrays(0))

func _initialize():
	for kind in ["cradle","watch","paper","stage","dye","silk","net","meal","mill","herbs"]:
		var slots=["desk","meal","under"]
		if kind=="cradle":slots.append("chest")
		if kind in ["meal","net","watch","mill"]:slots.append("supper")
		if kind in ["dye","silk","paper"]:slots.append_array(["linen","drying"])
		if kind in ["meal","net","watch","silk","dye","cradle"]:slots.append("shoes")
		for grade in 3:
			for habit in ["working","fold","stock"]:
				for slot in slots:
					if sample(kind,grade,habit,slot)!=sample(kind,grade,habit,slot):
						push_error("unstable "+kind)
						errors+=1
	print("Personal effects builds ",cases," peak triangles ",peak," errors ",errors)
	quit(int(errors>0))
