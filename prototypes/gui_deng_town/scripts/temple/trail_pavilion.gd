extends RefCounted
## Joinery in metres around the four existing posts of the waterfall lookout.
const Timber=preload("res://scenes/parts/joinery/timber.gd")
const Finish=preload("res://scripts/temple/temple_finish.gd")

static func install(hill,center:Vector3):
	var frame=Timber.new()
	var stone=Timber.new()
	for x in [-2.,2.]:
		for z in [-2.,2.]:
			var foot:=Vector3(x,0,z)
			stone.box(foot+Vector3.UP*.06,Vector3(.41,.17,.41),"777567")
			stone.box(foot+Vector3.UP*.19,Vector3(.32,.10,.32),"908c77")
			frame.box(foot+Vector3.UP*2.84,Vector3(.34,.13,.34),"483025")
			frame.box(foot+Vector3.UP*3.19,Vector3(.56,.15,.56),"513228")
			for axis in [Vector3.RIGHT,Vector3.BACK]:
				var inside:Vector3=-axis*foot*.5
				frame.beam(foot+Vector3.UP*2.5,foot+inside*.62+Vector3.UP*3.,.105,.12,"64382a")
				frame.beam(foot-inside*.47+Vector3.UP*3.27,foot+inside*.47+Vector3.UP*3.27,.14,.12,"75432d")
	for side in [-1.,1.]:
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			var mid:Vector3=axis*2.*side+Vector3.UP*3.02
			var along:Vector3=axis.cross(Vector3.UP)*2.31
			frame.beam(mid-along,mid+along,.18,.235,"683c2b")
			var stripe:Vector3=mid+axis*.096*side-Vector3.UP*.054
			frame.beam(stripe-along,stripe+along,.022,.026,"aa7546")
		# Purlins immediately below the two eaves and ties across the gables.
		frame.box(Vector3(0,3.33,side*2.56),Vector3(5.26,.17,.16),"47302a")
		frame.box(Vector3(side*2.,3.36,0),Vector3(.16,.16,5.43),"654331")
	frame.box(Vector3(-1.65,2.98,-1.67),Vector3(.028,.66,.028),"392a22")
	for mesh in [frame,stone]:
		var part=MeshInstance3D.new()
		part.name="LookoutJoinery" if mesh==frame else "LookoutBases"
		part.mesh=mesh.finish()
		part.material_override=Finish.finish(Finish.WOOD if mesh==frame else Finish.GRANITE,1.7,.55,center.y)
		hill.add_child(part)
		part.position=center
