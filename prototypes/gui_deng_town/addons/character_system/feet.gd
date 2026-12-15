@tool
extends SkeletonModifier3D
## Physics raycasts run in the visual's physics callback. The modifier is transient.
var visual
var targets := {}
func _process_modification():
	for side in targets:
		visual.solve_limb(side,false,targets[side],1.)
