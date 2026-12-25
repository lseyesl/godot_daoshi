extends SceneTree
const Bank=preload("res://addons/local_fog/bank.gd")
var failures=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	if not ok:
		push_error(label)
		failures+=1
func run():
	var bank=Bank.new()
	root.add_child(bank)
	bank.phase=6.
	var start=bank.drift
	bank.frozen=true
	bank._process(1.)
	check(bank.drift==start,"phase frozen")
	bank.frozen=false
	bank._process(2.)
	check(bank.drift!=start,"flow")
	bank.reset_phase()
	check(bank.drift==start,"repeatable")
	bank.wind=Vector2.ZERO
	bank._process(3.)
	check(bank.drift==start,"stopped")
	bank.apply_weather(1.,0.)
	var dry=bank.surface.get_shader_parameter("strength")
	bank.apply_weather(0.,1.)
	check(bank.surface.get_shader_parameter("strength")>dry,"weather and night")
	bank.size=Vector3(12,2,5)
	for i in 50:bank.refresh()
	check(bank.volume.scale==bank.size*.5 and bank.get_child_count(true)==1,"one volume")
	var packed=PackedScene.new()
	check(packed.pack(bank)==OK and ResourceSaver.save(packed,"user://local_fog.tscn")==OK,"serialize")
	var copy=load("user://local_fog.tscn").instantiate()
	root.add_child(copy)
	check(copy.surface!=bank.surface and copy.size==bank.size and copy.get_child_count(true)==1,"reload isolated")
	# No chord of the proxy may cut into the analytical fog volume.
	var vertices=copy.volume.mesh.get_faces()
	var min_radius=INF
	for i in range(0,vertices.size(),3):
		var a=vertices[i]
		var normal=(vertices[i+1]-a).cross(vertices[i+2]-a)
		if normal.length_squared()>1e-10:
			min_radius=minf(min_radius,absf(normal.normalized().dot(a)))
	check(min_radius>=1. and min_radius<1.05,"shell contains unit ellipsoid")
	bank.enabled=false
	bank.refresh()
	check(not bank.volume.visible and copy.volume.visible,"independent")
	copy.free()
	bank.free()
	print("Local fog failures ",failures)
	quit(int(failures>0))
