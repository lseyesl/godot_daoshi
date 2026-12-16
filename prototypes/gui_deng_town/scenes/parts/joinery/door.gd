@tool
extends MeshInstance3D
## Sill origin. Opening 1.36 x 2.24 m, including a recessed pair of leaves.
const W=1.36
const H=2.24
enum Style { PLAIN, PANEL, SEALED }
@export var style:Style=Style.PLAIN:
	set(value):
		style=value
		rebuild()
func _init():
	rebuild()

func rebuild():
	mesh=piece(0)

# 0 is the original prop, 2 the fixed jamb, -1/+1 the two moving leaves.
func piece(part:int):
	var m=preload("timber.gd").new()
	if part==0:m.box(Vector3(0,H*.5,.14),Vector3(W,H,.08),"211b18")
	if part in [0,2]:
		m.box(Vector3(0,.05,-.064),Vector3(1.68,.14,.4),"777164")
		m.box(Vector3(0,H,-.034),Vector3(1.7,.16,.26),"482d20")
		m.box(Vector3(0,H+.102,-.062),Vector3(1.79,.052,.31),"765238")
		for s in [-1,1]:
			m.box(Vector3(.69*s,1.12,0),Vector3(.15,2.24,.26),"543325")
			m.box(Vector3(.69*s,.22,-.03),Vector3(.21,.26,.31),"676157")
			m.box(Vector3(.31*s,2.24,-.19),Vector3(.12,.1,.09),"997446")
	if part==2:return m.finish()
	for s in [-1,1]:
		if part!=0 and part!=s:continue
		if part!=0:
			m.box(Vector3(.307*s,1.14,.108),Vector3(.615,2.12,.03),"492e20")
			for y in [.38,1.81]:m.box(Vector3(.308*s,y,.143),Vector3(.59,.082,.057),"67422b")
		for i in 5:
			m.box(Vector3((.064+i*.122)*s,1.14,.057),Vector3(.118,2.04,.09),["603826","68402c","553427","6e4431","583627"][i])
		if style==Style.PANEL:
			for y in [.43,1.85]:
				m.box(Vector3(.308*s,y,-.016),Vector3(.44,.333,.052),"39231c")
				m.box(Vector3(.308*s,y,-.047),Vector3(.381,.266,.036),"75422c")
				m.box(Vector3(.308*s,y,-.077),Vector3(.126,.126,.026),"472b1c",PI/4)
		if style==Style.SEALED and part==0:
			var angle=.16*s
			var y=.57 if s==1 else 1.76
			m.box(Vector3(0,y,-.208),Vector3(1.51,.132,.065),"725237",angle)
			for end in [-1,1]:
				m.box(Vector3(end*.664,y+end*.664*tan(angle),-.246),Vector3(.035,.035,.018),"342820",angle)
		for x in [.046,.567]:
			m.box(Vector3(x*s,1.142,-.011),Vector3(.081,2.03,.072),"49291d")
		for y in [.21,.65,1.62,2.08]:
			m.box(Vector3(.307*s,y,-.026),Vector3(.6,.088,.07),"472a20")
			for x in [.06,.55]:
				m.box(Vector3(x*s,y,-.07),Vector3(.031,.031,.024),"b69158",PI/4)
		m.box(Vector3(.143*s,1.18,-.041),Vector3(.166,.166,.074),"362d23",PI/4)
		m.box(Vector3(.143*s,1.18,-.09),Vector3(.06,.058,.091),"b38b4b")
		for j in 10:
			var a=TAU*j/10
			m.box(Vector3(.143*s-.075*sin(a),1.116+.075*cos(a),-.124),Vector3(.052,.019,.022),"b48952",a)
	return m.finish()
