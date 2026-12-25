@tool
extends RefCounted
## Occupied surfaces only. No physics, investigation slots or global random state.
const HABITS=["fold","stock","working"]
# Keep household routine independent from income and the circumstances of departure.
const ROUTINES={
	"fold":[2,6,9,13,15,18,20,24,27,31,35,40,44,47,50],
	"stock":[4,5,7,11,14,16,23,28,29,33,36,38,42,45,49],
	"working":[8,10,12,17,22,26,32,34,37,39,41,43,46,48]
}
var habit:String
var means:int
var kind:String
var dye:String
var trim:String
var m
var goods
var pots
var rng=RandomNumberGenerator.new()

func _init(lot:int,look:Dictionary,plan):
	kind=plan.trade
	means=look.means
	rng.seed=hash([lot,kind,"household-v1"])
	habit=HABITS[rng.randi_range(0,2)]
	for key in ROUTINES:
		if lot in ROUTINES[key]:habit=key
	m=plan.mesh
	pots=plan.ceramics
	goods=preload("soft_goods.gd").new(m)
	dye=Color(plan.tint).lerp(Color(["6b7267","435771","995136","b58851"][rng.randi_range(0,3)]),.28).to_html(false)
	trim=["ab916c","d2b479","dca951"][means]

func runner(p:Vector3,length:float):
	var width=[.78,.94,1.12][means]
	m.box(p,Vector3(width,.009,length),dye)
	for signum in [-1,1]:
		for j in means+1:
			m.box(p+Vector3(signum*(width*.5-.043-j*.032),.007,0),Vector3(.015,.006,length-.025),trim)
		for j in 2:
			m.box(p+Vector3(0,.007,signum*(length*.5-.039-j*.035)),Vector3(width-.054,.006,.013),trim)
		if means==2:
			for j in 5:
				goods.box(p+Vector3(.134*(j-2),.008,signum*(length*.5-.147)),Vector3(.061,.006,.061),trim,PI*.25)
	if means==0:
		var patch=p+Vector3(.21,.007,length*.17)
		goods.box(patch,Vector3(.185,.007,.13),"887458",.09)
		for j in 5:m.box(patch+Vector3(.033*(j-2),.005,.042),Vector3(.009,.005,.023),trim)

# Hang tools on a rack carried directly by the rear of the range.
func kitchen(p:Vector3,width:float):
	hangers(p,width)
	provisions(p,width)

func hangers(p:Vector3,width:float):
	var span=width*.56
	var bar=p+Vector3(.085*width,1.887,.091 if kind=="net" else -.293)
	for s in [-1,1]:
		m.box(bar+Vector3(span*.5*s,-.51,-.293 if kind=="net" else 0.),Vector3(.041,1.04,.049),"583722")
		if kind=="net":m.box(bar+Vector3(span*.5*s,0,-.145),Vector3(.041,.041,.33),"583722")
	m.box(bar,Vector3(span+.12,.057,.064),"785134")
	var n=3 if habit=="stock" else 2
	for i in n:
		var peg=bar+Vector3(span*((i+.5)/n-.5),0,.063)
		m.box(peg,Vector3(.027,.027,.139),trim)
		var drop=rng.randf_range(.36,.57) if habit!="fold" else .4
		if i==0 and (kind!="net" or habit=="fold"):
			goods.drape(peg,Vector3.BACK,minf(.25,span/n-.025),0.,drop,dye,trim,.5)
			continue
		match kind:
			"herbs":
				for j in 9:
					var end=peg+Vector3((j-4)*.022,-drop+.053*(j%3),.012+.037*(j%2))
					m.beam(peg,end,.034,.048,["716c38","919253","ad8445"][j%3])
				m.box(peg+Vector3(0,-.102,.014),Vector3(.089,.041,.089),"a55936")
			"net":
				if i==1:
					# A salted catch hung by the tail in front of the window.
					for j in [-1,1]:
						var tail=peg+Vector3(.052*j,-.107,.013)
						m.beam(peg,tail,.012,.012,trim)
						for side in [-1,1]:
							m.beam(tail+Vector3(.039*side,-.012,0),tail-Vector3.UP*.071,.028,.024,"ae7446")
						var head=tail+Vector3(.012*j,-drop*.68,.018)
						m.beam(tail-Vector3.UP*.071,head,.071,.046,"ac9c77")
						m.box(head,Vector3(.054,.058,.045),"816c4d")
						m.box(head+Vector3(.011,0,.026),Vector3(.012,.012,.008),"30282a")
					continue
				var a=peg+Vector3.LEFT*.101
				var b=peg+Vector3.RIGHT*.101
				m.beam(a,b,.018,.022,trim)
				for j in 6:
					var start=a+Vector3.RIGHT*(j*.04)
					m.beam(start,start+Vector3(.042,-drop,0),.009,.009,"c3ae80")
					m.beam(start+Vector3.RIGHT*.04,start-Vector3.UP*drop,.009,.009,"a28c64")
				for j in 4:
					m.beam(a-Vector3.UP*drop*(j+1)*.25,b-Vector3.UP*drop*(j+1)*.25,.009,.009,trim)
				for j in 3:
					m.box(a+Vector3(.1*j,-drop,0),Vector3(.047,.073,.04),"896344")
			"watch":
				for j in 3:
					var end=peg+Vector3(.06*(j-1),-drop,.015)
					m.beam(peg,end,.018,.018,trim)
					m.box(end,Vector3(.049,.174,.053),"663724")
			_:
				m.box(peg-Vector3.UP*drop*.5,Vector3(.033,drop,.03),"ab7641")
				m.box(peg-Vector3.UP*drop,Vector3(.131,.166,.047),trim)

func provisions(p:Vector3,width:float):
	var top=p+Vector3(width*.207,.848,.008)
	if kind=="mill":
		pots.origin=top
		pots.drum(0.,.14,.19,"ad7642")
		for y in [.029,.17]:pots.drum(y,.147,.019,"694830")
		pots.drum(.19,.128,.016,"d2b580")
		for j in 17:
			var grain=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*.026*sqrt(j)
			m.box(top+grain+Vector3.UP*.21,Vector3(.027,.013,.016),"e9cf94")
		m.beam(top+Vector3(.04,.184,0),top+Vector3(.142,.37,.021),.042,.032,"764127")
	elif kind=="herbs":
		goods.bundle(top,.244,.169,.225,.06,"be985e")
		if habit=="stock":goods.bundle(top+Vector3.UP*.178,.212,.144,.19,-.06,"98744f")
	else:
		var count=3 if habit=="stock" else 1
		for j in count:pots.bowl(top+Vector3.UP*.043*j)
		if habit=="working":
			for j in 2:goods.box(top+Vector3(.17+j*.026,.01,.03),Vector3(.014,.019,.276),trim,-.22)
		elif width>1.22:
			pots.origin=top+Vector3(.186,0,-.15)
			pots.drum(0.,.074,.17,dye)
			pots.drum(.17,.082,.026,trim)
	if habit!="fold":
		goods.drape(p+Vector3(width*.24,.849,.398),Vector3.BACK,minf(.32,width*.34),.174,.45 if habit=="working" else .29,dye,trim)

func shelf(p:Vector3,level:int,i:int,n:int)->bool:
	if kind=="herbs":return false
	var roll=rng.randf()
	if habit=="working" and level==2 and i==n-1:
		goods.drape(p+Vector3(0,0,.259),Vector3.BACK,.236,.29,.304,dye,trim)
		return true
	if i>0 and roll<(.04 if habit=="stock" else .27):return true
	if kind in ["silk","dye","cradle"]:
		if level==1 and i==0 and kind!="cradle":
			for j in [-1,1]:
				pots.origin=p+Vector3(.065*j,0,.04*j)
				pots.drum(0.,.057,.054,"996d3e")
				pots.drum(.054,.05,.184,dye if j<0 else "b77c39")
				pots.drum(.238,.057,.031,"996d3e")
				pots.drum(.269,.018,.039,trim)
			return true
		var layers=4 if habit=="stock" else (2 if habit=="fold" else rng.randi_range(1,3))
		for j in layers:
			var yaw=rng.randf_range(-.085,.085) if habit=="working" else 0.
			goods.box(p+Vector3(0,.037+j*.073,yaw),Vector3(.259,.072,.344),dye if (j+i)%3 else trim,yaw)
		if habit=="fold":m.box(p+Vector3(0,layers*.0365,0),Vector3(.034,.073*layers+.01,.36),"b79166")
		return true
	if kind=="paper" or (habit=="stock" and roll>.5):
		for j in (2 if habit=="stock" else 1):
			goods.bundle(p+Vector3.UP*.158*j,.24,.147,.328,rng.randf_range(-.079,.079),"bf9b6a" if i%2 else "926945")
		return true
	return false

func chest(p:Vector3):
	if habit=="working":
		goods.drape(p+Vector3(.21,0,.308),Vector3.BACK,.437,.481,.382,dye,trim)
	else:
		for i in (4 if habit=="stock" else 2):
			goods.box(p+Vector3(.18,.043+i*.086,0),Vector3(.51,.086,.421),dye if i%2 else trim,0.)
	goods.bundle(p+Vector3(-.287,0,0),.29,.193,.368,.08,"988055")

func cot(edge:Vector3,across:Vector3):
	goods.drape(edge,across,.43,.63,.33 if habit=="fold" else .49,"65777a",trim)
	if habit=="working":goods.small_coat(edge-across*.37+Vector3.UP*.025)
