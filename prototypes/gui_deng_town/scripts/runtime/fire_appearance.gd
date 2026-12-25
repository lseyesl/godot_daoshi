extends RefCounted
## Keep the source textures, normals and per-facet variations on the current skin.
var parts:=[]
var value:=3.

func bind(model):
	model.replaced.connect(refresh.bind(model))
	refresh(model)

func refresh(model):
	parts.clear()
	if not model.skin:return
	for part in model.skin.find_children("*","MeshInstance3D",true,false):
		if not part.mesh:continue
		for i in part.mesh.get_surface_count():
			var mat=part.get_active_material(i) as StandardMaterial3D
			if not mat:continue
			var id=mat.resource_name.to_lower()
			var hair=id=="loose hair" or part.name=="Hair Coil" or id.begins_with("hair") or id.begins_with("ear-back hair") or id.ends_with("weathered hair edge")
			var fine=id.ends_with("ash brow") or id.ends_with("soot moustache")
			if not hair and not fine:continue
			var copy=mat.duplicate()
			part.set_surface_override_material(i,copy)
			# The GNM coil uses the shared atlas. Lighten this instance only.
			if mat.albedo_texture:
				copy.emission_enabled = true
				copy.emission = Color(.62,.67,.69)
				copy.emission_energy_multiplier = 0.
			parts.append([copy,mat.albedo_color,.76 if fine else 1.,part.name])
	paint()

func advance(count:int,dt:float):
	if value==count:return
	value=move_toward(value,count,dt*1.35)
	paint()

func paint():
	var fade:float=[.98,.84,.47,0.][floori(value)]
	if value<3.:fade=lerpf(fade,[.98,.84,.47,0.][ceili(value)],fmod(value,1.))
	for part in parts:
		var base:Color=part[1]
		var white:=Color(.91,.92,.93,base.a).lightened(base.v*.35)
		if part[0].albedo_texture:
			part[0].emission_energy_multiplier = fade*.66
		else:
			part[0].albedo_color=base.lerp(white,fade*part[2])
