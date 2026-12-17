@tool
extends RefCounted
## Decorative pieces share the generator's batch. +Z is the public side.
var host
var wood:Material
var dark:Material
var bronze:Material
var paper:Material
var scar:Material
var width:float
var wear:float
var window:int
var door:int

func finish(tint:String,metal:=0.) -> Material:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(tint)
	m.metallic=metal
	m.roughness=.74
	return m

func _init(owner_node,frame:Material):
	host=owner_node
	width=host.bay_width
	wear=clampf(host.decay,0.,1.)
	wood=frame
	dark=host._aged(host.trim if host.trim else finish("402923"))
	bronze=finish("a47d42",.42)
	paper=host.window_paper if host.window_paper else finish("b59a70")
	scar=finish("71533c")
	window=host.lattice
	door=host.door_style
	if window==0:
		window=[1+posmod(host.seed_value,3),2,4,3,2][host.style]
	if door==0:
		door=[1,2,2,3,3][host.style]

func part(label:String,p:Vector3,size:Vector3,mat:Material,roll:=0.):
	host._detail(label,Transform3D(Basis(Vector3.BACK,roll),p),size,mat)

func diagonal(a:Vector3,b:Vector3,r:float,mat:Material,label:="Brace"):
	var d:=b-a
	part(label,(a+b)*.5,Vector3(d.length(),r,r),mat,atan2(d.y,d.x))

func framing(w:float,y:float,z:float):
	var h:float=host.storey
	var hall:bool=host.style>=3
	var face:=z+(.58 if hall else 0.)
	var crown:=y+h
	part("TieBeam",Vector3(0,crown-.235,face+.192),Vector3(w+.36,.155,.148),dark)
	part("Fillet",Vector3(0,crown-.319,face+.243),Vector3(w+.32,.027,.06),scar)
	for i in host.bays+1:
		var p:=Vector3(i*width-w*.5,crown,face)
		for s in [-1,1]:
			if i==0 and s<0 or i==host.bays and s>0: continue
			var span:float=minf(width*.28,.91 if hall else .61)
			diagonal(p+Vector3(s*.066,-.76,.16),p+Vector3(s*span,-.284,.16),.105 if hall else .076,wood)
			part("Sparrow",p+Vector3(s*span*.45,-.382,.171),Vector3(span*.9,.117,.137),dark)
		var tiers:=3 if hall else 2
		for j in tiers:
			var seat:=p+Vector3(0,-.49+j*.147,.25+j*.105)
			part("Dou",seat,Vector3(.175+.055*j,.145,.214),wood)
			part("Gong",seat+Vector3.UP*.083,Vector3(.38+.25*j,.082,.14),dark)
			for side in [-1,1]:
				part("GongEnd",seat+Vector3(side*(.16+.125*j),.134,.012),Vector3(.116,.09,.154),wood)
		if hall:
			for at in [.43,h-.85]:
				part("Cinch",Vector3(p.x,y+at,face),Vector3(.369,.083,.369),dark)
	# Upper inns have a continuous projecting gallery with balusters.
	if host.style==1 and y>0.:
		part("Balcony",Vector3(0,y-.08,z+.49),Vector3(w+.26,.16,1.01),dark)
		for rail in [.17,.78]:
			part("Guard",Vector3(0,y+rail,z+.93),Vector3(w,.088,.105),wood)
		var n:=ceili(w/.24)
		for j in n+1:
			part("Baluster",Vector3(w*(float(j)/n-.5),y+.43,z+.93),Vector3(.052,.84,.061),dark)
		for s in [-1,1]:
			for rail in [.17,.78]:
				part("GuardEnd",Vector3(s*w*.5,y+rail,z+.5),Vector3(.088,.088,.86),wood)
			for k in 3:
				part("Baluster",Vector3(s*w*.5,y+.43,z+.24+k*.23),Vector3(.061,.84,.052),dark)
		for j in host.bays+1:
			part("GalleryPost",Vector3(j*width-w*.5,y+.46,z+.93),Vector3(.134,.94,.134),wood)
			part("Finial",Vector3(j*width-w*.5,y+.965,z+.93),Vector3(.168,.078,.168),scar)
	if host.style==2 and y==0:
		var reach:=z+.92
		var strips:=maxi(5,roundi(w/.39))
		for j in strips:
			var strength:=chance(j,0,100)
			if strength<wear*.26: continue
			var drop:=.39-wear*.22*chance(j,0,101)
			part("Valance",Vector3((j+.5)*w/strips-w*.5,h-.54-drop*.5,reach),Vector3(w/strips-.023,drop,.037),wood if j%3 else dark)
		if host.bays>=3:
			for j in 9:
				part("CounterSlat",Vector3(-width+(j-4)*(width-.4)/9.,.437,z+.629),Vector3((width-.4)/9.-.013,.78,.057),dark)
			part("CounterTop",Vector3(-width,.9,z+.318),Vector3(width-.31,.09,.72),scar)

## Stable per-part thresholds keep existing breaks in place when decay increases.
func chance(bay:int,level:int,token:int) -> float:
	return float(posmod(hash([host.seed_value,bay,level,token]),10000))*.0001

func fenestration(p:Vector3,bay:int,level:int):
	var span:=width-.254
	var n:=maxi(2,roundi(span/.79))
	var step:=span/n
	for y in [-.59,.59]:
		part("WindowRail",p+Vector3(0,y,.097),Vector3(span,.092,.128),dark)
	part("SillLip",p+Vector3(0,-.634,.112),Vector3(span+.052,.065,.21),wood)
	for i in n+1:
		part("Mullion",p+Vector3(-span*.5+i*step,0,.091),Vector3(.068,1.15,.109),dark)
	for i in n:
		var q:=p+Vector3(-span*.5+(i+.5)*step,0,0)
		var token:=32*i
		for row in 3:
			var y:float=(row-1)*.366
			if chance(bay,level,token+row)<wear*wear*.56:
				part("PaperRemnant",q+Vector3(0,y+.135,0),Vector3(step-.012,.082,.018),paper)
			else:
				part("RicePaper",q+Vector3(0,y,0),Vector3(step-.009,.366,.019),paper)
		for y in [-.183,.183]:
			part("Transom",q+Vector3(0,y,.053),Vector3(step,.039,.05),wood)
		if window==1 or window==4:
			for bar in range(-2,3):
				if chance(bay,level,token+6+bar)<wear*.53: continue
				part("Straight",q+Vector3(bar*step/6.,0,.052),Vector3(.033,1.12,.048),wood)
		elif window==2:
			for row in 3:
				var centre:=q+Vector3(0,(row-1)*.366,.055)
				for s in [-1,1]:
					for t in [-1,1]:
						if chance(bay,level,token+10+row*4+(s+1)+(t+1)/2)<wear*.31: continue
						diagonal(centre+Vector3(s*step*.46,0,0),centre+Vector3(0,t*.183,0),.036,wood,"Diamond")
		else:
			for side in [-1,1]:
				part("Return",q+Vector3(side*step*.32,0,.049),Vector3(.04,.89,.052),wood)
				part("Return",q+Vector3(0,side*.438,.049),Vector3(step*.66,.043,.052),wood)
				part("Heart",q+Vector3(side*step*.135,0,.061),Vector3(.039,.36,.061),dark)
		if window==4:
			for j in 4:
				if chance(bay,level,token+22+j)<wear*.53: continue
				part("Shutter",q+Vector3(0,-.475+j*.14,.139),Vector3(step-.052,.129,.059),dark)
	var angle:=minf(.18+.13*chance(bay,level,992),.87/span)
	var tilt:=angle if chance(bay,level,991)>.5 else -angle
	if chance(bay,level,990)<wear*.94:
		part("Patch",p+Vector3(0,-.04,.207),Vector3(span*.87,.17,.058),wood,tilt)
	if wear>.65 and chance(bay,level,990)<wear*.94:
		part("Patch",p+Vector3(.14,.087,.268),Vector3(span*.68,.145,.055),dark,-tilt*1.24)
	# Broken plaster exposes short staggered courses below the sill.
	var count:=ceili(span/.34)
	var pitch:=span/(count+.5)
	var centre_x:=chance(bay,level,1199)*span*.64-span*.32
	for j in 4:
		for k in count:
			var dx:float=(k+.5+.5*(j%2))*pitch-span*.5
			var distance:=absf(dx-centre_x)/span+.096*j
			if distance+.28*chance(bay,level,1200+j*24+k)>=wear*.84: continue
			part("Brick",p+Vector3(dx,-1.411+j*.131,.079),Vector3(pitch-.009,.122,.026),host.stone_base if host.stone_base else scar)

func doorway(p:Vector3,opened:bool):
	var half:=width*.5-.145
	for side in [-1,1]:
		part("DoorJamb",p+Vector3(side*half,1.116,.094),Vector3(.102,2.232,.183),dark)
		# Each leaf pivots inwards. Wide openings use folded leaves to fit shallow rooms.
		var wing:=minf(half-.055,host.depth*.42) if opened else half-.055
		var basis:=Basis(Vector3.UP,-side*PI/2. if opened else 0.)
		var centre:=p+Vector3(side*(half-.052),0,.109)+basis*Vector3(-side*wing*.5,0,0)
		var pieces:=[["DoorLeaf",Vector3(0,1.109,0),Vector3(wing-.009,2.176,.085),dark]]
		for edge in [-1,1]:
			pieces.append(["Stile",Vector3(edge*(wing*.5-.048),1.107,.051),Vector3(.084,2.173,.063),wood])
		for y in [.128,.84,2.104]:
			pieces.append(["DoorRail",Vector3(0,y,.057),Vector3(wing-.02,.11,.067),wood])
		for j in 6:
			var x:float=(j-2.5)*(wing-.19)/6.
			if door==2:
				pieces.append(["Glazing",Vector3(x,1.47,.048),Vector3((wing-.19)/6.-.024,1.12,.032),paper])
			else:
				pieces.append(["Plank",Vector3(x,1.47,.052),Vector3((wing-.19)/6.-.009,1.12,.037),wood if door==3 else dark])
			pieces.append(["Panel",Vector3(x,.487,.05),Vector3((wing-.19)/6.-.009,.549,.041),wood])
		if door==2:
			for y in [1.15,1.47,1.79]:
				pieces.append(["DoorGrid",Vector3(0,y,.074),Vector3(wing-.16,.051,.04),dark])
		if door==3:
			for j in 4:
				for k in 4:
					pieces.append(["Stud",Vector3((k-1.5)*(wing-.18)*.24,.99+j*.315,.09),Vector3(.049,.049,.047),bronze])
		var handle:float=-side*(wing*.5-.194)
		pieces.append(["Plate",Vector3(handle,1.06,.097),Vector3(.14,.235,.035),dark])
		for j in 8:
			var a:=j*PI/4.
			host._detail("Ring",Transform3D(basis*Basis(Vector3.BACK,a),centre+basis*Vector3(handle-.073*sin(a),1.04+.073*cos(a),.142)),Vector3(.064,.018,.021),bronze)
		for piece in pieces:
			host._detail(piece[0],Transform3D(basis,centre+basis*piece[1]),piece[2],piece[3])
	part("Head",p+Vector3(0,2.244,.138),Vector3(width-.177,.132,.207),dark)
	for s in [-1,1]:
		part("Pin",p+Vector3(s*width*.22,2.247,.276),Vector3(.118,.11,.103),scar)

## Keep the central bay free. All coordinates are relative to the front wall.
func household(w:float,z:float):
	if host.bays<3: return
	var side:=1 if chance(0,0,730)>.5 else -1
	var h:float=host.storey
	var edge:=w*.5-width*.5
	var ink:=finish("24363a")
	var red:=finish("8a3525")
	var straw:=finish("996d39")
	match host.style:
		0:
			# Split bamboo drying rack and a short stack of bundled firewood.
			var base:=Vector3(side*edge,0,z+.33)
			for s in [-1,1]:
				part("Pole",base+Vector3(s*.83,.97,0),Vector3(.055,1.94,.06),dark)
				part("FootRail",base+Vector3(s*.83,.055,0),Vector3(.13,.1,.44),wood)
			part("Rod",base+Vector3(0,1.83,0),Vector3(1.98,.061,.075),straw)
			for i in 3:
				if chance(i,0,738)<wear*.38: continue
				for k in 6:
					var drop:=.49+.48*chance(i,0,733)+.09*chance(i,k,734)
					part("DryingCloth",base+Vector3((i-1)*.48+(k-2.5)*.067,1.85-drop*.5,.061+.012*(k%2)),Vector3(.068,drop,.047),ink if i!=1 else paper)
			# Ends face the street, offset each course by half a log.
			for j in 5:
				for k in 8-j:
					var x:float=-side*edge+(k-(7-j)*.5)*.154
					var length:=.38+.18*chance(j,k,736)
					var pos:=Vector3(x,.097+j*.144,z+.13+length*.5)
					part("SplitLog",pos,Vector3(.128,.134,length),dark,PI*.25)
					part("EndGrain",pos+Vector3.BACK*length*.5,Vector3(.093,.101,.015),straw if (j+k)%3 else scar,PI*.25)
		1,2:
			var inn:bool=host.style==1
			var y:=h-.72
			var reach:=z+(1.35 if inn else 1.09)
			for s in [-1,1]:
				var p:=Vector3(s*(w*.5-.27),y,reach)
				part("Hook",p+Vector3(0,.15,-.33),Vector3(.097,.1,.88),dark)
				part("Cord",p,Vector3(.034,.33,.03),bronze)
				if inn:
					for j in 5:
						var radius:float=.47-abs(j-2)*.064
						part("Lantern",p+Vector3(0,-.21-j*.115,0),Vector3(radius,.116,radius),red)
					for at in [-.156,-.75]:
						part("Cap",p+Vector3(0,at,0),Vector3(.3,.075,.3),bronze)
					part("Tassel",p+Vector3(0,-.93,0),Vector3(.065,.32,.065),red)
				else:
					part("Pennant",p+Vector3(0,-.57,0),Vector3(.48,1.04,.052),ink)
					part("Diamond",p+Vector3(0,-.55,.032),Vector3(.257,.257,.017),straw,PI/4.)
					part("Inlay",p+Vector3(0,-.55,.045),Vector3(.192,.192,.016),ink,PI/4.)
					part("Seal",p+Vector3(0,-.55,.057),Vector3(.114,.114,.012),red,PI/4.)
					for at in [-.12,-.97]:
						part("Hem",p+Vector3(0,at,.029),Vector3(.47,.035,.015),straw)
					for j in 5:
						var drop:=.3*chance(s,j,735)
						part("Fringe",p+Vector3((j-2)*.095,-1.084-drop*.5,0),Vector3(.088,drop+.02,.046),ink)
			if inn and (host.floors<2 or not host.crafted_facade): return
			if inn:
				var p:=Vector3(0,h+.34,z+1.047)
				part("Sign",p,Vector3(2.5,.68,.103),ink)
				for s in [-1,1]:
					part("Border",p+Vector3(0,.282*s,.059),Vector3(2.38,.04,.018),straw)
					part("Border",p+Vector3(1.17*s,0,.059),Vector3(.04,.57,.018),straw)
					part("Knot",p+Vector3(s*.94,0,.066),Vector3(.155,.155,.023),bronze,PI/4.)
				for j in 3:
					part("Seal",p+Vector3((j-1)*.44,0,.072),Vector3(.27,.27,.026),red,PI/4.)
			else:
				for j in 3:
					var p:=Vector3(-width+(j-1)*.61,1.04,z+.41)
					part("Tray",p,Vector3(.55,.19,.36),dark)
					for k in 6:
						part("Roll",p+Vector3((k-2.5)*.076,.17,0),Vector3(.069,.23+chance(j,k,742)*.29,.13),paper if j!=1 else straw,.05*(k-2))
		3,4:
			for s in [-1,1]:
				var p:=Vector3(s*width,0,z+.51)
				for k in [-1,1]:
					part("Leg",p+Vector3(k*.61,.43,0),Vector3(.096,.86,.28),dark)
					part("Candle",p+Vector3(k*.51,1.066,0),Vector3(.076,.31,.081),red)
				part("Altar",p+Vector3(0,.85,0),Vector3(1.58,.127,.57),wood)
				part("Bowl",p+Vector3(0,1.,0),Vector3(.45,.2,.32),ink)
				part("Rim",p+Vector3(0,1.11,0),Vector3(.51,.06,.36),bronze)
				for k in range(-2,3):
					part("Incense",p+Vector3(.056*k,1.29,0),Vector3(.017,.39,.017),straw,-k*.09)
				if host.style==4:
					for k in 5:
						var drop:=.84+chance(s,k,739)*.74
						part("Votive",Vector3(s*(edge+(k-2)*.21),h-.26-drop*.5,z+.81),Vector3(.17,drop,.038),red if k%2 else straw)
