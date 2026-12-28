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
	tree.set_meta("study_levels",levels)
	tree.global_transform=Transform3D(Basis.IDENTITY,base)
	tree.add_child(Handoff.new())

# Complementary, opaque screen masks. Both meshes share one material and wind
# clock. The second draw exists only while walking through an adjacent band.
class Handoff extends MeshInstance3D:
	const DURATION=.28
	var remaining:=0.

	func _init():
		name="TreeHandoff"
		visible=false
		set_process(false)

	func begin(old:Mesh):
		var current:MeshInstance3D=get_parent()
		layers=current.layers
		cast_shadow=current.cast_shadow
		mesh=old
		material_override=current.get_active_material(0)
		remaining=DURATION
		visible=true
		set_process(true)
		_process(0.)

	func _process(delta:float):
		remaining=maxf(0.,remaining-delta)
		var fraction=remaining/DURATION
		get_parent().set_instance_shader_parameter("handoff",fraction)
		set_instance_shader_parameter("handoff",-fraction)
		if not remaining:
			visible=false
			mesh=null
			material_override=null
			set_process(false)
