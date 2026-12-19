@tool
extends RefCounted
## Small opaque paint marks batched into the room's vertex-colour mesh.
var m

func _init(mesh):
	m=mesh

# Tapered brush strokes follow the grain. Origins are the actual contact surfaces.
func rub(p:Vector3,along:Vector3,across:Vector3,tone:String,n:=10):
	var normal=across.cross(along).normalized()
	for j in n:
		var f=j*2.39
		var a=p+across*(.39*sin(f))+along*(.17*cos(4*f))+normal*(.0016+.00013*j)
		var d=along*(.12+.18*absf(sin(f+.32)))
		var w=across*(.024+.026*absf(cos(f)))
		m.quad(a-d,a+d-w,a+d*.64+w,a-d*.78+w,tone)

func ring(p:Vector3,r:float,tone:String):
	for i in 18:
		if i in [3,4,11]:continue
		var u=Vector3.RIGHT.rotated(Vector3.UP,-TAU*i/18.)
		var v=u.rotated(Vector3.UP,-TAU/18.)
		var c=p+Vector3.UP*.002
		m.quad(c+u*r,c+v*r,c+v*(r+.006),c+u*(r+.009),tone)

func slipper(p:Vector3,yaw:float):
	var toe=Vector3.LEFT.rotated(Vector3.UP,yaw)
	var side=Vector3.BACK.rotated(Vector3.UP,yaw)
	for j in 6:
		var center=p+toe*(.105-j*.042)
		var width=[.083,.107,.106,.092,.078,.072][j]
		m.beam(center-side*width*.5,center+side*width*.5,.044,.022,"b39769")
		if j<3:
			m.beam(center+Vector3.UP*.036-side*width*.48,center+Vector3.UP*.036+side*width*.48,.043,.046+.015*j,"374047")
		else:
			for s in [-1,1]:
				var rim=center+side*width*.48*s+Vector3.UP*.029
				m.beam(rim-toe*.019,rim+toe*.019,.012,.042,"4a504c")
	m.beam(p+toe*.02+Vector3.UP*.076-side*.049,p+toe*.02+Vector3.UP*.076+side*.049,.014,.011,"af956c")

func weave(p:Vector3,size:Vector2,rich:bool):
	var color="62332d" if rich else "967648"
	m.box(p+Vector3.UP*.005,Vector3(size.x,.01,size.y),color)
	for s in [-1,1]:
		for margin in [.044,.078]:
			m.box(p+Vector3(s*(size.x*.5-margin),.012,0),Vector3(.013,.004,size.y-.04),"ceae73")
			m.box(p+Vector3(0,.012,s*(size.y*.5-margin)),Vector3(size.x-.04,.004,.013),"ceae73")
		for j in 19:
			m.box(p+Vector3((j-9)*size.x/20.,.006,s*size.y*.5),Vector3(.017,.007,.056+.023*cos(j)),"b69c64")
	if rich:
		for j in 5:
			var c=p+Vector3(0,.014,(j-2)*size.y*.155)
			for k in 4:
				var v=Vector3.RIGHT.rotated(Vector3.UP,k*PI*.5)
				m.beam(c+v*.109,c+v.rotated(Vector3.UP,PI*.5)*.109,.019,.004,"ba8f55")
	else:
		for j in 24:
			m.box(p+Vector3(0,.011,(j-12)*size.y/29.),Vector3(size.x-.18,.003,.011),"876842")
