extends Node3D

func block(at:Vector3,size:Vector3,color:String,glow:=false):
	var view=MeshInstance3D.new()
	view.mesh=BoxMesh.new()
	view.scale=size
	view.position=at
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	if glow:
		mat.emission_enabled=true
		mat.emission=Color(color)
		mat.emission_energy_multiplier=1.8
	view.material_override=mat
	add_child(view)

func _ready():
	block(Vector3(0,-.14,-7),Vector3(42,.25,40),"253543")
	for i in 24:
		block(Vector3(0,0,4-i),Vector3(3,.1,.96),"5b6365")
	for i in 6:
		var z=1.-4.*i
		for side in [-1,1]:
			var p=Vector3(side*2.3,0,z)
			block(p+Vector3.UP*1.8,Vector3(.32,3.6,.32),"663b26")
			if i%2==0:
				var lamp=OmniLight3D.new()
				add_child(lamp)
				lamp.position=p+Vector3(-side*.51,2.43,0)
				lamp.light_color=Color("ffac5e")
				lamp.light_energy=2.3
				lamp.omni_range=4.8
				block(lamp.position,Vector3(.39,.61,.39),"ff8a32",true)
				block(lamp.position+Vector3.UP*.46,Vector3(.04,.32,.04),"34231d")
		block(Vector3(0,3.07,z),Vector3(5.8,.35,.41),"674032")
		block(Vector3(0,3.57,z),Vector3(6.5,.25,.95),"414d54")

func _unhandled_key_input(event):
	if not event.pressed or event.echo:return
	for bank in [$Low,$Upper]:
		match event.keycode:
			KEY_F:bank.frozen=not bank.frozen
			KEY_R:bank.reset_phase()
			KEY_SPACE:bank.enabled=not bank.enabled
			KEY_Q:bank.quality=1-bank.quality
			KEY_N:bank.daylight=1.-bank.daylight
		bank.refresh()
