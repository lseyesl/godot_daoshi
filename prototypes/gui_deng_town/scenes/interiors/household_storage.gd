@tool
extends RefCounted
## All coordinates are inside the footprints reserved by RoomPlan.
var m
var kit
var details
var trade:String
var names:Array[String]=[]

func _init(plan):
	m=plan.mesh
	kit=plan.furniture
	details=plan.details
	trade=plan.trade

func note(label:String):
	if label not in names:names.append(label)

func bed(p:Vector3,crosswise:bool):
	var long=Vector3.BACK if crosswise else Vector3.RIGHT
	var wide=Vector3.RIGHT if crosswise else Vector3.BACK
	var grade=kit.grade
	note(["草席板床","格扇架子床","围子漆床"][grade])
	var size=long*1.86+wide*.86
	for s in [-1,1]:
		for t in [-1,1]:
			var foot=p+long*s*.88+wide*t*.38
			m.box(foot+Vector3.UP*.212,Vector3(.087,.424,.087),kit.wood)
			if grade:
				m.box(foot+Vector3.UP*1.184,Vector3(.055,1.58,.055),kit.wood)
				for height in [.47,1.82]:
					m.box(foot+Vector3.UP*height,Vector3(.073,.043,.073),kit.accent)
		m.box(p+wide*s*.375+Vector3.UP*.293,long*1.75+wide*.063+Vector3.UP*.12,kit.wood)
		if grade:
			m.box(p+long*s*.88+Vector3.UP*1.952,wide*.85+long*.084+Vector3.UP*.1,kit.rim)
			m.box(p+wide*s*.38+Vector3.UP*1.952,long*1.85+wide*.08+Vector3.UP*.1,kit.rim)
			if crosswise and s>0:continue
			m.box(p+long*s*.88+Vector3.UP*.93,wide*.76+long*.048+Vector3.UP*.057,kit.rim)
			for j in range(-3,4):
				m.box(p+long*s*.88+wide*j*.09+Vector3.UP*.68,Vector3(.024,.463,.024),kit.wood)
	if grade==2:
		m.box(p+wide*.38+Vector3.UP*.795,long*1.74+wide*.058+Vector3.UP*.48,kit.wood)
		for i in [-1,0,1]:
			m.box(p+wide*.342+long*i*.56+Vector3.UP*.816,long*.507+wide*.027+Vector3.UP*.307,kit.rim)
		for s in [-1,1]:
			var edge=p+long*s*.717-wide*.366+Vector3.UP*1.92
			details.goods.drape(edge,-wide,.25,0.,1.25,details.dye,kit.accent,.78)
		for j in range(-7,8):
			m.box(p+long*j*.11-wide*.38+Vector3.UP*1.83,Vector3(.027,.15,.027),kit.wood)
		m.box(p-wide*.38+Vector3.UP*1.744,long*1.79+wide*.042+Vector3.UP*.043,kit.rim)
	if grade:
		m.box(p+Vector3.UP*2.017,size+Vector3.UP*.03,details.dye)
	m.box(p+Vector3.UP*.385,size+Vector3.UP*.09,kit.rim)
	m.box(p+Vector3.UP*.466,long*1.69+wide*.7+Vector3.UP*.072,"af905b")
	for i in 13:
		m.box(p+long*(i*.031-.784)+Vector3.UP*.503,long*.014+wide*.68+Vector3.UP*.005,"876137")
	var pillow=p-long*.609+Vector3.UP*.57
	m.box(pillow,long*.284+wide*.527+Vector3.UP*.136,"c6a77e")
	for s in [-1,1]:m.box(pillow+wide*s*.192,long*.288+wide*.026+Vector3.UP*.14,details.dye)
	if trade=="cradle":
		quilt(p+long*.325+Vector3.UP*.502,long,wide,1.02,.688)
	else:
		quilt(p+long*.21+Vector3.UP*.502,long,wide,1.25,.688)
	if trade=="cradle":
		m.box(pillow+long*.27-Vector3.UP*.018,long*.176+wide*.324+Vector3.UP*.099,"915141")

# Curved folded edge and a slightly uneven crest. Mesh strips share seam positions.
func quilt(p:Vector3,long:Vector3,wide:Vector3,length:float,width:float):
	var old=[]
	var trim=details.trim
	var cloth=details.dye
	var folded=details.habit=="fold"
	if not folded:note("掀开的被角")
	var profile=[[-.5,0],[-.5,.083],[-.47,.142],[-.41,.156],[-.38,.145],[-.36,.12],
		[-.34,.098],[.12,.11],[.387,.09],[.404,.088],[.47,.08],[.5,.066],[.5,0]]
	for j in profile.size():
		var row=[]
		for i in 13:
			var u=i/12.-.5
			var v=profile[j][0]
			var crease=sin(u*14.+v*4.)
			var lift=profile[j][1]*(1.-.85*u*u+.06*crease)
			var offset=0. if folded else (.028*crease+.037*u)*(1.-absf(v)*2.)
			if not folded:
				# Retreat the head edge diagonally, keeping the foot anchored.
				var corner=clampf(.5+u if trade=="silk" else .5-u,0.,1.)
				var weight=corner*corner*(.5-v)
				offset+=weight*length*(.42 if details.habit=="working" else .33)
				lift*=1.+weight*.84+.16*sin(19.*u+v*7.)
			row.append(p+long*(v*length+offset)+wide*u*width+Vector3.UP*lift)
		if old:
			var band=j in [3,5,9] or (j==10 and trade in ["silk","dye"])
			details.goods.strip(old,row,trim if band else cloth)
			if j==8 and (kit.grade==2 or trade in ["silk","dye"]):
				for i in range(1,11,2):
					var a=old[i]
					var b=old[i+1]
					var c=row[i+1]
					var d=row[i]
					var lift=Vector3.UP*.002
					details.goods.strip([a.lerp(b,.5)+lift,b.lerp(c,.5)+lift],[a.lerp(d,.5)+lift,c.lerp(d,.5)+lift],trim)
			for end in [0,-1]:
				var a=old[end]
				var b=row[end]
				if a.y>p.y and b.y>p.y:
					details.goods.strip([a,b],[Vector3(a.x,p.y,a.z),Vector3(b.x,p.y,b.z)],cloth)
		old=row

func upstairs(p:Vector3):
	note("折边棉被")
	quilt(p+Vector3(0,.697,.321),Vector3.BACK,Vector3.RIGHT,1.212,.846)
	if kit.grade==2:
		for s in [-1,1]:
			details.goods.drape(p+Vector3(.465,1.96,s*.796),Vector3.RIGHT,.247,0.,1.287,details.dye,kit.accent,.81)
		note("侧帐")

func chest(p:Vector3,w:float,d:float,h:float):
	var bands=kit.accent if kit.grade==2 else "45372a"
	note(["板条木箱","包铁衣箱","铜扣漆箱"][kit.grade])
	m.box(p+Vector3.UP*(h*.45),Vector3(w-.048,h*.9,d-.058),kit.wood)
	m.box(p+Vector3.UP*(h-.041),Vector3(w,.082,d),kit.rim)
	for i in 4:
		m.box(p+Vector3(0,.066+(h-.167)*i*.25,d*.5-.026),Vector3(w-.058,(h-.167)*.25-.007,.014),kit.rim)
	for s in [-1,1]:
		var foot=p+Vector3(w*.357*s,0,0)
		m.box(foot+Vector3(0,(h-.083)*.5,d*.5-.013),Vector3(.033,h-.083,.018),bands)
		m.box(foot+Vector3(0,h-.043,d*.5-.002),Vector3(.033,.074,.004),bands)
		if kit.grade:
			m.box(p+Vector3(s*(w*.5-.018),h*.52,0),Vector3(.026,.035,d*.314),bands)
	m.box(p+Vector3(0,h-.117,d*.5-.010),Vector3(.092,.124,.019),kit.accent)
	m.box(p+Vector3(0,h-.143,d*.5-.005),Vector3(.023,.04,.01),kit.wood)

func bin(p:Vector3):
	var grain=trade=="mill"
	note("带盖粮缸" if grain else "编竹篓")
	var body="635447" if grain else "976c39"
	var edge="a98a5a" if grain else "c69a54"
	kit.turned(p,[Vector2.ZERO,Vector2(.144,0),Vector2(.19,.295),Vector2(.184,.387),
		Vector2(.14,.446),Vector2(.15,.477),Vector2(.15,.5),Vector2(.046,.52),Vector2(0,.52)],
		[body,body,body,body,edge,body,edge,edge])
	if not grain:
		for j in 7:
			var y=.034+j*.049
			var r=.149+minf(y,.295)*.158
			kit.turned(p,[Vector2(r,y),Vector2(r+.006,y+.009),Vector2(r,y+.018)],[edge,body])
		for i in 12:
			var dir=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12.)
			m.beam(p+dir*.145+Vector3.UP*.01,p+dir*.19+Vector3.UP*.30,.013,.014,"75502b")
	m.box(p+Vector3.UP*.534,Vector3(.078,.031,.038),kit.wood)

# Replace the left bays with doors or drawers. Leave actual stock in the open bays.
func cabinet(p:Vector3,w:float,tiers:int,n:int)->int:
	var fabric=trade in ["silk","dye","cradle","stage"]
	# Keep space for a sliding pair on narrow three-bay wardrobes.
	var span=2 if fabric and n==3 else maxi(1,n/2)
	var width=(w-.08)*span/n
	var center=p+Vector3(-w*.5+.04+width*.5,.18,0)
	var h=tiers*.399
	note("格门衣柜" if fabric else ("纸匣柜" if trade=="paper" else "粮架"))
	var sliding=fabric and details.habit!="fold" and width>.51
	if sliding:
		note("半开衣柜")
		m.box(center+Vector3(0,h*.5,-.21),Vector3(width-.009,h,.026),"35201a")
		for side in [-1,1]:
			m.box(center+Vector3(side*(width*.5-.018),h*.5,0),Vector3(.026,h,.42),kit.wood)
		for level in tiers:
			var shelf=center+Vector3.UP*(level*.399)
			if level:m.box(shelf-Vector3.BACK*.021,Vector3(width-.035,.032,.36),kit.rim)
			for i in (3 if details.habit=="stock" else 1+level%2):
				var folded=shelf+Vector3(-width*.19,.072+i*.089,-.023)
				details.goods.box(folded,Vector3(width*.47,.089,.326),details.dye if i%2 else "caa878",.035*i)
	else:
		m.box(center+Vector3.UP*h*.5,Vector3(width-.009,h,.447),kit.wood)
	var rows=1 if fabric else tiers
	var step=h/rows
	var half=(width-.027)*.5
	for s in [-1,1]:
		for j in rows:
			var face=center+Vector3(s*half*.5,step*(j+.5),.232)
			if sliding and s<0:
				face+=Vector3(half*(.74 if details.habit=="working" else .48),0,-.053)
			m.box(face,Vector3(half-.009,step-.058,.021),kit.rim)
			if fabric:
				m.box(face+Vector3.BACK*.013,Vector3(half-.054,step-.14,.013),kit.wood)
				for i in range(-1,2):
					m.box(face+Vector3(i*half*.19,step*.215,.021),Vector3(.013,step*.37,.01),kit.rim)
				for y in [.024,.394,-.23]:
					m.box(face+Vector3(0,step*y,.021),Vector3(half-.053,.024,.01),kit.rim)
			var pull=face+Vector3(-s*(half*.5-.048) if fabric else 0.,0,.022)
			m.box(pull,Vector3(.047,.08,.011),kit.accent)
			if not fabric:m.box(face+Vector3(0,.086,.017),Vector3(.093,.042,.011),"c5aa77")
	return span
