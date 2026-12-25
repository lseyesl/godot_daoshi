extends SceneTree
func _initialize():call_deferred("run")
func run():
	var model=preload("res://addons/character_system/visual.gd").new()
	model.profile=preload("res://characters/shen_zhao.tres")
	root.add_child(model)
	var look=preload("res://scripts/runtime/fire_appearance.gd").new()
	look.bind(model)
	print("Hair facets ",look.parts.size())
	var locks=look.parts.filter(func(p):return not p[0].albedo_texture)
	var coils=look.parts.filter(func(p):return p[3]=="Hair Coil")
	# Both temple locks and both wisps share one independently dyed surface.
	assert(locks.size()==1 and coils.size()==1 and look.parts.size()==2)
	var detail=model.skin.get_node("Detail")
	detail.prefetch(5.)
	while not detail.pending.is_empty():await process_frame
	for distance in [3.,8.,15.,26.]:
		detail.select_level(distance)
		for entry in look.parts:
			var part=model.skin.find_child(entry[3],true,false)
			var found=false
			for i in part.mesh.get_surface_count():
				if part.get_active_material(i)==entry[0]:found=true
			assert(found)
	var mat=locks[0][0]
	var original=mat.albedo_color
	look.advance(2,1.)
	var gray=mat.albedo_color
	var glow=coils[0][0].emission_energy_multiplier
	assert(glow>0.)
	look.advance(1,1.)
	assert(original.v<gray.v and gray.v<mat.albedo_color.v)
	assert(model.switch_profile(preload("res://characters/innkeeper.tres")))
	assert(model.switch_profile(preload("res://characters/shen_zhao.tres")))
	for part in look.parts:
		if part[3]=="Hair Coil":assert(part[0].emission_energy_multiplier>glow)
		else:assert(part[0].albedo_color==mat.albedo_color)
	look.advance(3,3.)
	for part in look.parts:
		if part[3]=="Hair Coil":assert(is_zero_approx(part[0].emission_energy_multiplier))
		else:assert(part[0].albedo_color.is_equal_approx(original))
	model.free()
	print("PASS appearance swap")
	quit()
