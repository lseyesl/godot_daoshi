extends RefCounted
## Fixed reference cameras identify the four landmarks by species and XZ.
const Pines=preload("pine_layout.gd")
const Streets=preload("street_layout.gd")
const Catalog=preload("../catalog.gd")
const SITES=[
	Vector2(-4.919258,62.93751),Vector2(-3.75,7.45),
	Vector2(1.,-31.),Vector2(-6.2249794,-38.5799522)
]

static func path(kind:int)->String:
	return "res://scripts/world/masters/studies/"+Catalog.NAMES[kind]+".res"

static var legacy:bool="--legacy-trees" in OS.get_cmdline_user_args()
static var _packs:={}
static var _radii := {}

# Measure all levels once per species, including the larger distant brush cards.
static func radius(kind:int)->float:
	if not _radii.has(kind):
		var r2=0.
		for mesh in levels(kind):
			for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				r2=maxf(r2,v.x*v.x+v.z*v.z)
		_radii[kind]=sqrt(r2)
	return _radii[kind]

static func levels(kind:int)->Array[ArrayMesh]:
	if legacy:return Catalog.load_levels(kind)
	if not _packs.has(kind):
		var meshes:=Catalog.read_pack(path(kind))
		if meshes.is_empty():return []
		for i in 3:
			if not meshes[i].get_meta("to_coarser",null) is ArrayMesh:
				push_error("Stale town tree pack, rebake "+path(kind))
				return []
		_packs[kind]=meshes
	return _packs[kind]

static func is_landmark(tree:MeshInstance3D)->bool:
	var base:=tree.global_position
	return Vector2(base.x,base.z).distance_to(SITES[tree.get_meta("master_kind")])<=.01

static func apply(tree:MeshInstance3D):
	if legacy:return
	var kind:int=tree.get_meta("master_kind")
	var tr:=tree.global_transform
	tr.basis=Pines.basis_at(tr.origin,tr.basis) if kind==0 else Streets.basis_at(kind,tr.origin,tr.basis)
	tree.global_transform=tr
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
