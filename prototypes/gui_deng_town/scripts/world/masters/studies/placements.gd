extends RefCounted
## Art review only. Keys are species IDs, coordinates are surveyed XZ positions.
## Each specimen is drawn in world axes around its existing foot, in metres.
const Catalog=preload("../catalog.gd")
const SITES=[
	Vector2(-4.919258,62.93751),Vector2(-3.75,7.45),
	Vector2(1.,-31.),Vector2(-6.2249794,-38.5799522)
]

static func path(kind:int)->String:
	return "res://scripts/world/masters/studies/"+Catalog.NAMES[kind]+".res"

static func apply(tree:MeshInstance3D):
	var kind:int=tree.get_meta("master_kind")
	var base:=tree.global_position
	if Vector2(base.x,base.z).distance_to(SITES[kind])>.01:return
	var levels:=Catalog.read_pack(path(kind))
	if levels.is_empty():return
	for i in 3:
		if not levels[i].get_meta("to_coarser",null) is ArrayMesh:
			push_error("Stale tree study pack, rebake "+path(kind))
			return
	tree.set_meta("study_levels",levels)
	tree.global_transform=Transform3D(Basis.IDENTITY,base)
	tree.add_child(Handoff.new())

# Keep the same MeshInstance, material and world-space wind phase throughout.
# The logical level tracks the destination, even while the pair is visible.
class Handoff extends Node:
	const DURATION=.28
	var destination:ArrayMesh
	var coarse:=0.
	var direction:=0.

	func _init():
		name="TreeHandoff"
		set_process(false)

	func begin(levels,old:int,target:int):
		var current:MeshInstance3D=get_parent()
		var pair=levels[mini(old,target)].get_meta("to_coarser")
		direction=1. if target>old else -1.
		if current.mesh!=pair:
			coarse=0. if direction>0. else 1.
			current.mesh=pair
		destination=levels[target]
		current.set_instance_shader_parameter("handoff",coarse)
		set_process(true)

	func finish():
		if destination:
			get_parent().mesh=destination
			get_parent().set_instance_shader_parameter("handoff",0.)
			destination=null
		set_process(false)

	func _process(delta:float):
		advance(delta)

	func advance(delta:float):
		if delta<=0.:return
		if not destination:
			set_process(false)
			return
		coarse+=direction*delta/DURATION
		if coarse>=1. or coarse<=0.:finish()
		else:get_parent().set_instance_shader_parameter("handoff",coarse)
