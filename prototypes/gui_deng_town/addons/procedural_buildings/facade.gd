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
	dark=host.trim if host.trim else finish("402923")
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
