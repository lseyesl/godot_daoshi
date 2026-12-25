@tool
class_name TreeGrowthProfile
extends Resource
## Local dimensions in metres. A profile belongs to one tree.

@export_group("Trunk")
@export_range(2,12,.05,"suffix:m") var height := 5.8:
	set(value):
		height = value
		emit_changed()
@export_range(.08,.6,.01,"suffix:m") var radius := .22:
	set(value):
		radius = value
		emit_changed()
@export_range(.15,.8,.01) var first_branch := .32:
	set(value):
		first_branch = value
		emit_changed()

@export_group("Branching")
@export_range(1,4) var depth := 2:
	set(value):
		depth = value
		emit_changed()
@export_range(1,3) var children := 2:
	set(value):
		children = value
		emit_changed()
@export_range(0,1,.01) var probability := .84:
	set(value):
		probability = value
		emit_changed()
@export_range(.4,.85,.01) var length_decay := .62:
	set(value):
		length_decay = value
		emit_changed()
@export_range(.4,.85,.01) var radius_decay := .66:
	set(value):
		radius_decay = value
		emit_changed()

@export_group("Crown")
## Local XYZ in metres. Radii clamp to 0.35–8 m.
@export var radii := Vector3(3.2,2.5,2.85):
	set(value):
		radii = value.clamp(Vector3.ONE*.35,Vector3.ONE*8.)
		emit_changed()
## Local XYZ in metres. Radii clamp to 0.35–8 m.
@export var offset := Vector3.ZERO:
	set(value):
		offset = value
		emit_changed()
@export_range(0,1,.01) var fullness := .65:
	set(value):
		fullness = value
		emit_changed()

@export_group("Direction")
@export var direction := Vector3.RIGHT:
	set(value):
		direction = value
		emit_changed()
@export_range(0,1,.01) var strength := 0.0:
	set(value):
		strength = value
		emit_changed()
@export_range(0,1,.01) var environment_strength := .65:
	set(value):
		environment_strength = value
		emit_changed()
@export_range(0,1,.01) var wet_tint := .45:
	set(value):
		wet_tint = value
		emit_changed()

@export_group("Limits")
@export_range(12,256) var segments := 160:
	set(value):
		segments = value
		emit_changed()
@export_range(1,12) var attempts := 9:
	set(value):
		attempts = value
		emit_changed()
@export_range(1,4096) var queries := 1600:
	set(value):
		queries = value
		emit_changed()

static func preset(kind: int) -> TreeGrowthProfile:
	var p := TreeGrowthProfile.new()
	match kind:
		1:
			p.height = 5.35
			p.radius = .36
			p.depth = 3
			p.probability = .78
			p.first_branch = .23
			p.fullness = .12
			p.radii = Vector3(3.1,3.15,2.75)
		2:
			p.height = 4.55
			p.radius = .28
			p.first_branch = .29
			p.radii = Vector3(3.45,2.3,3.15)
			p.fullness = .84
		3:
			p.height = 6.3
			p.first_branch = .25
			p.radii = Vector3(2.36,3.1,2.25)
			p.fullness = .88
	return p
