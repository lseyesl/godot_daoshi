extends SceneTree
func _initialize():call_deferred("run")
func run():
	var model=preload("res://addons/character_system/visual.gd").new()
	model.profile=preload("res://characters/shen_zhao.tres")
	root.add_child(model)
	var look=preload("res://scripts/runtime/fire_appearance.gd").new()
	look.bind(model)
	print("Hair facets ",look.parts.size())
	assert(look.parts.size()>=6)
	var mat=look.parts[0][0]
	var original=mat.albedo_color
	look.advance(2,1.)
	var gray=mat.albedo_color
	look.advance(1,1.)
	assert(original.v<gray.v and gray.v<mat.albedo_color.v)
	assert(model.switch_profile(preload("res://characters/innkeeper.tres")))
	assert(model.switch_profile(preload("res://characters/shen_zhao.tres")))
	assert(look.parts[0][0].albedo_color==mat.albedo_color)
	look.advance(3,3.)
	assert(look.parts[0][0].albedo_color.is_equal_approx(original))
	model.free()
	print("PASS appearance swap")
	quit()
