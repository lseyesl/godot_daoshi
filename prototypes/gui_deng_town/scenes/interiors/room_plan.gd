@tool
extends RefCounted
## Work in the house frame. All generated contacts leave with the streamed room.
const WOOD="553325"
const TRIM="895937"
const BRASS="b59056"
const COLORS={"watch":"62433b","herbs":"536454","net":"465f64","mill":"986e40",
	"silk":"984533","dye":"344b68","cradle":"6b4547","meal":"625b39","paper":"a58256",
	"stage":"852c29","shrine":"63291c","mortuary":"ada287"}
const Kit=preload("furniture_kit.gd")
var furniture
var storage
var equipment
var personal
var details
var vignette
var contacts:StaticBody3D
var mesh
var props
var ceramics=preload("keepsakes.gd").new()
var tint:String
var trade:String
var timber:String
var zones:Array[String]=["堂屋"]

func solid(pos:Vector3,size:Vector3,yaw:=0.):
	if not contacts:return
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	shape.position=pos
	shape.rotation.y=yaw
	contacts.add_child(shape)

func build(room,h,m,kit,kind:String,look:Dictionary):
	mesh=m
	props=kit
	ceramics.m=m
	trade=kind
	tint=COLORS.get(kind,"685139")
	timber=["59402e","784930","6c3526"][look.means] if look.wear<2 else "594438"
	vignette=preload("daily_life.gd").new(h.lot,kind,self)
	if vignette.profile=="":
		details=preload("household_details.gd").new(h.lot,look,self)
		tint=details.dye
	# The catalog previews a dictionary without a physics world.
	if h is Node:
		contacts=StaticBody3D.new()
		contacts.name="Partitions"
		room.add_child(contacts)
	var half:float=h.width*.5
	var deep:float=h.depth
	var tall=h.get("loft")!=null
	var layout=preload("household_layout.gd").new()
	if details and h.lot in preload("residents.gd").LOTS and layout.choose(h,kind,details.habit,look.means):
		if h.lot not in Kit.FIXED and not layout.locked:
			furniture=Kit.new(m,kind,look.means)
			personal=preload("personal_effects.gd").new(self)
			equipment=preload("trade_furnishings.gd").new(self)
			storage=preload("household_storage.gd").new(self)
		layout.group_furniture(room)
		room.layout_style=layout.style
		room.layout_items=layout.items
		preload("layout_furniture.gd").new().furnish(self,layout)
		if tall:upper(h,half)
		return zones
	# The smaller left bay at the reversed door on lot 20 belongs on the right.
	var sign_side= -1. if h.entry<-.1 else 1.
	var left=-half*sign_side
	var span=minf(2.24,half+sign_side*h.entry-1.02)
	var end=minf(1.46,deep*.5-.92)
	var ceremonial=h.lot in [7,15,31,42]
	var at=Vector3(left+sign_side*(span+.22)*.5,.184,.73)
	var wide=not tall and half>2.86 and deep>4.6 # Right bay is the stair aisle on two-storey lots.
	var rest=kind=="cradle" and not tall and span>2.15
	var food=not ceremonial and kind in ["meal","mill","herbs","net","watch"]
	if rest:
		zones.append("卧室")
		cot(at)
	elif food:
		zones.append("厨房")
		stove(at,minf(1.62,span-.38))
		if deep>=4.62 and sign_side>0:
			side_counter(Vector3(left+.476,.184,1.508))
	elif kind in ["paper","dye","silk"] and (wide or (tall and not h.loft.has_bed(h.lot))):
		zones.append("作坊")
		workbench(at,minf(1.58,span-.36))
	else:
		zones.append("供具间" if ceremonial else "储藏间")
		rack(at,minf(1.58,span-.36),deep>=4.)
	# A short return and a continuous lintel distinguish an open bay from the hall.
	var split=left+span*sign_side
	if end>.85:
		screen(Vector3(split,.184,.23),Vector3.BACK,end-.23,rest)
		header(Vector3(left+sign_side*.2,.184,end),Vector3.RIGHT*sign_side,span-.2)
		if rest:curtain(Vector3(split-sign_side*.38,2.32,end),.62,1.76)
	if wide:
		var right=half-1.77
		screen(Vector3(right,.184,.23),Vector3.BACK,2.03,true)
		header(Vector3(right,.184,2.26),Vector3.RIGHT,1.57)
		if kind=="meal":
			zones.append("卧室")
			cot(Vector3(half-.9,.184,1.29),true)
		else:
			zones.append("储藏间")
			rack(Vector3(half-.89,.184,.63),1.17,true)
	# Woven runner in the empty central walking strip.
	var length=clampf(deep-2.5,.48,2.45)
	if vignette.profile=="supper":length=1.72
	var x=.04 if not tall else -.21
	var z=deep*.5
	if details:
		details.runner(Vector3(x,.19,z),length)
	else:
		mesh.box(Vector3(x,.19,z),Vector3(1.15,.009,length),tint)
		for side in [-1,1]:
			mesh.box(Vector3(x+side*.51,.197,z),Vector3(.019,.006,length-.04),"b48a60")
			for margin in [.064,.1]:
				mesh.box(Vector3(x,.197,z+side*(length*.5-margin)),Vector3(1.09,.006,.014),"cca477")
	if kind=="meal" and wide:
		family_table(Vector3(-.53 if vignette.profile=="supper" else 0.,.182,deep-.97),1+look.means)
	if tall:
		upper(h,half)
		if vignette.profile=="mend":vignette.mending(h.loft.transform*Vector3(-half+.78,3.69,3.28))
		if vignette.profile=="ledger":vignette.accounts(h.loft.transform*Vector3(-half+.68,3.,2.58))
	if h is Node and vignette.profile!="":
		preload("room_history.gd").new().dress(self,h,vignette.profile)
	return zones

func header(start:Vector3,along:Vector3,width:float):
	var center=start+along*width*.5
	for y in [2.14,2.44]:
		mesh.beam(start+Vector3.UP*y,start+along*width+Vector3.UP*y,.103,.096,WOOD)
	for i in range(1,ceili(width/.145)):
		mesh.box(start+along*i*.145+Vector3.UP*2.29,Vector3(.036,.235,.036),TRIM)
	mesh.box(center+Vector3.UP*2.14,Vector3(.154,.116,.153),BRASS)

func screen(start:Vector3,along:Vector3,width:float,opaque:bool):
	var run=along*width
	var center=start+run*.5
	solid(center+Vector3.UP*1.25,run.abs()+Vector3(.088,2.5,.088))
	for edge in [start,start+run]:
		mesh.box(edge+Vector3.UP*1.25,Vector3(.114,2.5,.114),WOOD)
		mesh.box(edge+Vector3.UP*.125,Vector3(.139,.25,.139),"696050")
	for y in [.13,.72,1.95,2.16,2.44]:
		mesh.beam(start+Vector3.UP*y,start+run+Vector3.UP*y,.091,.082,timber)
	mesh.box(center+Vector3.UP*.42,run.abs()+Vector3(.04,.57,.04),timber)
	if opaque:mesh.box(center+Vector3.UP*1.33,run.abs()+Vector3(.014,1.2,.014),"a18762")
	var n=ceili(width/.162)
	for i in range(1,n):
		mesh.box(start+run*float(i)/n+Vector3.UP*1.45,Vector3(.042,1.35,.042),WOOD)
	for y in [.94,1.67]:
		mesh.beam(start+Vector3.UP*y,start+run+Vector3.UP*y,.057,.038,TRIM)

func curtain(at:Vector3,width:float,length:float):
	for i in 9:
		var drop=length*(.95+.047*cos(i*3.))
		var p=at+Vector3((i-4)*width/9.,-drop*.5,.024*(i%2))
		mesh.box(p,Vector3(width/9.+.003,drop,.032),tint if i%2 else Color(tint).darkened(.18))
		mesh.box(p-Vector3.UP*(drop*.5-.113),Vector3(width/9.,.024,.04),BRASS)

func upper(h,half:float):
	# Leave the opening next to the balustrade. No sill across the stair landing.
	var edge=half-h.loft.EDGE
	var split=edge-1.21
	var left=Vector3(-half+.21,3.18,4.48)
	var span=half+split-.21
	screen(left,Vector3.RIGHT,span,true)
	var door=Vector3(split,3.18,4.48)
	header(door,Vector3.RIGHT,1.21)
	mesh.box(door+Vector3(1.185,1.25,0),Vector3(.085,2.5,.085),WOOD)
	var bed=h.loft.has_bed(h.lot)
	zones.append("卧室" if bed else "储藏间")
	if bed:
		curtain(left+Vector3(span-.31,2.15,.103),.5,1.88)
		var center=Vector3(-half+.78,3.18,2.58 if h.lot%3 else 3.28)
		for s in [-1,1]:
			for t in [-1,1]:
				mesh.box(center+Vector3(s*.475,1.24,t*.955),Vector3(.057,1.56,.057),WOOD)
			mesh.box(center+Vector3(s*.475,2.01,0),Vector3(.083,.104,2.016),timber)
			mesh.box(center+Vector3(0,2.01,s*.955),Vector3(1.03,.104,.08),timber)
		curtain(center+Vector3(0,1.97,-.955),.966,1.49)
		curtain(center+Vector3(0,1.97,.955),.966,.26)
		if storage:storage.upstairs(center)
		if vignette.profile=="mend":
			vignette.washstand(Vector3(-half+.574,3.18,1.16))
			return
		# Low travelling chest beneath the front window.
		var c=Vector3(-half+1.29,3.18,.66)
		solid(c+Vector3.UP*.26,Vector3(1.23,.52,.61))
		if storage:storage.chest(c,1.23,.61,.518)
		else:
			mesh.box(c+Vector3.UP*.24,Vector3(1.21,.48,.59),timber)
			mesh.box(c+Vector3.UP*.47,Vector3(1.23,.095,.61),WOOD)
			for x in [-.48,.48]:mesh.box(c+Vector3(x,.26,0),Vector3(.036,.53,.62),BRASS)
			mesh.box(c+Vector3(0,.37,.31),Vector3(.11,.14,.02),BRASS)
		if details:
			details.chest(c+Vector3.UP*.518)
		else:
			for i in 3:mesh.box(c+Vector3(.16,.57+.09*i,0),Vector3(.63-i*.06,.09,.43),tint if i%2 else "b39673")
	else:
		rack(Vector3(-half+1.51,3.18,.69),1.68,true,true)

func cot(at:Vector3,rotate:=false):
	var along=Vector3.BACK if rotate else Vector3.RIGHT
	var across=Vector3.RIGHT if rotate else Vector3.BACK
	var size=along*1.86+across*.86
	solid(at+Vector3.UP*.27,size+Vector3.UP*.54)
	if storage:
		storage.bed(at,rotate)
		return
	for a in [-1,1]:
		for b in [-1,1]:
			mesh.box(at+along*a*.85+across*b*.35+Vector3.UP*.21,Vector3(.094,.42,.094),WOOD)
	mesh.box(at+Vector3.UP*.363,size+Vector3.UP*.133,timber)
	mesh.box(at+Vector3.UP*.47,size+Vector3.UP*.083,"ae925f")
	mesh.box(at+Vector3.UP*.56+along*.28,along*1.25+across*.861+Vector3.UP*.108,tint)
	mesh.box(at+Vector3.UP*.58-along*.655,along*.29+across*.52+Vector3.UP*.153,"cfb893")
	if details:
		var edge=at+Vector3.UP*.618+across*.433+along*.36
		details.cot(edge,across)
	for i in [.75,.81,-.29]:
		mesh.box(at+Vector3.UP*.617+along*i,along*.023+across*.86+Vector3.UP*.008,BRASS)

func rack(at:Vector3,width:float,high:bool,upstairs:=false):
	var tiers=4 if high else 2
	var height=.25+tiers*.399
	solid(at+Vector3.UP*height*.5,Vector3(width,height,.52))
	for s in [-1,1]:
		for z in [-.219,.219]:
			mesh.box(at+Vector3(s*(width*.5-.04),height*.5,z),Vector3(.071,height,.069),WOOD)
	var n=maxi(2,floori(width/.34))
	var closed=storage.cabinet(at,width,tiers,n) if storage else 0
	for level in tiers+1:
		var pos=at+Vector3.UP*(.18+.399*level)
		var cut=(width-.08)*closed/n if level>0 and level<tiers else 0.
		mesh.box(pos+Vector3.RIGHT*cut*.5,Vector3(width-cut,.053,.51),timber)
		if level==tiers:break
		for i in range(closed,n):
			var p=pos+Vector3((i+.5-n*.5)*(width-.08)/n,.027,0)
			if details and details.shelf(p,level,i,n):continue
			match trade:
				"herbs":
					if upstairs and vignette.profile=="ledger":
						vignette.drawer(p,level,i)
						continue
					var dx=(width-.11)/n
					mesh.box(p+Vector3.UP*.164,Vector3(dx-.012,.318,.419),"794931")
					mesh.box(p+Vector3(0,.196,.218),Vector3(.129,.069,.019),"d7b983")
					mesh.box(p+Vector3(0,.083,.23),Vector3(.051,.046,.054),BRASS)
				"dye","silk","paper":
					for j in 4:
						var color=tint if (j+i)%3 else "b79b72"
						mesh.box(p+Vector3(0,.037+j*.073,.027*cos(j+i)),Vector3(.29,.07,.353),color)
					mesh.box(p+Vector3.UP*.148,Vector3(.036,.301,.42),"af9363")
				"stage","shrine","mortuary","watch":
					mesh.box(p+Vector3.UP*.142,Vector3(.25,.282,.37),tint)
					mesh.box(p+Vector3(0,.16,.19),Vector3(.063,.17,.012),"c9a779")
					mesh.box(p+Vector3.UP*.28,Vector3(.267,.027,.387),WOOD)
				_:
					props.jar(p,.83+.15*((level+i)%2),tint if i%2 else "825e3c")

func stove(at:Vector3,width:float):
	solid(at+Vector3.UP*.431,Vector3(width,.86,.79))
	if equipment:
		equipment.stove(at,width)
		return
	mesh.box(at+Vector3.UP*.41,Vector3(width,.82,.74),"706353")
	mesh.box(at+Vector3.UP*.8,Vector3(width+.03,.093,.796),"9c8b73")
	for y in [.13,.62]:
		mesh.box(at+Vector3.UP*y,Vector3(width+.012,.063,.762),"54473b")
	# Blackened flue and clay collars on the outside of the range.
	var flue=at+Vector3(-width*.375,1.642,-.304)
	mesh.box(flue,Vector3(.156,1.635,.154),"393631")
	for y in [-.66,.08,.69]:
		mesh.box(flue+Vector3.UP*y,Vector3(.175,.058,.18),"5a4b3f")
	var pot=at+Vector3(-width*.21,.85,.025)
	mesh.box(pot+Vector3(0,-.5,.36),Vector3(.43,.304,.032),"2b211c")
	for i in 5:
		mesh.box(pot+Vector3((i-2)*.068,-.599,.424),Vector3(.054,.062,.22+.05*cos(i)),"67412b",i*.27)
	ceramics.origin=pot
	ceramics.drum(.083,.222,.168,"34322e")
	ceramics.drum(.164,.251,.04,"211f1b")
	ceramics.drum(.201,.224,.045,"866342")
	mesh.box(pot+Vector3.UP*.246,Vector3(.169,.057,.046),WOOD)
	for side in [-1,1]:mesh.box(pot+Vector3(side*.246,.138,0),Vector3(.127,.051,.061),"292521")
	if details:
		details.kitchen(at,width)
	elif trade=="herbs":
		for i in 2:props.jar(at+Vector3(.19+.245*i,.85,-.08),.88,"545d49")
	else:
		ceramics.bowl(at+Vector3(.254,.85,.151))
		props.jar(at+Vector3(.3,.85,-.136),.91,"533e32")

func side_counter(at:Vector3):
	# Return along the outer wall, ending before the operable window.
	solid(at+Vector3.UP*.388,Vector3(.45,.776,.69))
	for sx in [-1,1]:
		for sz in [-1,1]:
			mesh.box(at+Vector3(.169*sx,.37,.267*sz),Vector3(.066,.75,.066),WOOD)
	for y in [.16,.74]:
		mesh.box(at+Vector3.UP*y,Vector3(.46,.061,.69),timber)
	if trade=="net":
		# Bound fish creel and a diamond mesh drying above the bench.
		ceramics.origin=at+Vector3.UP*.77
		ceramics.drum(.23,.17,.46,"a88149")
		for j in 6:ceramics.drum(.04+j*.075,.177,.022,"6c4b2b")
		ceramics.drum(.45,.12,.025,"3d3020")
		for s in [-1,1]:
			for j in 8:
				var a=at+Vector3(-.12,1.27+.09*j,-s*.27)
				mesh.beam(a,a+Vector3(0,.29,s*.54),.009,.009,"ad9565")
	else:
		for j in 3:
			ceramics.bowl(at+Vector3(.018,.191+j*.044,0))
		if trade=="herbs":
			for j in 2:props.jar(at+Vector3(0,.77,(j-.5)*.32),1.14,"886242")
		else:
			mesh.box(at+Vector3.UP*.796,Vector3(.388,.045,.49),"ae7c47")
			mesh.box(at+Vector3(0,.868,.036),Vector3(.029,.102,.232),"86817a")
			mesh.box(at+Vector3(0,.907,.201),Vector3(.044,.042,.135),"392822")
		for i in 3:
			var p=at+Vector3(0,2.12,(i-1)*.183)
			mesh.box(p+Vector3.UP*.16,Vector3(.014,.32,.014),"ae9467")
			if trade=="herbs":
				for j in 5:
					mesh.box(p+Vector3((j-2)*.023,-.17,.025*(j%2)),Vector3(.034,.35+.04*(j%3),.041),"706c3e" if j%2 else "a08745",.12*(j-2))
			else:
				mesh.box(p-Vector3.UP*.115,Vector3(.027,.33,.026),TRIM)
				mesh.box(p-Vector3.UP*.31,Vector3(.039,.108,.097),"bc9057")
	mesh.box(at+Vector3.UP*2.36,Vector3(.061,.071,.84),WOOD)

func family_table(at:Vector3,places:int):
	if vignette.profile=="supper":mesh.st.set_uv(Vector2(1,0))
	solid(at+Vector3.UP*.374,Vector3(1.37,.748,.72))
	for x in [-.58,.58]:
		for z in [-.26,.26]:
			mesh.box(at+Vector3(x,.34,z),Vector3(.081,.68,.081),WOOD)
	mesh.box(at+Vector3.UP*.607,Vector3(1.28,.13,.64),WOOD)
	for j in 4:
		mesh.box(at+Vector3(0,.712,(j-1.5)*.18),Vector3(1.37,.076,.177),timber)
	if vignette.profile=="supper":
		mesh.st.set_uv(Vector2.ZERO)
		vignette.supper(at+Vector3.UP*.75)
		return
	for i in places:
		var pos=at+Vector3(.43*(i-(places-1)*.5),.75,-.141)
		ceramics.bowl(pos)
		for j in 2:
			mesh.box(pos+Vector3(.148+j*.022,.009,.01),Vector3(.013,.018,.262),"cb995f")
	props.jar(at+Vector3(.31,.75,.14),1.1,"546953")
	ceramics.bowl(at+Vector3(-.16,.75,.14))

func workbench(at:Vector3,width:float):
	solid(at+Vector3.UP*.41,Vector3(width,.82,.55))
	for s in [-1,1]:
		for z in [-.21,.21]:
			mesh.box(at+Vector3((width*.5-.08)*s,.39,z),Vector3(.075,.78,.07),WOOD)
	mesh.box(at+Vector3.UP*.78,Vector3(width,.08,.56),timber)
	mesh.box(at+Vector3.UP*.18,Vector3(width,.06,.48),WOOD)
	if details and details.habit=="working":
		details.goods.drape(at+Vector3(-width*.29,.82,.282),Vector3.BACK,.272,.055,.49,tint,details.trim)
	for j in 3:
		var stack=at+Vector3(.37*(j-1),.21,0)
		for k in (4 if not details or details.habit=="stock" else 1+(j%2)):
			mesh.box(stack+Vector3(0,.035+k*.071,.018*sin(j+k)),Vector3(.337,.068,.41),tint if j!=1 else "b79868")
	if equipment and trade in ["paper","dye","silk"]:
		equipment.craft(at+Vector3.UP*.82,width)
		return
	if trade=="paper":
		for j in 2:
			var center=at+Vector3((j-.5)*.58,1.04,0)
			ceramics.origin=center
			if j==0:ceramics.drum(.03,.193,.397,"d8bb79")
			for k in 10:
				mesh.box(center+Vector3.RIGHT.rotated(Vector3.UP,TAU*k/10.)*.195,Vector3(.018,.465,.018),TRIM)
			for y in [-.197,.244]:ceramics.drum(y,.207,.049,"613428")
			mesh.box(center+Vector3(0,.802,0),Vector3(.013,1.106,.013),"553723")
	else:
		mesh.box(at+Vector3.UP*1.79,Vector3(width,.058,.075),WOOD)
		for s in [-1,1]:
			mesh.box(at+Vector3(s*(width*.5-.05),1.31,0),Vector3(.068,.96,.074),timber)
			curtain(at+Vector3(.33*s,1.77,0),.52,.86 if s<0 else .54)
		props.jar(at+Vector3(.29,.82,.05),.84,"594737")
