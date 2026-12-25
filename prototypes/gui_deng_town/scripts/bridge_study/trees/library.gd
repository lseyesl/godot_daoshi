extends RefCounted
const ROOT := "res://scripts/bridge_study/trees/"

static func levels(kind:int)->Array[ArrayMesh]:
	var result:Array[ArrayMesh]=[]
	if kind==0 or kind==2:
		var pack:Resource=load(ROOT+("willow.res" if kind==2 else "pine.res"))
		result.assign(pack.get_meta("levels"))
	return result
