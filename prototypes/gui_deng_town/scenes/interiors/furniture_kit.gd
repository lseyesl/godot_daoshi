@tool
extends RefCounted
## Residential furniture, batched into the host room. Origin at floor centre.
const TABLES=["穿枨板桌","双屉书案","束腰漆案","格柜","条板架","箱座"]
const SEATS=["叉脚凳","编席凳","鼓凳"]
const LAMPS=["陶油盏","青瓷灯","铜座灯"]
const FIXED=[3,5,7,9,10,11,12,15,19,21,22,25,31,42]
var m
var grade:int
var desk:String
var stand:String
var seat:String
var lamp:String
var wood:String
var rim:String
var accent:String

func _init(mesh,kind:String,means:int):
	m=mesh
	grade=means
	wood=["694531","603526","44221e"][means]
	rim=["946840","925436","813023"][means]
	accent=["bf935d","bc894d","d5aa62"][means]
	desk=TABLES[means]
	stand="条板架"
	match kind:
		"herbs","paper","watch":stand="格柜"
		"silk","dye","stage":stand="双屉书案"
		"mill","cradle":stand="箱座"
		"meal":stand="束腰漆案" if grade==2 else "穿枨板桌"
	seat=SEATS[grade]
	lamp=LAMPS[grade]

# A closed faceted profile for turned bases and bowls. Rings are radius, height.
func turned(p:Vector3,rings:Array,colors:Array):
	for j in 12:
		var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/12.)
		var b=Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+1)/12.)
		for k in colors.size():
			var low=rings[k]
			var high=rings[k+1]
			var start=p+Vector3.UP*low.y
			var end=p+Vector3.UP*high.y
			if low.x==0 or high.x==0:
				m.st.set_color(Color(colors[k]))
				m.st.add_vertex(start+a*low.x)
				m.st.add_vertex(end+a*high.x)
				m.st.add_vertex(end+b*high.x if low.x==0 else start+b*low.x)
			else:m.quad(start+a*low.x,end+a*high.x,end+b*high.x,start+b*low.x,colors[k])

static func flame(mesh,p:Vector3):
	# Wick ends 218 mm above the writing surface. Keep the flame independently switchable.
	for i in 7:
		var a=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/7.)*.022
		var b=Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/7.)*.022
		mesh.quad(p+a*.28,p+a+Vector3.UP*.033,p+b+Vector3.UP*.033,p+b*.28,"ffb042")
		mesh.st.set_color(Color("ffdd8d"))
		for v in [p+a+Vector3.UP*.033,p+Vector3(.014,.12,.008),p+b+Vector3.UP*.033]:mesh.st.add_vertex(v)

func oil(p:Vector3):
	if m.has_method("insert_part") and m.insert_part("lamp_%d"%(grade+9),p):return
	var body=["774334","456c65","765131"][grade]
	var edge=["bd8054","9db294","dab064"][grade]
	var neck=[.052,.032,.019][grade]
	turned(p,[Vector2.ZERO,Vector2(.105,0),Vector2(.096,.031),Vector2(neck,.052),
		Vector2(neck,.116),Vector2(.118,.169),Vector2(.12,.187),Vector2(.096,.187),
		Vector2(.082,.162),Vector2(0,.162)],[body,edge,body,body,body,edge,edge,body,"372621"])
	if grade==2:
		turned(p,[Vector2(.019,.063),Vector2(.043,.084),Vector2(.019,.103)],[edge,edge])
	m.box(p+Vector3.UP*.19,Vector3(.021,.056,.021),"302225")

func support(p:Vector3,w:float,d:float,h:float,model:String):
	if m.has_method("insert_part"):
		var index=TABLES.find(model)
		var key=("table_" if index<3 else "stand_")+str(index)
		if m.insert_part(key,p,Vector3(w/1.15,h/.78,d/.72)):return
	var x=w*.5-.085
	var z=d*.5-.085
	var y=h-.069
	var top=p+Vector3.UP*y
	if model=="穿枨板桌":
		for j in 4:
			m.box(top+Vector3(w*((j+.5)/4.-.5),.0345,0),Vector3(w*.25-.002,.069,d),rim if j%2 else "855535")
	else:
		if model=="束腰漆案":
			m.box(top+Vector3.UP*.0345,Vector3(w-.112,.069,d-.112),"622c21")
			for s in [-1,1]:
				m.box(top+Vector3(s*(w*.5-.028),.0345,0),Vector3(.056,.069,d),rim)
				m.box(top+Vector3(0,.0345,s*(d*.5-.028)),Vector3(w-.112,.069,.056),rim)
		else:m.box(top+Vector3.UP*.0345,Vector3(w,.069,d),rim)
		m.box(top-Vector3.UP*.013,Vector3(w-.045,.026,d-.045),wood)
	for s in [-1,1]:
		for t in [-1,1]:
			var foot=p+Vector3(s*x,0,t*z)
			m.box(foot+Vector3.UP*y*.5,Vector3(.076,y,.076),wood)
			if model=="束腰漆案":
				m.box(foot+Vector3.UP*.044,Vector3(.101,.088,.101),rim)
				m.box(foot+Vector3.UP*.093,Vector3(.093,.011,.093),accent)
		m.box(top+Vector3(0,-.077,z*s),Vector3(2*x,.101,.052),wood)
		m.box(top+Vector3(s*x,-.077,0),Vector3(.052,.101,2*z),wood)
		if model in ["条板架","穿枨板桌"]:
			m.box(p+Vector3(s*x,.164,0),Vector3(.046,.052,2*z),wood)
		if model=="束腰漆案":
			m.box(top+Vector3(0,-.109,z*s),Vector3(2*x,.014,.059),accent)
			for t in [-1,1]:
				m.beam(top+Vector3(s*x,-.236,t*z),top+Vector3(s*(x-.145),-.092,t*z),.039,.048,rim)
				m.beam(top+Vector3(s*x,-.236,t*z),top+Vector3(s*x,-.092,t*(z-.145)),.039,.048,rim)
	match model:
		"穿枨板桌":
			m.box(p+Vector3.UP*.164,Vector3(2*x,.052,.049),rim)
		"条板架":
			for i in 5:
				m.box(p+Vector3(0,.211,z*(i-2)*.4),Vector3(2*x,.043,z*.37),rim)
		"双屉书案","格柜","箱座":
			var height=.184 if model=="双屉书案" else y-.075
			var center=top-Vector3.UP*(height*.5+.022)
			m.box(center,Vector3(2*x,height,2*z),wood)
			var rows=2 if model=="格柜" else 1
			var cols=1 if model=="箱座" else 2
			var span=(2*x-.092)/cols
			var step=(height-.031)/rows
			for i in cols:
				for j in rows:
					var face=center+Vector3((i-(cols-1)*.5)*span,(j-(rows-1)*.5)*step,-z-.027)
					m.box(face,Vector3(span-.014,step-.013,.029),rim)
					m.box(face+Vector3(0,step*.12,-.021),Vector3(.046,.059,.015),accent)
					m.box(face+Vector3(0,step*.12,-.034),Vector3(.072,.016,.016),"4a3325")
			for s in [-1,1]:
				m.box(center+Vector3(s*(x+.006),0,0),Vector3(.019,height-.043,2*z-.113),rim)

func stool(p:Vector3,w:float,d:float):
	if m.has_method("insert_part"):
		var scale=Vector3(w/.46,1,d/.42)
		if grade==2:scale=Vector3(minf(w,d)/.42,1,minf(w,d)/.42)
		if m.insert_part("seat_%d"%(grade+6),p,scale):return
	var r=minf(w,d)*.48
	if seat=="鼓凳":
		turned(p,[Vector2.ZERO,Vector2(r*.84,0),Vector2(r*.84,.047),Vector2(r*.68,.064),
			Vector2(r,.196),Vector2(r*.7,.327),Vector2(r,.344),Vector2(r,.393),Vector2(0,.393)],
			[wood,rim,accent,wood,rim,accent,wood,"955234"])
		return
	for s in [-1,1]:
		for t in [-1,1]:
			m.box(p+Vector3(r*s*.67,.013,r*t*.66),Vector3(.05,.026,.05),wood)
			m.beam(p+Vector3(r*s*.67,.022,r*t*.66),p+Vector3(r*s*(.57 if grade else -.61),.344,r*t*.59),.044,.041,wood)
		m.box(p+Vector3(0,.115,s*r*.62),Vector3(r*1.37,.036,.032),rim)
	m.box(p+Vector3.UP*.362,Vector3(w,.062,d),rim)
	if seat=="编席凳":
		for i in 8:
			m.box(p+Vector3((i-3.5)*w*.1,.393,0),Vector3(.099*w,.008,d*.79),"af814d" if i%2 else "c6995c")

func writing(p:Vector3,personal=null):
	support(p,.77,.91,.7975,desk)
	var top=p+Vector3.UP*.7975
	oil(top+Vector3(-.07,0,.17))
	if personal:
		personal.shoes(p)
		personal.personal_desk(top)
		if personal.kind not in ["paper","watch"]:return
	else:register(top)
	inkstone(top)

func register(top:Vector3):
	var book=top+Vector3(.075,0,-.15)
	var cover=["675543","33474c","4c3036"][grade]
	m.box(book+Vector3.UP*.026,Vector3(.33,.052,.37),"ba9962")
	m.box(book+Vector3.UP*.061,Vector3(.35,.018,.39),cover)
	m.box(book+Vector3(.095,.073,0),Vector3(.076,.007,.22),"dfc890")
	for i in 5:
		m.box(book+Vector3(-.151,.072,.074*(i-2)),Vector3(.051,.006,.009),"c5aa79")

func inkstone(top:Vector3):
	if grade>0:
		var ink=top+Vector3(-.24,0,-.12)
		m.box(ink+Vector3.UP*.017,Vector3(.132,.034,.225),"4d4542")
		m.box(ink+Vector3.UP*.035,Vector3(.096,.006,.159),"231f22")
		m.beam(ink+Vector3(-.038,.049,-.16),ink+Vector3(.04,.049,.14),.016,.017,"ba8143")
		m.beam(ink+Vector3(.04,.049,.14),ink+Vector3(.051,.049,.19),.022,.021,"322624")
	if grade==2:
		var seal=top+Vector3(.213,0,.172)
		m.box(seal+Vector3.UP*.056,Vector3(.099,.112,.099),"a5492d")
		m.box(seal+Vector3.UP*.119,Vector3(.063,.031,.063),accent)
