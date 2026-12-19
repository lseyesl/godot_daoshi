@tool
extends RefCounted
## Fixed tableaux, in local metres. Only borrow the room builder during furnishing.
const SAMPLES={21:["cradle","mend"],19:["meal","supper"],25:["herbs","ledger"]}
var profile:=""
var m
var pots
var plan:WeakRef
var finish

func _init(lot:int,kind:String,builder):
	if SAMPLES.has(lot) and SAMPLES[lot][0]==kind:
		profile=SAMPLES[lot][1]
	m=builder.mesh
	if profile!="":finish=preload("household_finishes.gd").new(m)
	pots=builder.ceramics
	plan=weakref(builder)

func round_part(p:Vector3,r:float,h:float,c:String):
	pots.origin=p
	pots.drum(0.,r,h,c)

func mending(p:Vector3):
	# The window is at -X. The hem falls over the edge facing the stairs.
	# A slack line tied between the two far canopy posts.
	var floor_at=p+Vector3(.928,-.69,-.135)
	finish.weave(floor_at,Vector2(.64,1.25),false)
	finish.slipper(floor_at+Vector3(-.037,.025,-.105),.12)
	finish.slipper(floor_at+Vector3(.059,.025,.113),-.37)
	finish.rub(p+Vector3(.525,-.321,-.261),Vector3.FORWARD*.85,Vector3.UP*.12,"ac7548")
	# A blue work jacket on the accessible bedpost, opposite the drying line.
	var hook=p+Vector3(.512,.94,-.955)
	m.box(hook,Vector3(.186,.04,.042),"704333")
	for side in [-1,1]:
		var shoulder=hook+Vector3(.065,-.172,side*.142)
		m.beam(hook+Vector3(.055,0,0),shoulder,.047,.066,"47565a")
		m.box(shoulder+Vector3(0,-.255,side*.015),Vector3(.104,.546,.114),"465459")
		m.box(shoulder+Vector3(.002,-.471,side*.015),Vector3(.108,.041,.119),"978367")
		m.beam(hook+Vector3(.13,-.047,side*.038),hook+Vector3(.13,-.293,-side*.016),.021,.022,"a39877")
	for i in 5:
		var fold=hook+Vector3(.067+.011*(i%2),-.493,(i-2)*.051)
		m.box(fold,Vector3(.087,.79+.045*cos(i),.059),"394749" if i%2 else "425053")
		m.box(fold+Vector3(.046,-.345,0),Vector3(.01,.024,.056),"8c8772")
	var mid=p+Vector3(-.475,1.12,0)
	for side in [-1,1]:
		m.beam(mid,mid+Vector3(0,.13,.955*side),.014,.014,"b99763")
	for j in 3:
		var offset=[-.56,-.13,.42][j]
		var peg=mid+Vector3(0,.136*absf(offset),offset)
		var dye=["bfab87","777962","58667c"][j]
		var length=[.42,.31,.604][j]
		for k in 5:
			var fold=peg+Vector3(.02*(k%2),-length*.5,(k-2)*.067)
			m.box(fold,Vector3(.027,length+.023*sin(k),.071),dye)
			m.box(fold-Vector3.UP*(length*.5-.054),Vector3(.032,.021,.071),"d0b078")
		for z in [-.107,.107]:m.box(peg+Vector3(.013,0,z),Vector3(.044,.083,.034),"945833")
	var blue="58667c"
	m.box(p+Vector3(.306,.012,.41),Vector3(.417,.024,.34),blue)
	m.box(p+Vector3(.517,-.151,.41),Vector3(.026,.348,.34),blue)
	for z in [.27,.31,.52]:
		m.box(p+Vector3(.534,-.145,z),Vector3(.018,.31,.014),"768397")
	m.box(p+Vector3(.535,-.292,.41),Vector3(.012,.025,.342),"c4a575")
	var shirt=p+Vector3(.003,.034,.316)
	m.box(shirt,Vector3(.323,.032,.432),"9f4f3e")
	for side in [-1,1]:
		m.box(shirt+Vector3(0,.001,side*.276),Vector3(.142,.032,.152),"af5641")
		m.box(shirt+Vector3(0,.019,side*.333),Vector3(.147,.012,.031),"d1b078")
		m.beam(shirt+Vector3(-.16,.02,side*.07),shirt+Vector3(.019,.021,0),.027,.012,"efca97")
	m.box(shirt+Vector3(.098,.021,.0),Vector3(.137,.012,.023),"d2ae76")
	var patch=shirt+Vector3(.071,.024,-.109)
	m.box(patch,Vector3(.118,.014,.128),"79504b")
	for j in 6:
		m.box(patch+Vector3(-.045+.018*j,.009,.051),Vector3(.009,.004,.008),"e9ca93")
	var basket=p+Vector3(-.31,.007,.742)
	round_part(basket,.158,.056,"986034")
	round_part(basket+Vector3.UP*.056,.168,.022,"c09256")
	round_part(basket+Vector3.UP*.078,.149,.003,"684629")
	for j in 4:
		var spool=basket+Vector3(.066*(1 if j%2 else -1),.081,.053*(1 if j<2 else -1))
		round_part(spool,.043,.091,["c3a97b","596579","954537","ddbb77"][j])
		round_part(spool+Vector3.UP*.091,.024,.017,"dbb78a")
	m.beam(basket+Vector3(.066,.16,-.053),patch+Vector3(.03,.019,.05),.004,.004,"ddb67a")
	# Earlier repairs to the bedding.
	for delta in [Vector3(-.33,.012,-.086),Vector3(.29,.012,.81)]:
		m.box(p+delta,Vector3(.163,.011,.141),"75745a")
		for j in 6:m.box(p+delta+Vector3(.068,.007,j*.022-.055),Vector3(.018,.003,.005),"b9a77e")

func stool(p:Vector3):
	plan.get_ref().solid(p+Vector3.UP*.217,Vector3(.37,.434,.35))
	for x in [-1,1]:
		for z in [-1,1]:
			m.box(p+Vector3(.132*x,.19,.113*z),Vector3(.049,.38,.05),"583427")
		m.box(p+Vector3(.132*x,.134,0),Vector3(.035,.037,.28),"905435")
	m.box(p+Vector3.UP*.405,Vector3(.37,.061,.35),"9d6036")

func supper(p:Vector3):
	# A pair of strings of drying peppers on the shelf end.
	for j in 2:
		var hook=p+Vector3(1.10+.152*j,1.288,.676)
		m.box(hook+Vector3(0,0,.079),Vector3(.057,.06,.192),"633920")
		m.box(hook-Vector3.UP*.286,Vector3(.015,.575,.016),"c9ac77")
		for k in 10-3*j:
			var sign_x=1 if k%2 else -1
			var stem=hook+Vector3(.029*sign_x,-.12-.052*k,-.033*sin(k))
			m.box(stem,Vector3(.044,.059,.042),"6c6731")
			m.box(stem+Vector3(.021*sign_x,-.064,0),Vector3(.061,.135,.054),"a23a1d" if k%3 else "cb642b",sign_x*.34)
			m.box(stem+Vector3(.05*sign_x,-.137,0),Vector3(.036,.064,.042),"812b19",sign_x*.52)
	dinner_seats(p)
	var rice=p+Vector3(-.32,0,-.172)
	var empty=p+Vector3(.47,0,.076)
	pots.bowl(rice)
	pots.bowl(empty)
	round_part(rice+Vector3.UP*.076,.078,.014,"e5cf9c")
	for i in 9:
		m.box(rice+Vector3(.052*sin(i),.095,.048*cos(i*2)),Vector3(.026,.013,.019),"f1dfba")
	for i in 2:
		m.beam(rice+Vector3(.109,.113,i*.028),rice+Vector3(-.142,.112,.055+i*.028),.012,.012,"97512b")
		m.beam(empty+Vector3(.16,.012,-.156-i*.04),empty+Vector3(-.097,.012,-.126-i*.024),.012,.012,"ca9154")
		m.box(empty+Vector3(-.046+i*.042,.088,-.093),Vector3(.008,.034,.014),"503529")
	var dish=p+Vector3(.056,0,.042)
	round_part(dish,.159,.033,"50807d")
	round_part(dish+Vector3.UP*.033,.145,.008,"d2bb8c")
	for j in 16:
		m.box(dish+Vector3(.094*sin(j),.059+.012*(j%3),.083*cos(j*4)),Vector3(.062,.034,.033),["627043","b97a38","899344"][j%3],.28*sin(j))
	plan.get_ref().props.jar(p+Vector3(-.511,0,.155),1.04,"536855")
	m.box(p+Vector3(-.162,.006,-.267),Vector3(.21,.011,.195),"867061")
	m.box(p+Vector3(-.162,-.114,-.366),Vector3(.21,.238,.018),"867061")
	for x in [-.24,-.221]:m.box(p+Vector3(x,-.114,-.377),Vector3(.01,.238,.006),"d4b985")

func drawer(p:Vector3,row:int,column:int):
	m.st.set_uv(Vector2(1,0))
	var opened=row==2 and column==1
	var locked=row==1 and column==2
	var front=p+Vector3(0,0,.39 if opened else .21)
	if opened:
		m.box(p+Vector3(0,.163,-.024),Vector3(.375,.318,.35),"392720")
		m.box(front+Vector3(0,.1,-.118),Vector3(.34,.18,.232),"71391d")
		for i in 9:
			m.box(front+Vector3(.123*sin(i),.21,.043*cos(i*3)-.095),Vector3(.07,.045,.034),"9e8557",.3*i)
	else:
		m.box(p+Vector3(0,.162,0),Vector3(.375,.321,.414),"5a3023")
	m.box(front+Vector3.UP*.164,Vector3(.37,.311,.021),"783625")
	for y in [.034,.297]:
		m.box(front+Vector3(0,y,.014),Vector3(.326,.01,.005),"bd8a4c")
	m.st.set_uv(Vector2.ZERO)
	m.box(front+Vector3(0,.215,.012),Vector3(.126,.088,.014),"be5530" if locked else "d8bb83")
	for j in 3:
		m.box(front+Vector3((j-1)*.028,.212,.021),Vector3(.011,.032+.008*j,.006),"533427")
	m.st.set_uv(Vector2(4,0))
	m.box(front+Vector3(0,.119,.039),Vector3(.091,.023,.07),"cb9748")
	m.st.set_uv(Vector2.ZERO)
	if locked:
		for x in [-.028,.028]:m.box(front+Vector3(x,.092,.062),Vector3(.012,.055,.016),"d9ae5d")
		m.box(front+Vector3(0,.05,.061),Vector3(.112,.06,.056),"d6a34c")
		m.box(front+Vector3(0,.054,.091),Vector3(.013,.029,.006),"473425")

func accounts(base:Vector3):
	# Paper-wrapped stock above the cabinet, with cord and a hanging tally.
	var shelf=base+Vector3(.83,1.803,-1.89)
	for j in 4:
		var bundle=shelf+Vector3(-.521+.012*j,.086+.171*j,0) if j<3 else shelf+Vector3(-.021,.086,.023)
		m.box(bundle,Vector3(.445,.171,.372),"b0905d" if j!=1 else "966a45")
		for x in [-.138,.138]:m.box(bundle+Vector3.RIGHT*x,Vector3(.021,.174,.38),"594126")
		m.box(bundle+Vector3(.033,-.023,.194),Vector3(.072,.163,.01),"e7ce90",-.16)
	for j in 2:
		plan.get_ref().props.jar(shelf+Vector3(.351+.283*j,0,0),1.14-.23*j,"384947")
	var p=base+Vector3(.145,.863,.605)
	counting_desk(base,p)
	m.box(p,Vector3(.492,.027,.596),"263c43")
	for side in [-1,1]:
		m.box(p+Vector3(0,.023,.137*side),Vector3(.47,.03,.266),"dbc18f")
		for i in 9:
			m.box(p+Vector3(0,.039,.137*side+.023*(i-4)),Vector3(.427,.002,.003),"a77350")
			for j in 4:
				if side<0 and i<5:continue
				m.box(p+Vector3(.054*j-.14,.041,.137*side+.023*(i-4)),Vector3(.021+.014*sin(i*j),.002,.007),"50362a")
	m.box(p+Vector3(.13,.041,.213),Vector3(.058,.003,.058),"aa3d24")
	m.beam(p+Vector3(-.13,.057,.25),p+Vector3(.227,.057,.046),.018,.018,"76502c")
	var ab=p+Vector3(-.087,.014,-.427)
	for x in [-.094,.028,.094]:m.box(ab+Vector3.RIGHT*x,Vector3(.017,.028,.337),"572e20")
	for z in [-.163,.163]:m.box(ab+Vector3.BACK*z,Vector3(.197,.028,.018),"572e20")
	for i in 9:
		var v=ab+Vector3(0,.006,(i-4)*.033)
		m.box(v,Vector3(.18,.01,.008),"cb9657")
		for j in 5:
			var x=.062 if j==4 else -.073+j*.021+(.019 if j>=i%4 else 0.)
			m.box(v+Vector3.RIGHT*x,Vector3(.016,.023,.027),"b16a32")
	for j in 3:
		var parcel=base+Vector3(-.12,.616+.125*j,-.703+.037*j)
		m.box(parcel,Vector3(.38,.122,.304),"b4955c")
		m.box(parcel,Vector3(.039,.125,.309),"80412a")
		m.box(parcel,Vector3(.383,.129,.016),"543d29")
	plan.get_ref().props.jar(base+Vector3(.168,.553,-.359),1.26,"446761")

func washstand(at:Vector3):
	# Salvaged planks do double duty as a washstand and linen shelf.
	plan.get_ref().solid(at+Vector3.UP*.277,Vector3(.57,.554,1.37))
	m.st.set_uv(Vector2(1,0))
	for s in [-1,1]:
		for t in [-1,1]:
			m.box(at+Vector3(s*.211,.244,t*.54),Vector3(.069,.488,.075),"564135")
		m.box(at+Vector3(s*.14,.518,0),Vector3(.276,.072,1.37),"705543" if s>0 else "886346")
	m.box(at+Vector3(0,.154,0),Vector3(.49,.036,1.17),"604634")
	m.st.set_uv(Vector2.ZERO)
	for j in 3:
		m.box(at+Vector3(.017*j,.217+j*.086,.24),Vector3(.462,.086,.482-.022*j),["947051","6f4440","9c8767"][j])
	var basin=at+Vector3(0,.554,-.248)
	for j in 14:
		var u=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/14.)
		var c=basin+u*.211+Vector3.UP*.105
		var v=u.rotated(Vector3.UP,PI*.5)*.047
		m.beam(c-v,c+v,.033,.211,"91603d" if j%2 else "785335")
	for y in [.036,.166]:round_part(basin+Vector3.UP*y,.246,.019,"423934")
	round_part(basin+Vector3.UP*.14,.202,.045,"626f69")
	var towel=at+Vector3(.132,.568,.42)
	m.box(towel,Vector3(.31,.028,.271),"c7ad8c")
	m.box(towel+Vector3(.154,-.18,0),Vector3(.026,.381,.271),"b8a180")
	for y in [-.338,-.302]:m.box(towel+Vector3(.17,y,0),Vector3(.008,.018,.272),"65504a")
	var comb=at+Vector3(.096,.558,.105)
	m.box(comb,Vector3(.207,.019,.038),"492c1c")
	for j in 14:m.box(comb+Vector3((j-6.5)*.014,0,.044),Vector3(.009,.015,.068),"693e26")
	finish.rub(at+Vector3(.235,.554,-.09),Vector3.BACK*.797,Vector3.LEFT*.089,"c19065")
	finish.rub(at+Vector3(.71,0,.22),Vector3.BACK*.88,Vector3.LEFT*.415,"78543d",17)

func dinner_seats(p:Vector3):
	m.st.set_uv(Vector2(1,0))
	var seat=p+Vector3(-.187,-.75,-.587)
	plan.get_ref().solid(seat+Vector3.UP*.215,Vector3(.81,.43,.277))
	for s in [-1,1]:
		m.box(seat+Vector3(s*.322,.184,0),Vector3(.073,.37,.223),"643d29")
	m.box(seat+Vector3.UP*.165,Vector3(.717,.064,.06),"704531")
	m.box(seat+Vector3.UP*.4,Vector3(.81,.06,.277),"956039")
	finish.rub(seat+Vector3.UP*.43,Vector3.RIGHT*.9,Vector3.BACK*.213,"a57043",16)
	var pulled=p+Vector3(.997,-.75,-.062)
	stool(pulled)
	finish.rub(pulled+Vector3.UP*.4355,Vector3.RIGHT*.37,Vector3.BACK*.29,"ae7241")
	for s in [-1,1]:
		finish.rub(pulled+Vector3(-.09,.002,s*.113),Vector3.RIGHT*.44,Vector3.BACK*.05,"875e40",6)
	finish.rub(p+Vector3(.27,0,-.337),Vector3.RIGHT*.83,Vector3.BACK*.039,"ad7d54")
	finish.rub(p+Vector3(.685,-.036,.025),Vector3.FORWARD*.69,Vector3.UP*.065,"b48558")
	finish.ring(p+Vector3(-.397,0,.224),.091,"573521")
	finish.ring(p+Vector3(.371,0,.204),.069,"5e3b28")
	# The cook's apron hangs from a peg beside the bowls.
	m.st.set_uv(Vector2.ZERO)
	var peg=p+Vector3(-.181,1.144,.705)
	m.box(peg+Vector3(0,0,.124),Vector3(.055,.057,.275),"60371f")
	for side in [-1,1]:
		m.beam(peg,peg+Vector3(side*.145,-.259,-.031),.023,.021,"92856a")
	for i in 7:
		var panel=peg+Vector3((i-3)*.057,-.598,-.035-.017*(i%2))
		m.box(panel,Vector3(.063,.698+.025*cos(i),.022),"445956" if i%2 else "4b6460")
		for y in [-.272,.243]:m.box(panel+Vector3(0,y,-.014),Vector3(.064,.021,.008),"bd9d6e")

func counting_desk(base:Vector3,p:Vector3):
	var top=p-Vector3.UP*.014
	m.st.set_uv(Vector2(1,0))
	var frame="46221d"
	var gold="bd9050"
	m.box(top-Vector3.UP*.029,Vector3(1.05,.058,1.31),frame)
	plan.get_ref().solid(top-Vector3.UP*.029,Vector3(1.05,.058,1.31))
	for s in [-1,1]:
		m.box(top+Vector3(s*.488,.002,0),Vector3(.014,.005,1.26),gold)
		m.box(top+Vector3(0,.002,s*.61),Vector3(.966,.005,.014),gold)
		for t in [-1,1]:
			m.box(top+Vector3(s*.492,-.025,t*.612),Vector3(.078,.061,.098),gold)
	# Carved front over the old storage chest, with an inset writing surface.
	m.box(top+Vector3(.471,-.213,0),Vector3(.078,.32,1.19),frame)
	for j in [-1,0,1]:
		var handle=top+Vector3(.521,-.219,j*.38)
		m.box(handle,Vector3(.026,.256,.348),"753d2a")
		m.box(handle+Vector3.RIGHT*.023,Vector3(.032,.075,.081),gold)
		finish.rub(handle+Vector3(.013,-.048,0),Vector3.FORWARD*.236,Vector3.UP*.056,"995b36",6)
	finish.rub(top+Vector3(.416,0,.081),Vector3.BACK*.791,Vector3.LEFT*.083,"845038")
	# A carved seal, inkstone and a celadon tea cup within reach of the ledger.
	m.st.set_uv(Vector2.ZERO)
	var ink=top+Vector3(-.351,.016,.223)
	m.box(ink,Vector3(.145,.032,.226),"302b2a")
	round_part(ink+Vector3.UP*.016,.061,.006,"17171b")
	var seal=top+Vector3(-.36,.036,-.062)
	m.box(seal,Vector3(.092,.072,.092),"994527")
	round_part(seal+Vector3.UP*.036,.031,.055,gold)
	var tea=top+Vector3(.232,0,-.433)
	round_part(tea,.108,.021,"84a396")
	round_part(tea+Vector3.UP*.021,.071,.113,"b3c6ab")
	round_part(tea+Vector3.UP*.134,.062,.003,"77482b")
	finish.ring(top+Vector3(.353,0,-.31),.072,"311716")
	finish.weave(base+Vector3(1.16,0,.08),Vector2(.867,2.267),true)
	# Padded seat pulled towards the supply end, away from the doorway.
	var stool_at=base+Vector3(1.158,0,-.112)
	plan.get_ref().solid(stool_at+Vector3.UP*.232,Vector3(.444,.464,.444))
	for j in 4:
		var leg=stool_at+Vector3.RIGHT.rotated(Vector3.UP,PI*.5*j+.785)*.166
		m.box(leg+Vector3.UP*.195,Vector3(.067,.39,.067),frame)
		m.box(leg+Vector3.UP*.037,Vector3(.079,.052,.079),gold)
		m.beam(leg+Vector3.UP*.164,stool_at+Vector3.UP*.164,.034,.052,frame)
	round_part(stool_at+Vector3.UP*.36,.239,.062,frame)
	round_part(stool_at+Vector3.UP*.422,.23,.011,gold)
	round_part(stool_at+Vector3.UP*.433,.219,.046,"72493d")
	round_part(stool_at+Vector3.UP*.479,.193,.009,"855545")
	finish.ring(stool_at+Vector3.UP*.488,.17,"bd8d54")
	# A narrow fretwork panel at the back edge, against the side window.
	var sill=top+Vector3(-.479,.006,0)
	for z in [-.574,0,.574]:
		m.box(sill+Vector3(0,.377,z),Vector3(.053,.754,.048),frame)
	for y in [.026,.56,.744]:
		m.box(sill+Vector3(0,y,0),Vector3(.046,.043,1.21),frame)
	for j in [-1,1]:
		var c=sill+Vector3(0,.289,j*.288)
		for k in 4:
			var u=Vector3.UP.rotated(Vector3.RIGHT,k*PI*.5)
			m.beam(c+u*.246,c+u.rotated(Vector3.RIGHT,PI*.5)*.246,.034,.034,"845033")
		for i in 6:
			m.box(c+Vector3(0,.362,(i-2.5)*.088),Vector3(.028,.166,.026),"845033")
		for bar in [-1,1]:m.box(c+Vector3(0,0,.04*bar),Vector3(.024,.403,.018),frame)
		m.box(c,Vector3(.032,.107,.107),gold)
		m.box(c+Vector3.RIGHT*.018,Vector3(.01,.073,.073),frame)
