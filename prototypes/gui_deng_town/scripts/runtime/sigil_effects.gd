extends Node3D
## Disposable visuals only. The house, character and ghosts keep their original state.
var seal:Node3D
var pulse:MeshInstance3D
var age:=0.
var attached:=false
var intensity:=0.

func reset():
	for child in get_children():child.queue_free()
	seal=null
	pulse=null
	intensity=0.

func tint(color:Color):
	var material=StandardMaterial3D.new()
	material.albedo_color=color
	material.emission_enabled=true
	material.emission=color
	material.emission_energy_multiplier=.52
	return material

func strip(at:Vector3,dimensions:Vector3,material):
	var piece=MeshInstance3D.new()
	piece.mesh=BoxMesh.new()
	piece.mesh.size=dimensions
	piece.material_override=material
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	seal.add_child(piece)
	piece.position=at
	return piece

func post(house,path):
	seal=Node3D.new()
	add_child(seal)
	seal.global_transform=house.global_transform.translated_local(Vector3(house.entry+.79,1.54,-.19))
	strip(Vector3.ZERO,Vector3(.145,.31,.004),tint(Color("dbaf52")))
	var red=tint(Color("902815"))
	for i in range(1,path.size()):
		var v:Vector2=(path[i]+path[i-1])*.0004
		var d:Vector2=(path[i]-path[i-1])*.0008
		strip(Vector3(-v.x,-v.y,-.004),Vector3(d.length(),.009,.003),red).rotation.z=d.angle()

func burst(point:Vector3,follow:bool):
	if pulse:pulse.queue_free()
	attached=follow
	age=0.
	intensity=1.
	pulse=MeshInstance3D.new()
	pulse.mesh=TorusMesh.new()
	pulse.mesh.inner_radius=.47
	pulse.mesh.outer_radius=.5
	pulse.mesh.rings=32
	pulse.mesh.ring_segments=5
	pulse.material_override=tint(Color("e6b564") if follow else Color("92d8cc"))
	pulse.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	pulse.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pulse)
	pulse.global_position=point

func advance(player,remaining:float,danger:bool,dt:float):
	if seal:
		if remaining<=0.:
			seal.queue_free()
			seal=null
		else:
			seal.rotation.z=sin(remaining*23.)*(.09 if danger else .012)
			if remaining<3.:
				for piece in seal.get_children():
					piece.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
					piece.material_override.albedo_color.a=remaining/3.
	if pulse:
		age+=dt
		intensity=maxf(0.,1.-age/1.25)
		if attached:pulse.global_position=player.global_position+Vector3.UP*.12
		else:pulse.position.y+=dt*.8
		pulse.scale=Vector3.ONE*(.35+age*1.8)
		pulse.material_override.albedo_color.a=intensity
		if intensity<=0.:
			pulse.queue_free()
			pulse=null
