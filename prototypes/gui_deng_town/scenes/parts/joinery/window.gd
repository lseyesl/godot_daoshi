@tool
extends MeshInstance3D
## Paper and timber are separate layers behind a stepped frame.
const W=1.22
const H=1.26
enum Style { PAPER, DIAMOND, TORN, SHUTTER, MOON, SCREEN, SLATS }
@export var style:Style=Style.PAPER:
	set(value):
		style=value
		rebuild()
func _init():
	rebuild()

func rebuild():
	mesh=piece(0)

# 0 original, 1 operable panel, 2 casing, 3 complete two-sided indoor window.
func piece(part:int):
	var m=preload("timber.gd").new()
	m.relief=.56
	if part==0:m.box(Vector3(0,.63,.135),Vector3(W,H,.08),"241f1d")
	for s in [-1,1]:
		if part!=1:
			m.box(Vector3(.615*s,.63,-.012),Vector3(.109,1.26,.212),"4a3022")
			m.box(Vector3(.582*s,.63,-.126),Vector3(.025,1.16,.026),"855535")
			for y in [.115,1.145]:
				m.box(Vector3(.611*s,y,-.124),Vector3(.081,.057,.036),"35241d")
		if part==2:continue
		if style==Style.SHUTTER:
			for i in 4:
				m.box(Vector3((.079+i*.133)*s,.63,.041),Vector3(.129,1.12,.09),["59402d","493328","644734","543929"][i])
			for y in [.21,.99]:
				m.box(Vector3(.274*s,y,-.039),Vector3(.523,.086,.078),"36241b",s*.043)
				for x in [-.2,.2]:
					m.box(Vector3(.274*s+x,y+x*s*.043,-.085),Vector3(.034,.034,.018),"947048",PI/4)
		elif style==Style.TORN:
			# The two ragged edges meet at the ends of each tear. Sample in
			# increasing local X so both halves face the street (-Z).
			var lower=[.66,.66,.61,.63,.53,.42,.57,.54,.67,.66,.66] if s>0 else [.47,.47,.46,.41,.38,.47,.47,.47,.47,.47,.47]
			var upper=[.66,.66,.77,.74,.91,.84,.87,.71,.67,.66,.66] if s>0 else [.47,.47,.55,.75,.62,.47,.47,.47,.47,.47,.47]
			for i in 10:
				var x=.278*s-.27+i*.054
				var a=Vector3(x,lower[i],.062)
				var b=Vector3(x+.054,lower[i+1],.062)
				var c=Vector3(x,upper[i],.062)
				var d=Vector3(x+.054,upper[i+1],.062)
				m.quad(Vector3(x,.065,.062),Vector3(b.x,.065,.062),b,a,"917e61")
				m.quad(c,d,Vector3(b.x,1.19,.062),Vector3(x,1.19,.062),"917e61")
				if upper[i]>lower[i] and upper[i+1]>lower[i+1]:
					m.quad(d,c,c+Vector3(0,-.015,-.013),d+Vector3(0,-.015,-.013),"b19b78")
		else:
			m.box(Vector3(.278*s,.63,.083),Vector3(.54,1.12,.04),"b8a583" if style==Style.PAPER else "a6997a")
		m.box(Vector3(.541*s,.63,.007),Vector3(.048,1.14,.107),"765038")
		if style==Style.SHUTTER:continue
		if style==Style.MOON:
			for j in 12:
				var angle=PI*(j+.5)/12
				m.box(Vector3(.422*sin(angle)*s,.63+.422*cos(angle),-.054),Vector3(.115,.051,.067),"61331f",-angle*s)
			for dx in [.11,.24,.35]:
				m.box(Vector3(dx*s,.63,.008),Vector3(.024,2.*sqrt(.178-dx*dx),.056),"4c3121")
			for signum in [-1,1]:
				m.box(Vector3(.412*s,.63+.386*signum,-.021),Vector3(.28,.044,.059),"533225")
			continue
		if style==Style.SCREEN:
			for i in 4:
				m.box(Vector3((.074+.132*i)*s,.63,-.009),Vector3(.027,1.14,.062),"4d2c1c")
			for y in [.21,.37,.89,1.05]:
				m.box(Vector3(.28*s,y,-.016),Vector3(.55,.029,.06),"603923")
			continue
		if style==Style.SLATS:
			for i in 8:
				m.box(Vector3(.279*s,.148+i*.137,-.019),Vector3(.524,.09,.103),"64442d" if i%2 else "553322")
			continue
		if style==Style.DIAMOND:
			for a in [-1,1]:
				for b in [-1,1]:
					m.box(Vector3(.266*s+.117*a,.63+.117*b,-.01),Vector3(.346,.036,.062),"462c20",-a*b*PI/4)
			for y in [.326,.934]:
				m.box(Vector3(.266*s,y,-.021),Vector3(.52,.035,.055),"553325")
		for x in [.139,.394]:
			m.box(Vector3(x*s,.63,.015),Vector3(.033,1.14,.068),"5e3927")
		for y in [.246,1.014]:
			m.box(Vector3(.266*s,y,.001),Vector3(.52,.036,.068),"583427")
		for y in [.155,1.105]:
			m.box(Vector3(.266*s,y,.012),Vector3(.036,.18,.063),"583427")
	if part!=2:m.box(Vector3(0,.63,-.023),Vector3(.074,1.16,.09),"4f3021")
	if part in [1,3]:
		for x in [-.54,0.,.54]:
			m.box(Vector3(x,.63,.123),Vector3(.053,1.2,.058),"563424")
		for y in [.08,.31,.98,1.18]:
			m.box(Vector3(0,y,.133),Vector3(1.15,.053,.062),"684531")
	if part==1:return m.finish()
	for y in [0.,H]:
		m.box(Vector3(0,y,-.027),Vector3(1.42,.128,.248),"513526")
	m.box(Vector3(0,-.085,-.087),Vector3(1.52,.082,.321),"78513a")
	return m.finish()

# Street-side proxy for fixed windows. Never replace a hinged leaf or its casing.
func distant(style_id):
	var m=preload("timber.gd").new()
	var wood=style_id in [Style.SHUTTER,Style.SLATS]
	m.box(Vector3(0,.63,.048),Vector3(1.31,1.29,.108),"493328")
	var tint="5f4230" if wood else ("83745d" if style_id==Style.TORN else "9a8a6c")
	# Only the opaque backing needs depth at >16 m. Retain the exact
	# exterior faces and normal (-Z) of the inset paper and crossbars.
	for s in [-1,1]:
		var x=.278*s
		m.quad(Vector3(x-.2545,.085,-.029),Vector3(x+.2545,.085,-.029),
			Vector3(x+.2545,1.175,-.029),Vector3(x-.2545,1.175,-.029),tint)
	for h in [.32,.94]:
		m.quad(Vector3(-.555,h-.026,-.054),Vector3(.555,h-.026,-.054),
			Vector3(.555,h+.026,-.054),Vector3(-.555,h+.026,-.054),"523421")
	return m.finish()
