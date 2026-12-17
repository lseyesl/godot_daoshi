extends RefCounted
var pulse:=AudioStreamPlayer.new()
var breath:=AudioStreamPlayer.new()
var ember:=MeshInstance3D.new()
var life:=0.
var beat:=0.

# A pair of damped low tones and filtered air, generated once per town.
func sample(air:bool)->AudioStreamWAV:
	var wav=AudioStreamWAV.new()
	wav.mix_rate=16000
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes=PackedByteArray()
	var rng=RandomNumberGenerator.new()
	rng.seed=317
	var wind=0.
	for i in (19200 if air else 6400):
		var t=i/16000.
		var v=0.
		if air:
			wind=lerpf(wind,rng.randf_range(-1.,1.),.17)
			v=wind*sin(PI*t/1.2)*(.65+.35*sin(8.*t))
		else:
			var u=fmod(t,.2)
			v=sin(TAU*76.*u)*exp(-27.*u)*(.86 if t<.2 else .46)
		bytes.append(int(v*32000.)&255)
		bytes.append((int(v*32000.)>>8)&255)
	wav.data=bytes
	return wav

func bind(host:Node,body:Node3D):
	host.add_child(pulse)
	host.add_child(breath)
	pulse.stream=sample(false)
	breath.stream=sample(true)
	breath.volume_db=-7.
	var mesh=SphereMesh.new()
	mesh.radius=.033
	mesh.height=.145
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("ffb348")
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled=true
	mat.emission=Color("ffa039")
	mesh.material=mat
	ember.mesh=mesh
	ember.hide()
	body.add_child(ember)

func lost(left:int,height:float):
	life=.85
	beat=.6
	ember.position=Vector3([0.,-.247,.247][left],height*(1.24 if left==0 else .94),0)
	ember.show()
	breath.play()

func clear():
	life=0.
	beat=0.
	ember.hide()
	breath.stop()
	pulse.stop()

func advance(dt:float,left:int,quiet:bool):
	if quiet or left==3:
		if life>0. or pulse.playing or breath.playing:clear()
		return
	if life>0.:
		life=maxf(0.,life-dt)
		ember.position.y+=dt*.23
		ember.visible=life>.01
		ember.scale=Vector3(1.,1.+.32*sin(37.*life),1.)*maxf(.01,life*1.25)
	beat-=dt
	if beat<=0.:
		beat=[.63,1.05,3.1][left]
		pulse.volume_db=[-11.,-15.,-21.][left]
		pulse.play()
