extends RefCounted
## The west apron starts at x=97.5. Keep the stair and the lower hairpin free.
const Mason=preload("res://scenes/parts/joinery/timber.gd")
const Finish=preload("temple_finish.gd")
const TONES=["777567","65645b","726e62","686b63","68685e"]

static func install(hill,land):
	var blocks=Mason.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=784
	for side in [-1.,1.]:
		var start:=2.12
		var end:=12.7
		var ledge:=31.99
		for row in 24:
			var h:=.23 if row==0 else rng.randf_range(.32,.46)
			var along:=start
			var buried:=true
			while along<end:
				var width:=rng.randf_range(.82,1.54)
				if along==start and row%2:width=.58
				if end-along-width<.48:width=end-along
				var z:float=-27.+side*(along+width*.5)
				var x:=97.54-.095*(32.-ledge)
				var ground:=minf(land.height(x-.66,z-width*.5),land.height(x-.66,z+width*.5))
				if ledge>=ground-.65:
					buried=false
					var depth:=1.19 if row==0 else rng.randf_range(.86,1.)
					blocks.box(Vector3(x,ledge-h*.5,z),Vector3(depth,h-.009,width-.011),
						"888579" if row==0 else TONES[rng.randi_range(0,TONES.size()-1)])
				along+=width
			ledge-=h
			if buried:break
		# Recessed mortar behind the staggered joints.
		blocks.box(Vector3(97.96-.0475*(32.-ledge),(32.+ledge)*.5,-27.+side*(start+end)*.5),
			Vector3(1.4,31.95-ledge,end-start),"282923")
		for offset in [2.55,7.3,12.2]:
			var z:float=-27.+side*offset
			var toe:=maxf(ledge,minf(30.8,land.height(96.45,z)-.65))
			blocks.box(Vector3(97.05,(31.72+toe)*.5,z),Vector3(.76,31.72-toe,.6),"605f55")
			blocks.box(Vector3(97.05,31.76,z),Vector3(.94,.18,.77),"888576")
	# The north return steps back above the wood landing. Keep the first
	# four metres overhead clear, including the outside edge of the deck.
	for j in 10:
		var z:=-39.7-(j+.5)*1.13
		var inset:=smoothstep(-48.,-39.7,z)
		var x:=99.54-inset*1.26
		var toe:=minf(29.,land.height(x,z)-.55)
		var count:=ceili((31.95-toe)/.43)
		for i in count:
			var reach:=minf(x-97.39,maxf(0.,2.25-i*.285))
			var thickness:=1.47+reach
			var shade=TONES[(j*3+i*2)%TONES.size()]
			blocks.box(Vector3(x+.735-reach*.5,31.73-i*.43,z),
				Vector3(thickness,.426,1.127),shade)
	# Bed the projecting stone turn below the last flight into the slope.
	for i in 5:
		var y:=26.62-i*.42
		for j in 6:
			blocks.box(Vector3(83.29+j*1.085,y,-27.),
				Vector3(1.08,.413,4.88-.08*i),TONES[(j+i)%TONES.size()])
	var face=MeshInstance3D.new()
	face.name="GateFoundation"
	face.mesh=blocks.finish()
	face.material_override=Finish.finish(Finish.GRANITE,1.64,.69,30.)
	hill.add_child(face)
