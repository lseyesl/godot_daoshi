@tool
extends RefCounted
## Static non-interactive vignettes. Coordinates are relative to occupied supports.
var m
var kit
var goods
var finish
var tone:String
var trim:String
var kind:String
var habit:String
var grade:int
var names:Array[String]=[]

func _init(plan):
	m=plan.mesh
	kit=plan.furniture
	grade=kit.grade
	goods=plan.details.goods
	finish=preload("household_finishes.gd").new(m)
	tone=plan.details.dye
	trim=plan.details.trim
	kind=plan.trade
	habit=plan.details.habit

func note(label:String):
	if label not in names:names.append(label)

# Face outward towards the entry. Use a painted patina, no reflection viewport.
func disc(p:Vector3,r:float,d:float,face:String,edge:String):
	for j in 16:
		var a=Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/16.)*r
		var b=Vector3.RIGHT.rotated(Vector3.BACK,TAU*(j+1)/16.)*r
		var back=p+Vector3.BACK*d
		m.quad(p+a,p+b,back+b,back+a,edge)
		m.st.set_color(Color(face))
		for v in [p,p+a,p+b,back,back+b,back+a]:m.st.add_vertex(v)

func comb(p:Vector3):
	note("木梳")
	var bone="d9bc7e" if grade==2 else "955932"
	m.box(p+Vector3.UP*.008,Vector3(.186,.016,.026),bone)
	for i in 15:
		var length=.055-.018*pow((i-7)/7.,2.)
		m.box(p+Vector3((i-7)*.012,.008,-length*.5-.011),Vector3(.007,.012,length),bone)

func vanity(p:Vector3):
	note("梳妆匣")
	note("铜镜")
	var y=[.042,.076,.112][grade]
	m.box(p+Vector3.UP*y*.5,Vector3(.421,y,.202),kit.wood)
	m.box(p+Vector3.UP*(y-.009),Vector3(.435,.018,.214),kit.rim)
	if grade:
		for s in [-1,1]:
			m.box(p+Vector3(s*.099,y*.407,-.104),Vector3(.185,y*.613,.014),kit.rim)
			m.box(p+Vector3(s*.099,y*.407,-.119),Vector3(.037,.017,.018),trim)
	var center=p+Vector3(0,y+.195,.028)
	var brass=["876333","b68442","cfaa60"][grade]
	for s in [-1,1]:
		m.box(p+Vector3(s*.167,y+.112,.043),Vector3(.024,.224,.031),kit.rim)
		m.box(center+Vector3(s*.154,0,.015),Vector3(.075,.024,.024),brass)
		m.box(center+Vector3(s*.167,.029,.015),Vector3(.034,.023,.037),brass)
	disc(center,.15,.028,brass,kit.wood)
	disc(center+Vector3.FORWARD*.002,.134,.001,"56533e",brass)
	disc(center+Vector3.FORWARD*.004,.124,.001,["79765d","91937e","ada98c"][grade],brass)
	for i in 2:
		m.box(center+Vector3(-.049+i*.018,.022,-.006),Vector3(.01-i*.004,.127-i*.024,.002),"c6c09a",-.58)
	if grade==2:
		for j in 16:
			var bead=Vector3.RIGHT.rotated(Vector3.BACK,TAU*j/16.)*.142
			m.box(center+bead+Vector3.FORWARD*.002,Vector3(.009,.009,.005),"f3d186",.78)
	comb(p+Vector3(.039 if habit=="working" else -.026,0,-.153))
	if grade:
		note("发簪")
		var pin=p+Vector3(-.128,y+.008,-.047)
		m.box(pin,Vector3(.132,.009,.009),brass)
		m.box(pin+Vector3.LEFT*.066,Vector3(.02,.017,.02),"81a185",.71)
	if kind=="stage":
		note("胭脂盒")
		kit.turned(p+Vector3(.128,y,-.032),[Vector2.ZERO,Vector2(.04,0),Vector2(.041,.04),Vector2(.034,.04),Vector2(0,.037)],[kit.wood,kit.rim,brass,"9c4734"])

func letter(p:Vector3):
	note("家书")
	var paper=["bca178","d5ba86","e1cea4"][grade]
	var count=3 if habit=="stock" else 1
	for j in count:
		goods.box(p+Vector3(j*.012,.006+j*.012,0),Vector3(.272,.012,.31),paper,j*.042)
	var top=p+Vector3.UP*(.012*count)
	if habit=="fold":
		note("束信绳")
		m.box(top+Vector3.UP*.003,Vector3(.016,.006,.315),"6d5030")
		m.box(top+Vector3.UP*.004,Vector3(.278,.006,.012),"735436")
		m.box(top+Vector3.UP*.011,Vector3(.035,.014,.026),kit.wood,.31)
	else:
		for col in (3 if habit=="working" else 5):
			for j in (4 if col==2 else 8):
				var mark=top+Vector3(.093-.035*col,.002,.111-j*.026)
				m.box(mark,Vector3(.015,.002,.006),"66513b",.07*j)
				m.box(mark+Vector3(.003,0,.005),Vector3(.004,.002,.011),"66513b")
		note("镇纸")
		m.box(top+Vector3(0,.012,.135),Vector3(.233,.024,.027),kit.wood)
	if kind=="watch":
		note("旧钥匙")
		var key=p+Vector3(.203,.007,-.044)
		m.box(key,Vector3(.014,.014,.174),kit.accent)
		for z in [-.081,-.055]:m.box(key+Vector3(.015,0,z),Vector3(.035,.014,.011),kit.accent)
		m.box(key+Vector3.BACK*.094,Vector3(.055,.014,.036),kit.accent)

func horse(p:Vector3):
	note("木马拖车")
	var wood="bc8248" if grade==0 else "9b4930"
	m.box(p+Vector3.UP*.073,Vector3(.318,.029,.119),kit.wood)
	for s in [-1,1]:
		for t in [-1,1]:
			var wheel=p+Vector3(s*.106,.051,t*.072-.011)
			disc(wheel,.051,.022,wood,kit.wood)
			disc(wheel+Vector3.FORWARD*.003,.015,.027,trim,trim)
		m.box(p+Vector3(.086*s,.123,0),Vector3(.034,.083,.064),wood,.16*s)
	m.box(p+Vector3.UP*.181,Vector3(.218,.076,.077),wood)
	m.box(p+Vector3(-.087,.244,0),Vector3(.063,.128,.065),wood,.41)
	m.box(p+Vector3(-.135,.29,0),Vector3(.117,.05,.062),wood,.26)
	for s in [-1,1]:
		m.box(p+Vector3(-.114,.323,.022*s),Vector3(.016,.042,.014),kit.wood,-.22)
		m.box(p+Vector3(-.135,.293,.032*s),Vector3(.01,.01,.005),"292120")
	m.box(p+Vector3(.129,.164,0),Vector3(.025,.102,.039),kit.wood,.53)
	m.box(p+Vector3(.015,.208,0),Vector3(.091,.045,.088),tone)
	if grade:m.box(p+Vector3(.015,.231,0),Vector3(.019,.006,.089),trim)
	m.beam(p+Vector3(-.145,.078,0),p+Vector3(-.262,.008,-.063),.009,.009,"966739")

func personal_desk(top:Vector3):
	var at=top+Vector3(.058,0,-.112)
	match kind:
		"stage","silk","dye":vanity(at)
		"cradle":horse(at+Vector3.RIGHT*.021)
		"herbs":
			note("随身药瓶")
			var glaze=["694434","59746b","b6b9a0"][grade]
			for j in (3 if habit=="stock" else 1):
				var b=at+Vector3(.246,0,.017) if habit=="working" else at+Vector3(.103*j-.103,0,.057)
				kit.turned(b,[Vector2.ZERO,Vector2(.038,0),Vector2(.047,.088),Vector2(.021,.119),Vector2(.024,.142),Vector2(0,.142)],[kit.wood,glaze,glaze,trim,kit.wood])
				if habit!="working":m.box(b+Vector3.UP*.15,Vector3(.028,.026,.028),kit.rim)
			if habit=="working":
				goods.open_packet(at+Vector3(0,0,-.093))
			else:medicine(at+Vector3(.054,0,-.105))
		"net","meal","mill":
			note("针线盘")
			var tray=at+Vector3(.03,0,-.042)
			kit.turned(tray,[Vector2.ZERO,Vector2(.147,0),Vector2(.17,.063),Vector2(.155,.067),Vector2(.14,.028),Vector2(0,.028)],[kit.wood,kit.rim,trim,kit.wood,kit.wood])
			for j in (4 if habit=="stock" else 2):
				var c=tray+Vector3(.055*(1 if j%2 else -1),.028,.046*(1 if j<2 else -1))
				kit.turned(c,[Vector2.ZERO,Vector2(.037,0),Vector2(.037,.066),Vector2(.02,.066),Vector2(.02,.089),Vector2(0,.089)],[kit.rim,[tone,trim,"7b453d","567378"][j],kit.rim,trim,kit.wood])
			if kind=="net":
				note("补网梭")
				var tool=tray+Vector3(0,0,-.213)
				var angle=.21 if habit=="working" else 0.
				var axis=Vector3.RIGHT.rotated(Vector3.UP,angle)
				for s in [-1,1]:
					var side=Vector3.BACK.rotated(Vector3.UP,angle)*.02*s
					m.beam(tool+side-axis*.149+Vector3.UP*.008,tool+side+axis*.11+Vector3.UP*.008,.011,.014,"bd874f")
					m.beam(tool+side+axis*.105+Vector3.UP*.008,tool+axis*.15+Vector3.UP*.008,.011,.014,"bd874f")
				goods.box(tool+Vector3.UP*.01,Vector3(.142,.02,.034),trim,angle)
			else:
				note("针插")
				var cushion=tray+Vector3(-.056,0,-.216)
				kit.turned(cushion,[Vector2.ZERO,Vector2(.048,0),Vector2(.056,.026),Vector2(.038,.056),Vector2(0,.069)],[kit.wood,kit.rim,"954234","ac5a47"])
				for i in [-1,1]:
					m.beam(cushion+Vector3.UP*.046,cushion+Vector3(i*.023,.111,.009),.004,.004,"c6b79b")
			if habit=="working":
				m.beam(tray+Vector3(.054,.08,.044),tray+Vector3(.155,.08,-.032),.005,.006,trim)
				m.beam(tray+Vector3(.155,.08,-.032),tray+Vector3(.24,.008,-.108),.005,.006,trim)
		_:letter(at+Vector3.FORWARD*.039)

func medicine(p:Vector3):
	note("折纸药包")
	m.box(p+Vector3.UP*.044,Vector3(.219,.088,.143),"b68e58")
	for s in [-1,1]:
		m.box(p+Vector3(.051*s,.092,0),Vector3(.101,.008,.137),"c5a26a")
		m.box(p+Vector3(.067*s,.098,0),Vector3(.009,.008,.148),"63442b")
		for z in [-1,1]:m.box(p+Vector3(.067*s,.048,.072*z),Vector3(.009,.096,.005),"63442b")
	m.box(p+Vector3.UP*.098,Vector3(.039,.007,.12),"ead29e")
	for j in [-1,0,1]:m.box(p+Vector3(0,.103,j*.023),Vector3(.021,.003,.006),"6d4831")

func chest(top:Vector3,w:float)->bool:
	if kind!="cradle":return false
	note("拨浪鼓")
	var p=top+Vector3.LEFT*w*.164
	m.box(p+Vector3.UP*.012,Vector3(.213,.024,.118),kit.wood)
	m.box(p+Vector3.UP*.084,Vector3(.023,.136,.023),trim)
	disc(p+Vector3(0,.201,-.031),.091,.062,"ac4a2c",kit.rim)
	disc(p+Vector3(0,.201,-.034),.076,.068,"d4aa64",trim)
	disc(p+Vector3(0,.201,-.036),.032,.072,tone,trim)
	for s in [-1,1]:
		var end=p+Vector3(.105*s,.119,0)
		m.beam(p+Vector3(.083*s,.203,0),end,.005,.005,"946233")
		m.box(end,Vector3(.028,.028,.028),kit.rim,.42)
	var blocks=top+Vector3.RIGHT*w*.18
	note("积木")
	for j in (4 if grade else 2):
		var pos=blocks+Vector3(.076*((j%2)-.5),.034+.068*floori(j/2.),0)
		goods.box(pos,Vector3(.067,.068,.067),[tone,trim,"97522b","456770"][j],.052*j)
	return true

func rear(p:Vector3,w:float,d:float,style:String)->bool:
	if w<1.2:return false
	if style=="linen":
		clothes(p,w,d)
		return true
	if kind in ["net","meal","mill","watch"]:
		wash(p,w,d)
		return true
	return false

func wash(p:Vector3,w:float,d:float):
	note("面巾架")
	note(["木箍盆","粗陶脸盆","铜脸盆"][grade])
	var bowl=p+Vector3.RIGHT*w*.151
	var metal=["8a5737","577070","ac773c"][grade]
	var lip=["543928","a4ac8b","e1b76a"][grade]
	kit.turned(bowl,[Vector2.ZERO,Vector2(.145,0),Vector2(.215,.142),Vector2(.22,.167),Vector2(.201,.17),Vector2(.18,.108),Vector2(0,.108)],
		[kit.wood,metal,lip,lip,metal,"536864" if habit=="working" else "735a41"])
	if not grade:
		for y in [.044,.114]:
			var r=.149+y*.49
			kit.turned(bowl,[Vector2(r,y),Vector2(r+.008,y+.014)],["453b32"])
	var rack=p+Vector3(-w*.23,0,-.083)
	for s in [-1,1]:
		var leg=rack+Vector3.RIGHT*s*.203
		m.box(leg+Vector3.UP*.019,Vector3(.071,.038,.255),kit.wood)
		m.box(leg+Vector3.UP*.299,Vector3(.035,.597,.035),kit.rim)
		m.box(leg+Vector3.UP*.584,Vector3(.047,.032,.047),trim)
	m.box(rack+Vector3.UP*.546,Vector3(.481,.037,.042),kit.wood)
	var length=.466 if habit=="working" else .317
	goods.drape(rack+Vector3(0,.557,-.018),Vector3.FORWARD,.259,.044,length,"c2ad88",tone,.87,.041 if habit=="working" else 0.)
	if habit=="stock":
		for j in 3:m.box(p+Vector3(w*.383,.035+j*.07,0),Vector3(.221,.069,.282),tone if j!=1 else trim)
	else:comb(p+Vector3(w*.387,0,-.04))

func clothes(p:Vector3,w:float,d:float):
	note("交领短衫")
	note("木衣架")
	var hook=p+Vector3(-w*.21,0,-.056)
	for s in [-1,1]:
		var leg=hook+Vector3.RIGHT*s*.292
		m.box(leg+Vector3.UP*.018,Vector3(.073,.036,d*.56),kit.wood)
		m.box(leg+Vector3.UP*.427,Vector3(.041,.854,.041),kit.rim)
	m.box(hook+Vector3.UP*.817,Vector3(.682,.042,.046),kit.wood)
	if w>=1.52:drying(hook)
	var collar=hook+Vector3(0,.723,-.047)
	m.box(collar+Vector3(0,.066,.027),Vector3(.027,.129,.026),trim)
	for s in [-1,1]:
		var shoulder=collar+Vector3(s*.192,-.086,0)
		m.beam(collar,shoulder,.05,.06,tone)
		m.box(shoulder+Vector3.UP*(-.142),Vector3(.117,.324,.072),tone)
		m.box(shoulder+Vector3.UP*(-.293),Vector3(.12,.033,.074),trim)
	goods.drape(collar+Vector3(0,-.053,-.012),Vector3.FORWARD,.344,0.,.546,tone,trim,.69,.016)
	for s in [-1,1]:
		m.beam(collar+Vector3(s*.083,-.04,-.046),collar+Vector3(-s*.064,-.239,-.057),.018,.03,trim)
	m.box(collar+Vector3(0,-.284,-.048),Vector3(.321,.043,.059),kit.wood)
	var stack=p+Vector3.RIGHT*w*.204
	for i in (3 if habit=="fold" else 1):
		goods.box(stack+Vector3.UP*(.046+.092*i),Vector3(.394,.092,.33),tone if i!=1 else "bc996a",.04*i)
	if habit=="working":goods.drape(stack+Vector3(0,.093,-.169),Vector3.FORWARD,.302,.29,.286,"a98357",tone)

func shoes(p:Vector3):
	if kind not in ["watch","net","meal","cradle","silk","dye"]:return
	note("布鞋")
	for s in [-1,1]:
		var stagger=.058 if habit=="working" else 0.
		var yaw=PI*.5+s*(.31 if habit=="working" else .037)
		finish.slipper(p+Vector3(.091*s,.011,-.108+stagger*s),yaw)

# Fleeting activity, frozen at departure. Fits even the .594 x .53 tea table.
func leftovers(p:Vector3):
	note("剩饭碗")
	var clay=["815039","57756d","c6c7ac"][grade]
	var edge=["422d23","adad7b","3e6274"][grade]
	var busy=habit=="working"
	var bowl=p+Vector3(-.134,0,-.018 if busy else .065)
	kit.turned(bowl,[Vector2.ZERO,Vector2(.054,0),Vector2(.054,.019),Vector2(.102,.086),Vector2(.101,.094),Vector2(.09,.094),Vector2(.072,.062),Vector2(0,.062)],[edge,edge,clay,edge,edge,clay,"9f7447"])
	# Bare broth shows where rice has been eaten away.
	for j in (6 if habit=="fold" else 15):
		var grain=bowl+Vector3(.017*(j%4)-.039,.065+.003*(j%2),.015*(j/4)-.014)
		goods.box(grain,Vector3(.021,.009,.015),"dbc297",.87*j)
	var plate=p+Vector3(.112,0,.11 if busy else .023)
	kit.turned(plate,[Vector2.ZERO,Vector2(.079,0),Vector2(.119,.031),Vector2(.115,.039),Vector2(.083,.017),Vector2(0,.017)],[edge,clay,edge,clay,clay])
	if kind=="herbs":
		note("余下的枣糕")
		for i in 2:
			var cake=plate+Vector3(.074*i-.037,.017,.012*i)
			kit.turned(cake,[Vector2(.035,0),Vector2(.032,.043),Vector2(0,.043)],["9d612b","e6b36d"])
			m.box(cake+Vector3.UP*.045,Vector3(.013,.009,.022),"772e1f")
	elif kind=="net":
		note("鱼骨")
		m.box(plate+Vector3.UP*.024,Vector3(.147,.009,.009),"d5bd8c")
		for i in 6:
			for sign_z in [-1,1]:
				goods.box(plate+Vector3(.016*i-.046,.024,.019*sign_z),Vector3(.007,.01,.044),"ebd4a1",.51*sign_z)
		m.box(plate+Vector3(.064,.035,0),Vector3(.038,.036,.045),"594233")
	else:
		note("半碟小菜")
		for i in (11 if habit=="stock" else 6):
			goods.box(plate+Vector3(.033*cos(i*2.4),.026+.013*(i/4),.031*sin(i*2.4)),Vector3(.053,.018,.021),["69703e","b26634","969451"][i%3],.7*i)
	for i in 2:
		var spread=.21*i if habit=="working" else 0.
		goods.box(p+Vector3(.012+i*.029,.007,-.156-i*.044),Vector3(.249,.014,.012),kit.wood,.066+spread)
	if habit=="working":
		note("洒落饭粒")
		for j in 8:
			goods.box(p+Vector3(-.171+.061*cos(j*2.3),.004,-.167+.031*sin(j)),Vector3(.014,.008,.007),"e4c899",j*.62)

# Old supplies stay between the legs, below the apron of the back bench.
func tucked(p:Vector3,w:float):
	var at=p+Vector3.RIGHT*(w*.5-.372)
	if kind=="net":
		note("盘绳")
		for layer in 4:
			for j in 12:
				var angle=TAU*j/12.
				var center=at+Vector3(.127*sin(angle),.021+.039*layer,.127*cos(angle))
				goods.box(center,Vector3(.079,.042,.044),"ac804a" if layer%2 else "916535",angle)
		for x in [-.128,.128]:m.box(at+Vector3(x,.083,0),Vector3(.056,.166,.041),"503e2a")
	else:
		note("旧包袱")
		goods.bundle(at,.37,.217,.29,PI+.023,"916a43" if grade==0 else tone,true)
	if w>1.2 and habit!="fold":
		note("空陶罐")
		for i in (2 if habit=="stock" else 1):
			kit.turned(at+Vector3(-.334-i*.243,0,.033),[Vector2.ZERO,Vector2(.073,0),Vector2(.102,.13),Vector2(.062,.193),Vector2(.069,.218),Vector2(.049,.219),Vector2(.049,.167),Vector2(0,.167)],["483224","684636","78513b","503623","a47a50","352220","251914"])

func drying(hook:Vector3):
	note("晾晒布巾")
	m.box(hook+Vector3(.34,.817,0),Vector3(1.337,.038,.038),kit.wood)
	m.box(hook+Vector3(.95,.428,0),Vector3(.032,.856,.032),kit.wood)
	for j in 2:
		var at=hook+Vector3(.463+j*.282,.839,0)
		var cloth=[tone,"bdae85"][j]
		var drop=.39 if habit=="fold" else .54-j*.207
		goods.drape(at+Vector3.FORWARD*.015,Vector3.FORWARD,.238,0.,drop,cloth,trim)
		goods.drape(at+Vector3.BACK*.015,Vector3.BACK,.238,0.,.18,cloth,trim)
		m.box(at,Vector3(.238,.009,.063),cloth)
		for s in [-1,1]:m.box(at+Vector3.RIGHT*s*.077,Vector3(.018,.061,.081),kit.rim)
