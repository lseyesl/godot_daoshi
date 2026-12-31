extends SceneTree
## godot --headless --script tools/art_validation/architecture/bake_temple_altar.gd
## Single local-space visual. Match the four authored collision boxes and candle feet.
const Timber=preload("res://scenes/parts/joinery/timber.gd")
const BURNISHED="b79765"
const OCHRE="8b6944"
const CLAY="ad8653"
const ROBE="704236"
const HEM="a36a43"
const HAIR="38322e"
var m=Timber.new()

func _initialize():
	table()
	lotus()
	robe()
	face()
	var mesh=m.finish()
	var paint=mesh.surface_get_material(0)
	paint.vertex_color_is_srgb=true
	paint.roughness=.77
	var path="res://assets/temple_altar.res"
	print("Altar triangles ",mesh.get_faces().size()/3," bounds ",mesh.get_aabb())
	quit(ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS))

# Each section is [height, half-width, half-depth, forward offset].
func lathe(origin,sections,tint,n=16):
	var previous=[]
	m.st.set_smooth_group(1)
	for section in sections:
		var ring=[]
		for j in n:
			var a=TAU*j/n
			ring.append(origin+Vector3(sin(a)*section[1],section[0],cos(a)*section[2])+Vector3.BACK*(section[3] if section.size()>3 else 0.))
		if previous:
			m.st.set_color(Color(tint))
			for j in n:
				# At a pole only one of the two strip triangles has area.
				if not ring[j-1].is_equal_approx(ring[j]):
					for pt in [previous[j-1],ring[j-1],ring[j]]:m.st.add_vertex(pt)
				if not previous[j-1].is_equal_approx(previous[j]):
					for pt in [ring[j],previous[j],previous[j-1]]:m.st.add_vertex(pt)
		previous=ring
	m.st.set_smooth_group(-1)

func oval(p,r,tint,n=12):
	var sections=[]
	for i in 7:
		var a=PI*(i/6.-.5)
		sections.append([r.y*sin(a),r.x*cos(a),r.z*cos(a)])
	lathe(p,sections,tint,n)

func curve(points,r,tint,sides=6):
	var previous=[]
	var prior=Vector3.ZERO
	m.st.set_smooth_group(2)
	for i in points.size():
		var t=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var u=t.cross(Vector3.BACK).normalized() if i==0 else prior.slide(t).normalized()
		prior=u
		var v=t.cross(u)
		var ring=[]
		for j in sides:
			var a=TAU*j/sides
			ring.append(points[i]+(u*cos(a)+v*sin(a))*r)
		if previous:
			for j in sides:m.quad(previous[j-1],ring[j-1],ring[j],previous[j],tint)
		previous=ring
	m.st.set_smooth_group(-1)

func table():
	for row in [[.039,.078,2.32,1.14,"585651"],[.144,.132,2.21,1.03,"6a665b"],[.245,.07,2.32,1.14,"82796a"],
			[.635,.114,2.25,.83,"48221c"],[.729,.10,2.32,.89,"6c3024"],[.796,.032,2.35,.92,"956445"],[.841,.058,2.37,.94,"52231b"]]:
		m.box(Vector3.UP*row[0],Vector3(row[2],row[1],row[3]),row[4])
	for side in [-1.,1.]:
		for depth in [-.303,.303]:
			var p=Vector3(side*.99,.28,depth)
			lathe(p,[[0,.118,.118],[.038,.125,.125],[.062,.089,.089],[.27,.095,.095],[.32,.12,.12],[.39,.12,.12]],"612b21",10)
			m.box(p+Vector3(-side*.176,.25,0),Vector3(.298,.072,.11),"6e3427",-.73*side)
			m.box(p+Vector3(0,.105,-depth),Vector3(.095,.068,.62),"4a241c")
		m.box(Vector3(side*1.09,.143,0),Vector3(.051,.165,1.06),"777164")
		for i in 5:
			var p=Vector3(side*(i+.5)*.176,.632,.419)
			m.box(p,Vector3(.077,.077,.012),OCHRE,.785)
			m.box(p+Vector3.BACK*.008,Vector3(.046,.046,.01),"452c1e",.785)
	var incense=Vector3(-.73,.87,.06)
	lathe(incense,[[0,.084,.084],[.036,.076,.076],[.077,.124,.124],[.124,.115,.115],[.131,.127,.127],[.14,.12,.12],[.129,0,0]],"645135")
	for i in [-1.,0.,1.]:m.box(incense+Vector3(i*.023,.256,.018*i),Vector3(.007,.27,.007),"9d6548",-.051*i)

func lotus():
	lathe(Vector3(0,0,-.038),[[.87,.62,.384],[.912,.62,.384],[.951,.56,.347],[1.015,.52,.326],[1.092,.576,.362],[1.108,.532,.332],[1.11,0,0]],"715237",24)
	for i in 22:
		var a=i*TAU/22.
		var p=Vector3(sin(a)*.535,.942,cos(a)*.338-.038)
		lathe(p,[[0,0,0],[.051,.074,.056],[.095,.061,.048],[.16,0,0]],OCHRE if i%5 else "9b794f",8)

func robe():
	lathe(Vector3.ZERO,[[1.075,.44,.298],[1.171,.534,.35],[1.239,.477,.329],[1.341,.286,.205,-.04],[1.533,.265,.195,-.068],[1.711,.302,.186,-.074],[1.811,.272,.142,-.079],[1.883,.124,.096,-.071],[1.89,0,0]],ROBE,24)
	for side in [-1.,1.]:
		oval(Vector3(side*.31,1.227,.074),Vector3(.242,.121,.238),HEM)
		var x=side*.29
		curve([Vector3(.178*side,1.689,-.071),Vector3(x,1.656,-.061),Vector3(x*1.18,1.465,.035),Vector3(x*1.14,1.38,.147),Vector3(x*.525,1.362,.25)],.108,ROBE,12)
		oval(Vector3(x*1.04,1.525,.033),Vector3(.138,.187,.137),ROBE)
		oval(Vector3(x*.89,1.383,.205),Vector3(.164,.104,.134),ROBE)
		oval(Vector3(x*.519,1.366,.246),Vector3(.059,.094,.119),HEM)
		oval(Vector3(side*.027,1.37+.023*side,.302),Vector3(.14,.041,.077),CLAY)
		oval(Vector3(side*.035,1.431,.317),Vector3(.049,.021,.03),BURNISHED,8)
	for j in 3:
		curve([Vector3(-.19,1.806-.052*j,.015),Vector3(-.149,1.734-.045*j,.075),Vector3(-.09,1.692-.046*j,.103),Vector3(-.025,1.667-.054*j,.117),Vector3(.051,1.66-.052*j,.115),Vector3(.124,1.703-.051*j,.096),Vector3(.203,1.799-.05*j,.039)],.016,OCHRE if not j else "804e39")
		curve([Vector3(-.34,1.201,.27),Vector3(-.274,1.215+j*.034,.3),Vector3(-.142,1.192+j*.038,.328),Vector3(0,1.171+j*.043,.349),Vector3(.14,1.189+j*.039,.328),Vector3(.267,1.208+j*.039,.3),Vector3(.34,1.207,.27)],.016,"8e5538")

func face():
	var p=Vector3(0,2.,-.031)
	lathe(p,[[-.18,.115,.092,-.034],[-.095,.094,.09],[-.078,.069,.11,.037],[-.027,.128,.131,.02],[.053,.151,.137,.014],[.121,.154,.14,.004],[.19,.12,.116],[.24,0,0]],CLAY,24)
	oval(p+Vector3(0,.154,-.023),Vector3(.166,.135,.158),HAIR,18)
	oval(p+Vector3(0,.276,-.044),Vector3(.084,.071,.081),HAIR)
	for j in 15:
		var a=TAU*j/15.
		oval(p+Vector3(sin(a)*.147,.139,cos(a)*.143-.018),Vector3(.026,.026,.03),HAIR,6)
	for side in [-1.,1.]:
		oval(p+Vector3(side*.14,.019,-.011),Vector3(.032,.083,.042),CLAY)
		oval(p+Vector3(side*.145,.028,.019),Vector3(.013,.052,.017),OCHRE)
		var lid=[p+Vector3(side*.02,.05,.151),p+Vector3(side*.059,.044,.144),p+Vector3(side*.099,.056,.119)]
		curve(lid,.0035,"4b3423")
		var brow=[p+Vector3(side*.019,.077,.15),p+Vector3(side*.048,.088,.144),p+Vector3(side*.077,.089,.131),p+Vector3(side*.108,.076,.11)]
		curve(brow,.004,"735137")
	lathe(p,[[.005,.024,.017,.149],[.018,.023,.026,.151],[.075,.013,.015,.144]],BURNISHED,10)
	curve([p+Vector3(-.034,-.018,.148),p+Vector3(0,-.024,.152),p+Vector3(.034,-.018,.148)],.005,"7e4432")
