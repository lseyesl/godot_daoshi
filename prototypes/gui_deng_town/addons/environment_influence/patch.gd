@tool
extends Node3D
## Place as a child of EnvironmentInfluence. Scale X and Z to stretch the falloff.
signal footprint_changed
enum Kind { DEPRESSION, SPRING, SHELTER, VEGETATION }
@export var kind: Kind = Kind.DEPRESSION:
	set(value):
		kind = value
		footprint_changed.emit()
@export_range(0.1,20.0) var radius := 1.0:
	set(value):
		radius = value
		footprint_changed.emit()
@export_range(0.0,1.0) var strength := 1.0:
	set(value):
		strength = value
		footprint_changed.emit()

func _enter_tree():
	set_notify_transform(true)

func _notification(what: int):
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_inside_tree():
		footprint_changed.emit()

func stamp(field: Node3D, images: Array, origin: Vector2, step: float) -> void:
	var tr := field.global_transform.affine_inverse()*global_transform
	var centre := Vector2(tr.origin.x,tr.origin.z)
	var axes := Transform2D(Vector2(tr.basis.x.x,tr.basis.x.z),Vector2(tr.basis.z.x,tr.basis.z.z),centre)
	if is_zero_approx(axes.determinant()):
		return
	var inverse := axes.affine_inverse()
	var reach := (axes.x.abs()+axes.y.abs())*radius
	var mask: Image = images[0]
	var pools: Image = images[1]
	var lo := Vector2i(((centre-reach-origin)/step).floor()).max(Vector2i.ZERO)
	var hi := Vector2i(((centre+reach-origin)/step).ceil()).min(mask.get_size())
	for y in range(lo.y,hi.y):
		for x in range(lo.x,hi.x):
			var distance := (inverse*(origin+Vector2(x+0.5,y+0.5)*step)).length()
			var f := strength*(1.0-smoothstep(radius*0.26,radius,distance))
			var c := mask.get_pixel(x,y)
			match kind:
				Kind.DEPRESSION:
					pools.set_pixel(x,y,Color(maxf(pools.get_pixel(x,y).r,f),0,0))
				Kind.SPRING:
					c.r = maxf(c.r,f)
				Kind.SHELTER:
					c.a = minf(c.a,1.0-f)
				Kind.VEGETATION:
					c.g = maxf(c.g,f)
			mask.set_pixel(x,y,c)
