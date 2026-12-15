@tool
extends MeshInstance3D
## Paper and timber are separate layers behind a stepped frame.
const W=1.22
const H=1.26
func _init():
	var m=preload("timber.gd").new()
	m.box(Vector3(0,.63,.135),Vector3(W,H,.08),"241f1d")
	for s in [-1,1]:
		m.box(Vector3(.278*s,.63,.083),Vector3(.54,1.12,.04),"b8a583")
		m.box(Vector3(.615*s,.63,-.012),Vector3(.109,1.26,.212),"4a3022")
		m.box(Vector3(.541*s,.63,.007),Vector3(.048,1.14,.107),"765038")
		for x in [.139,.394]:
			m.box(Vector3(x*s,.63,.015),Vector3(.033,1.14,.068),"5e3927")
		for y in [.246,1.014]:
			m.box(Vector3(.266*s,y,.001),Vector3(.52,.036,.068),"583427")
		for y in [.155,1.105]:
			m.box(Vector3(.266*s,y,.012),Vector3(.036,.18,.063),"583427")
	for y in [0.,H]:
		m.box(Vector3(0,y,-.027),Vector3(1.42,.128,.248),"513526")
	m.box(Vector3(0,.63,-.023),Vector3(.074,1.16,.09),"4f3021")
	m.box(Vector3(0,-.085,-.087),Vector3(1.52,.082,.321),"78513a")
	mesh=m.finish()
