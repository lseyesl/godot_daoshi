@tool
extends RefCounted
## Mesh only. RoomPlan owns contacts and HouseholdDetails owns the resident palette.
const IRON="302e2b"
const ASH="43382f"
const BAMBOO="bd9154"
var m
var kit
var detail
var kind:String
var grade:int
var habit:String
var names:Array[String]=[]

func _init(plan):
	m=plan.mesh
	kit=plan.furniture
	detail=plan.details
	kind=plan.trade
	grade=kit.grade
	habit=detail.habit

func stove(p:Vector3,w:float):
	var clay=["8c6545","655c51","506263"][grade]
	var lip=["634b3a","988169","c1b28f"][grade]
	names.append(["夯土灶","青砖灶","釉砖灶"][grade])
	var x=-w*.22
	m.box(p+Vector3.UP*.41,Vector3(w-.03,.82,.722),clay)
	m.box(p+Vector3.UP*.805,Vector3(w,.086,.79),lip)
	m.box(p+Vector3.UP*.066,Vector3(w,.132,.77),ASH)
	if grade:
		var cols=ceili(w/.28)
		for j in 4:
			for i in cols:
				var tile=clay if (i+2*j)%5 else ("605446" if grade==1 else "64716b")
				m.box(p+Vector3(w*((i+.5)/cols-.5),.21+j*.157,.364),Vector3(w/cols-.008,.149,.016),tile)
	else:
		for y in [.17,.67]:m.box(p+Vector3.UP*y,Vector3(w,.039,.746),"714932")
	var flue=p+Vector3(-w*.376,1.738,-.29)
	m.box(flue,Vector3(.147,1.796,.15),ASH)
	for y in [-.78,.084,.832]:m.box(flue+Vector3.UP*y,Vector3(.183,.061,.184),clay)
	var mouth=p+Vector3(x,.337,.376)
	m.box(mouth,Vector3(.36,.29,.012),"201a17")
	for s in [-1,1]:
		m.box(mouth+Vector3(.189*s,0,0),Vector3(.039,.312,.031),ASH)
	for i in 7:
		var a=(i-3)*.349
		var offset=Vector3(sin(a)*.192,cos(a)*.119+.075,0)
		m.box(mouth+offset,Vector3(.078,.07,.036),ASH,-a)
		m.box(mouth+offset-Vector3.UP*.047,Vector3(.075,.061,.014),"201a17",-a)
	for i in 4:
		m.box(mouth+Vector3((i-1.5)*.071,-.109,.009),Vector3(.06,.048,.016),"68513b",i*.13)
	var logs=p+Vector3(w*.228,.365,.376)
	var span=w*.374
	m.box(logs,Vector3(span,.386,.011),"30251e")
	for j in (4 if habit=="stock" else 2):
		for i in 5-j%2:
			var a=logs+Vector3(((i+.5+j%2*.5)/5.-.5)*span,j*.078-.143,.01)
			m.box(a,Vector3(span*.173,.072,.016),kit.wood,.06*sin(i+j))
			m.box(a+Vector3.BACK*.008,Vector3(span*.139,.05,.009),BAMBOO if i%2 else "997549",.08*j)
	names.append("柴薪格")
	var top=p+Vector3(0,.848,.058)
	wok(top+Vector3.RIGHT*x)
	if kind=="meal":cupboard(p,w)
	else:detail.hangers(p,w)
	var side=top+Vector3.RIGHT*w*.235
	match kind:
		"herbs":grinder(side)
		"net":creel(side)
		"watch":
			names.append("更梆")
			m.box(side+Vector3.UP*.045,Vector3(.356,.09,.103),kit.wood)
			m.box(side+Vector3(0,.056,.052),Vector3(.225,.015,.006),ASH)
			m.beam(side+Vector3(-.125,.022,.125),side+Vector3(.161,.022,.193),.031,.034,BAMBOO)
		_:detail.provisions(p,w)
	if kind=="mill":names.append("量粮斗")

func wok(p:Vector3):
	names.append("双耳铁锅")
	kit.turned(p,[Vector2.ZERO,Vector2(.12,0),Vector2(.206,.086),Vector2(.233,.164),
		Vector2(.219,.17),Vector2(.174,.091),Vector2(0,.044)],[IRON,IRON,"43413c","797365",IRON,ASH])
	for s in [-1,1]:
		for z in [-.047,.047]:
			m.box(p+Vector3(s*.239,.143,z),Vector3(.071,.035,.025),IRON)
		m.box(p+Vector3(s*.269,.143,0),Vector3(.023,.035,.114),IRON)
	if habit=="working":
		names.append("木柄汤勺")
		var bowl=p+Vector3(-.073,.066,.027)
		kit.turned(bowl,[Vector2.ZERO,Vector2(.075,.05),Vector2(.063,.05),Vector2(0,.012)],["776e58","968468","514939"])
		m.beam(bowl+Vector3(.061,.04,0),p+Vector3(.303,.287,-.069),.027,.027,BAMBOO)
	else:
		names.append("竹蒸笼" if habit=="stock" else "木锅盖")
		var rise=.146 if habit=="stock" else .012
		kit.turned(p,[Vector2(.206,.15),Vector2(.21,.16+rise),Vector2(.199,.183+rise),Vector2(.067,.228+rise),Vector2(0,.228+rise)],
			[BAMBOO,kit.wood,"9e7041","98663c"])
		m.box(p+Vector3.UP*(.245+rise),Vector3(.129,.038,.038),kit.wood)
		if habit=="stock":
			for y in [.184,.245,.287]:
				kit.turned(p,[Vector2(.211,y),Vector2(.211,y+.011)],["7a512f"])

func cupboard(p:Vector3,w:float):
	names.append("碗橱")
	var width=w*.61
	var at=p+Vector3(w*.123,1.39,-.222)
	for s in [-1,1]:
		m.box(at+Vector3(s*(width*.5-.021),.01,0),Vector3(.042,1.113,.299),kit.wood)
	for j in 3:
		var shelf=at+Vector3.UP*(j*.281)
		m.box(shelf,Vector3(width,.043,.301),kit.rim)
		if j==2:break
		if grade==2 and j==0:
			for k in 2:
				var door=shelf+Vector3((k-.5)*width*.44,.141,.136)
				m.box(door,Vector3(width*.43,.231,.032),kit.wood)
				for i in range(-2,3):m.box(door+Vector3(i*.067*width,0,.018),Vector3(.016,.182,.011),kit.rim)
				m.box(door+Vector3((.5-k)*width*.326,0,.029),Vector3(.029,.041,.022),kit.accent)
		else:
			for i in 2:
				for k in (3 if habit=="stock" else 1+i):
					detail.pots.bowl(shelf+Vector3(width*.205*(i-.5)*2,.022+k*.046,0))

func grinder(p:Vector3):
	names.append("药碾")
	m.box(p+Vector3.UP*.042,Vector3(.419,.084,.189),"72695b")
	for s in [-1,1]:
		m.box(p+Vector3(0,.105,s*.076),Vector3(.413,.081,.039),"928475")
	m.box(p+Vector3.UP*.085,Vector3(.354,.009,.093),"656638")
	var c=p+Vector3(.041 if habit=="working" else 0.,.195,0)
	for i in 8:
		m.box(c,Vector3(.21,.042,.069),"49463f",i*PI/8.)
	m.box(c,Vector3(.043,.043,.372),BAMBOO)
	for s in [-1,1]:m.box(c+Vector3(0,0,s*.148),Vector3(.057,.057,.078),kit.wood)
	if habit=="stock":detail.goods.bundle(p+Vector3(0,0,.194),.275,.137,.145,0.,"ab8552")

func creel(p:Vector3):
	names.append("竹鱼篓")
	kit.turned(p,[Vector2.ZERO,Vector2(.126,0),Vector2(.161,.13),Vector2(.145,.236),Vector2(.087,.291),
		Vector2(.093,.321),Vector2(.071,.321),Vector2(.065,.276),Vector2(0,.245)],
		[ASH,"97683b",BAMBOO,"946138",kit.wood,BAMBOO,ASH,"2b241d"])
	for i in 12:
		var v=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12.)
		var middle=p+v*.16+Vector3.UP*.13
		m.beam(p+v*.126+Vector3.UP*.012,middle,.012,.014,"72482a")
		m.beam(middle,p+v*.145+Vector3.UP*.236,.012,.014,"72482a")
	for j in 5:
		var y=.042+j*.044
		var r=.162-absf(y-.13)*.166
		kit.turned(p,[Vector2(r,y),Vector2(r+.005,y+.008),Vector2(r,y+.016)],[kit.wood,"946138"])

func craft(p:Vector3,w:float):
	match kind:
		"silk":loom(p,w)
		"dye":vat(p,w)
		"paper":paper(p,w)

func loom(p:Vector3,w:float):
	names.append("木织机")
	var span=w*.69
	var top=p+Vector3(0,.82,-.181)
	for s in [-1,1]:
		var post=p+Vector3(s*span*.5,0,-.18)
		m.box(post+Vector3.UP*.436,Vector3(.059,.872,.067),kit.wood)
		m.beam(post+Vector3.UP*.53,post+Vector3(0,.019,.393),.048,.046,kit.rim)
		m.box(post+Vector3(0,.093,.388),Vector3(.052,.186,.06),kit.wood)
		m.box(post+Vector3(0,.744,0),Vector3(.067,.024,.077),kit.accent)
	m.box(top,Vector3(span+.121,.08,.082),kit.rim)
	var roller=p+Vector3(0,.184,.205)
	m.box(roller,Vector3(span+.106,.068,.073),kit.rim)
	for i in 25:
		var x=Vector3.RIGHT*span*(i-12)*.031
		m.beam(top+x,roller+x,.011,.011,detail.trim if i%4==0 else detail.dye)
	m.box(p+Vector3(0,.455,.058),Vector3(span+.059,.052,.093),kit.wood)
	var run=.31 if habit=="stock" else .225
	detail.goods.drape(roller+Vector3(0,.035,.038),Vector3.BACK,span*.68,.05,run,detail.dye,detail.trim)
	var shuttle=p+Vector3(-.092,.029,.064)
	detail.goods.box(shuttle,Vector3(.337,.041,.064),BAMBOO,.13)
	m.box(shuttle+Vector3.UP*.021,Vector3(.117,.017,.049),detail.dye)

func vat(p:Vector3,w:float):
	names.append("靛染缸")
	var c=p+Vector3(w*.195,0,.015)
	var glaze="395557" if grade==2 else "53483b"
	kit.turned(c,[Vector2.ZERO,Vector2(.153,0),Vector2(.223,.178),Vector2(.208,.339),Vector2(.225,.366),
		Vector2(.229,.411),Vector2(.203,.411),Vector2(.196,.362),Vector2(0,.362)],
		[glaze,glaze,glaze,kit.wood,glaze,detail.trim,glaze,"1d3446"])
	m.beam(c+Vector3(.067,.366,0),c+Vector3(.19,.735,-.147),.033,.03,BAMBOO)
	for s in [-1,1]:
		m.box(p+Vector3(s*(w*.5-.044),.499,-.215),Vector3(.051,.998,.055),kit.wood)
	m.box(p+Vector3(0,1.,-.215),Vector3(w,.05,.053),kit.rim)
	for j in (3 if habit=="stock" else 2):
		var edge=p+Vector3(-w*.346+j*.197,1.021,-.187)
		detail.goods.drape(edge,Vector3.BACK,.179,.059,.852-.127*j,detail.dye if j!=1 else "465f74",detail.trim)
	if habit=="working":detail.goods.drape(c+Vector3(0,.412,.228),Vector3.BACK,.168,.161,.274,"263b59","809897")

func paper(p:Vector3,w:float):
	names.append("纸灯骨架")
	var c=p+Vector3(-w*.218,0,0)
	var paper_color=["cfac74","dfc496","ac4b33"][grade]
	if habit!="working":
		kit.turned(c,[Vector2(0,.049),Vector2(.129,.049),Vector2(.212,.166),Vector2(.212,.361),Vector2(.129,.49),Vector2(0,.49)],
			[kit.wood,paper_color,paper_color,paper_color,kit.wood])
	for i in 12:
		var v=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12.)
		if habit=="working" and i in [0,1,2,3,4,5,6,7]:
			var next=v.rotated(Vector3.UP,TAU/12.)
			var base=c+Vector3.UP*.045
			var mid=c+Vector3.UP*.166
			var shoulder=c+Vector3.UP*.361
			var tip=c+Vector3.UP*.491
			for section in [[base,mid,.128,.215],[mid,shoulder,.215,.215],[shoulder,tip,.215,.128]]:
				var left=[section[0]+v*section[2],section[1]+v*section[3]]
				var right=[section[0]+next*section[2],section[1]+next*section[3]]
				detail.goods.strip(left,right,paper_color)
		var a=c+v*.215+Vector3.UP*.166
		var b=c+v*.215+Vector3.UP*.361
		m.beam(c+v*.128+Vector3.UP*.045,a,.012,.012,kit.rim)
		m.box((a+b)*.5,Vector3(.013,.204,.013),kit.rim)
		m.beam(b,c+v*.128+Vector3.UP*.491,.012,.012,kit.rim)
	for y in [0.,.489]:
		kit.turned(c,[Vector2(0,y),Vector2(.141,y),Vector2(.141,y+.05),Vector2(0,y+.05)],[kit.wood,kit.rim,kit.wood])
	for s in [-1,1]:m.beam(c+Vector3(s*.104,.534,0),c+Vector3(0,.703,0),.013,.013,BAMBOO)
	names.append("裁纸案")
	var stack=p+Vector3(w*.172,0,.056)
	for j in (6 if habit=="stock" else 3):
		detail.goods.box(stack+Vector3.UP*(j*.014+.007),Vector3(.358,.014,.264),"d5b990" if j%2 else "bd9964",.054*j if habit=="working" else 0.)
	for i in 5:
		m.box(stack+Vector3(0,.01,-.205-i*.023),Vector3(.491,.019,.017),BAMBOO)
	var glue=p+Vector3(w*.407,0,-.014)
	kit.turned(glue,[Vector2.ZERO,Vector2(.062,0),Vector2(.078,.131),Vector2(.06,.131),Vector2(0,.119)],[ASH,detail.dye,detail.trim,"d0b895"])
	m.beam(glue+Vector3.UP*.1,glue+Vector3(.036,.305,.072),.018,.017,kit.rim)
