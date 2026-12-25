extends SceneTree
const Sound=preload("res://addons/audio_horror/soundscape.gd")
func _initialize():call_deferred("run")
func run():
	var buses=AudioServer.bus_count
	var s=Sound.new()
	var other=Sound.new()
	root.add_child(s)
	root.add_child(other)
	assert(s.bus_name!=other.bus_name and AudioServer.bus_count==buses+2)
	other.free()
	var wall=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	wall.add_child(shape)
	root.add_child(wall)
	wall.position=Vector3.BACK*2
	for i in 3:await physics_frame
	var back=Vector3.BACK
	var seen=[]
	s.sounded.connect(func(id,_p):seen.append(id))
	assert(s.offer("snap",back*4,back*3,-back,-7.,1.,true,1.,"bare"))
	assert(not s.offer("dog",back,back,-back,-9.))
	for i in 11:s.advance(.1,Vector3.ZERO,-back,"hall",false)
	assert(s.hush>.9 and s.blocked and s.filter.cutoff_hz<1400 and s.reverb.wet>.3)
	assert(seen==["snap"])
	wall.free()
	await physics_frame
	for i in 11:s.advance(.1,Vector3.ZERO,-back,"street",false)
	assert(seen==["snap","bare"] and not s.blocked and s.filter.cutoff_hz>15000)
	for i in 3:s.advance(.1,Vector3.ZERO,back,"street",false)
	assert(s.active=="" and not s.available("dog"))
	s.advance(14.,Vector3.ZERO,back,"street",false)
	assert(s.hush==0. and not s.available("snap") and s.available("dog"))
	s.offer("above",back*3,-back*3,-back,-10.,0.)
	s.advance(.9,Vector3.ZERO,-back,"house",false)
	assert(s.voice.global_position.z<3.)
	s.advance(.1,Vector3.ZERO,-back,"house",true)
	assert(not s.voice.playing and s.active=="")
	s.reset()
	assert(s.available("snap"))
	s.offer("above",back,back,-back,-9.)
	s.advance(.1,Vector3.ZERO,-back,"house",true)
	s.advance(2.1,Vector3.ZERO,-back,"house",false)
	assert(s.available("above") and not s.history.has("above"))
	s.free()
	# Let the audio thread release its last playback before shutting the engine down.
	await create_timer(.3).timeout
	assert(AudioServer.bus_count==buses)
	print("PASS spatial, wall, look, cooldown, priority, reset and bus cleanup")
	quit()
