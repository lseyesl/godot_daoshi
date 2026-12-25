extends SceneTree

const Timber=preload("res://scenes/parts/joinery/timber.gd")
const Kit=preload("res://scenes/interiors/furniture_kit.gd")
const Trade=preload("res://scenes/interiors/trade_furnishings.gd")
const Details=preload("res://scenes/interiors/household_details.gd")
const Pots=preload("res://scenes/interiors/keepsakes.gd")
var errors=0
var cases=0
var peak=0

func sample(kind:String,grade:int,habit:String,w:float):
	var m=Timber.new()
	var pots=Pots.new()
	pots.m=m
	var plan={"mesh":m,"trade":kind,"furniture":Kit.new(m,kind,grade),"ceramics":pots,"tint":"906433"}
	plan.details=Details.new(8,{"means":grade},plan)
	plan.details.habit=habit
	var kit=Trade.new(plan)
	var craft=kind in ["paper","silk","dye"]
	if craft:kit.craft(Vector3.UP*.82,w)
	else:kit.stove(Vector3.ZERO,w)
	var mesh=m.finish()
	var area=mesh.get_aabb()
	var depth=.56 if craft else .84
	var space=AABB(Vector3(-w*.5,0,-depth*.5),Vector3(w,2.636,depth))
	# Allow the unsupported hem of hanging cloth to fall over the front edge.
	space.size.z+=.047
	if not space.grow(.002).encloses(area) or mesh.get_surface_count()!=1 or kit.names.is_empty():
		push_error("%s %d %s %.3f %s"%[kind,grade,habit,w,area])
		errors+=1
	peak=maxi(peak,mesh.get_faces().size()/3)
	cases+=1
	return hash(mesh.surface_get_arrays(0))

func _initialize():
	for kind in ["meal","mill","watch","net","herbs","silk","paper","dye"]:
		for grade in 3:
			var variants={}
			for habit in Details.HABITS:
				for w in [1.12,1.58]:
					if w<1.2 and kind in ["paper","silk","dye"]:w=1.2
					var signature=sample(kind,grade,habit,w)
					variants[signature]=true
					if signature!=sample(kind,grade,habit,w):
						push_error("unstable "+kind)
						errors+=1
			if variants.size()<4:
				push_error("missing routine variation "+kind)
				errors+=1
	print("Trade builds ",cases," peak triangles ",peak," errors ",errors)
	quit(int(errors>0))
