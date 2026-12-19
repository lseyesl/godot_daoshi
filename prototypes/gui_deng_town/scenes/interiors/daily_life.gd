@tool
extends RefCounted
## Fixed tableaux, in local metres. Only borrow the room builder during furnishing.
const SAMPLES={21:["cradle","mend"],19:["meal","supper"],25:["herbs","ledger"]}
var profile:=""
var m
var pots
var plan:WeakRef

func _init(lot:int,kind:String,builder):
	if SAMPLES.has(lot) and SAMPLES[lot][0]==kind:
		profile=SAMPLES[lot][1]
	m=builder.mesh
	pots=builder.ceramics
	plan=weakref(builder)

func round_part(p:Vector3,r:float,h:float,c:String):
	pots.origin=p
	pots.drum(0.,r,h,c)

func mending(p:Vector3):
	# The window is at -X. The hem falls over the edge facing the stairs.
	# A slack line tied between the two far canopy posts.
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
		var hook=p+Vector3(.57+.152*j,1.288,.676)
		m.box(hook+Vector3(0,0,.079),Vector3(.057,.06,.192),"633920")
		m.box(hook-Vector3.UP*.286,Vector3(.015,.575,.016),"c9ac77")
		for k in 10-3*j:
			var sign_x=1 if k%2 else -1
			var stem=hook+Vector3(.029*sign_x,-.12-.052*k,-.033*sin(k))
			m.box(stem,Vector3(.044,.059,.042),"6c6731")
			m.box(stem+Vector3(.021*sign_x,-.064,0),Vector3(.061,.135,.054),"a23a1d" if k%3 else "cb642b",sign_x*.34)
			m.box(stem+Vector3(.05*sign_x,-.137,0),Vector3(.036,.064,.042),"812b19",sign_x*.52)
	stool(p+Vector3(-.319,-.75,-.584))
	stool(p+Vector3(.792,-.75,.093))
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
	m.box(front+Vector3(0,.215,.012),Vector3(.126,.088,.014),"be5530" if locked else "d8bb83")
	for j in 3:
		m.box(front+Vector3((j-1)*.028,.212,.021),Vector3(.011,.032+.008*j,.006),"533427")
	m.box(front+Vector3(0,.119,.039),Vector3(.091,.023,.07),"cb9748")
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
	var p=base+Vector3(.059,.792,.605)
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
