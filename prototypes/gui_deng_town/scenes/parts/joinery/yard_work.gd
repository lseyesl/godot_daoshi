extends RefCounted
## A working bay has one solid bench or row of vats below the hanging fabric.
## The entire assembly joins the existing exterior cell, including its reverse face.
const Face=preload("frontage.gd")
const Profile=preload("res://scripts/street_profile.gd")
# Center X/Z, rotation about Y, trade. Local X follows the crossbar.
const BAYS=[
	[Vector2(-21.95,-57.06),180,"herbs"],
	[Vector2(-19.42,-57.06),176,"vats"],
	[Vector2(-2.3,-50.79),180,"silk"],
	[Vector2(.67,-51.14),90,"loom"],
	[Vector2(-33.12,-27.72),-30,"loom"],
	[Vector2(-16.66,14.78),0,"herbs"],
	[Vector2(19.66,-26.66),90,"indigo"],
	[Vector2(17.15,-24.78),-8,"vats"],
	[Vector2(-5.6,-21.54),18,"loom"],
	[Vector2(-10.92,-22.73),-82,"silk"],
]
const HALF=Vector2(1.13,.36)

static func occupied(p:Vector2,margin:float)->bool:
	for bay in BAYS:
		var q=(p-bay[0]).rotated(deg_to_rad(bay[1])).abs()-HALF
		if q.x<margin and q.y<margin:return true
	return false

static func build(street,land):
	for bay in BAYS:
		var p:Vector2=bay[0]
		var yaw=deg_to_rad(bay[1])
		var base=Vector3(p.x,Profile.ground(p,land),p.y)
		var apothecary=p.y< -56. and bay[2] in ["herbs","vats"]
		if apothecary:base.y=Profile.surface(p,land)+.09
		var frame=Transform3D(Basis(Vector3.UP,yaw),base)
		var part=Face.new(frame,2.26,0,0,false,false)
		var m=part.kit
		var kind=bay[2]
		if apothecary:drying_platform(street,part,frame,kind)
		var high=1.04 if kind=="vats" else (1.84 if kind=="herbs" else 2.27)
		for side in [-1,1]:
			var x=side*.96
			for z in [-.235,.235]:
				var point=frame*Vector3(x,0,z)
				var low=Profile.ground(Vector2(point.x,point.z),land)-base.y-.08
				var top=high if z>0 else (.24 if kind=="vats" else .72)
				m.box(Vector3(x,(low+top)*.5,z),Vector3(.095,top-low,.095),"543323")
			m.beam(Vector3(x,.38,-.25),Vector3(x,high*.72,.24),.063,.06,"795034")
		m.box(Vector3(0,.16 if kind=="vats" else .32,.22),Vector3(2,.1,.08),"563a29")
		m.box(Vector3(0,high,.23),Vector3(2.26,.09,.095),"70462e")
		var shelf=.24 if kind=="vats" else .72
		m.box(Vector3(0,shelf,0),Vector3(2.15,.09,.68),"714732")
		if kind=="vats":
			for j in 3:part.jar(Vector3((j-1)*.66,.285,0),2.36,"394653" if j!=1 else "634836")
		elif kind=="herbs":
			for j in 3:
				var x=(j-1)*.59
				m.box(Vector3(x,.81,0),Vector3(.55,.09,.47),"ad7546")
				m.box(Vector3(x,.87,0),Vector3(.48,.05,.4),["727040","a65b36","c39558"][j])
			for j in 9:
				m.box(Vector3((j-4)*.19,1.76,.21),Vector3(.025,.23,.026),"bc9a64")
				m.box(Vector3((j-4)*.19,1.47,.21),Vector3(.116,.49+.06*(j%3),.12),"928052" if j%2 else "ae8342",.13*(j%3-1))
		elif kind=="silk":
			# Skeins hang from the upper bar, with spare spindles on the bench.
			for j in 7:
				var x=(j-3)*.24
				var color=["ab6846","aa8f67","576675"][j%3]
				var length=.7+.11*(j%4)
				for side in [-1,1]:
					m.box(Vector3(x+side*.045,high-length*.5,.2),Vector3(.06,length,.065),color)
				m.box(Vector3(x,high-length,.2),Vector3(.15,.064,.068),color)
				m.box(Vector3(x,.94,-.12),Vector3(.034,.35,.034),"7c5031")
				m.box(Vector3(x,.92,-.12),Vector3(.135,.23,.135),color)
		else:
			var reverse=Face.Timber.new()
			for j in 3:
				var x=(j-1)*.58
				var blue=kind=="indigo" or j==1
				var length=1.45-.09*j if kind=="indigo" else 1.29-.17*j
				Face.rag(m,Vector3(x,high+.04,.16),.51,length,blue)
				Face.rag(reverse,Vector3(-x,high+.04,-.27),.51,length,blue)
				m.box(Vector3(x,high+.05,.215),Vector3(.51,.04,.18),"51617a" if blue else "9b523c")
				if j==0:part.jar(Vector3(x,.765,-.155),1.1,"785536")
				else:
					for k in j+1:m.box(Vector3(x,.8+k*.069,-.14),Vector3(.47,.065,.31),"485972" if k%2 else "b49569")
			street.collect_part(reverse.finish(),frame*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO),false)
		street.collect_part(m.finish(),frame,false)
		street.collider(base+Vector3.UP*high*.5,Vector3(2.15,high,.66),yaw)

# Two stepped stone plinths support level work surfaces above the lake bank.
# Props stay inside the registered bay. Local +Z faces the lane.
static func drying_platform(street,part,frame,kind):
	var m=part.kit
	var height=frame.origin.y+.22
	var center=Vector3(0,-height*.5,-.066)
	var size=Vector3(2.24,height,1.02)
	m.box(center,size,"585448")
	m.box(Vector3(0,-.07,-.063),Vector3(2.25,.14,1.04),"847565")
	street.collider(frame*center,size,frame.basis.get_euler().y)
	if kind=="herbs":
		# Bundles tied in pairs, roots fanning out above the sorting trays.
		for i in 9:
			var x=(i-4)*.19
			m.box(Vector3(x,1.56,.21),Vector3(.14,.043,.153),"62442c")
			for side in [-1,1]:
				m.box(Vector3(x+side*.046,1.34,.268),Vector3(.046,.246,.037),"847244" if i%2 else "ad7541",side*.32)
		for i in 3:
			for j in 7:
				m.box(Vector3((i-1)*.59+(j-3)*.057,.911,.1*sin(j*4.)),Vector3(.043,.032,.15),["939454","bf7950","d2ab66"][i],.14*sin(j))
	else:
		for i in [-1,0,1]:
			var x=.66*i
			# Paper medicine slips, two cloth covers and one open pot with a scoop.
			m.box(Vector3(x,.69,.308),Vector3(.157,.19,.019),"d3b17b",.09*i)
			for j in 3:m.box(Vector3(x,.646+j*.046,.321),Vector3(.075-.014*j,.012,.01),"5f3d2a")
			if i==0:
				m.box(Vector3(.093,1.04,0),Vector3(.036,.397,.051),"ad8151",-.53)
			else:
				m.box(Vector3(x,1.024,0),Vector3(.406,.059,.397),"8a4230")
				m.box(Vector3(x,1.069,0),Vector3(.198,.045,.18),"736151",.07*i)
