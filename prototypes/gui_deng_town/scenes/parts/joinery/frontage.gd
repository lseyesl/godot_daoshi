extends RefCounted
## Local frame at front wall on foundation datum. -Z faces the lane.
const Timber=preload("timber.gd")
enum Type { HOME, GALLERY, SHOP, DYE, SEALED }
var frame:Transform3D
var width:float
var id:int
var wear:int
var kind:int
var kit=Timber.new()
var reach=.32

func _init(transform,span,lot,grade,tall,special):
	frame=transform
	width=span
	id=lot
	wear=grade
	kind=Type.HOME
	if special:return
	if tall:kind=Type.GALLERY
	elif id==4:kind=Type.DYE
	elif id==3 or wear==3:kind=Type.SEALED
	elif id in [6,8,11,14,18,23,26,32,36,43]:kind=Type.SHOP

func footprint(depth):
	var poly=PackedVector2Array()
	for corner in [Vector2(-1,0),Vector2(1,0),Vector2(1,1),Vector2(-1,1)]:
		var p=frame*Vector3(corner.x*width*.5,0,-depth*corner.y)
		poly.append(Vector2(p.x,p.z))
	return poly

func reserve(plots,index,taken):
	if kind==Type.HOME:return
	for depth in [.86,.61]:
		var area=footprint(depth+.04)
		var clear=true
		for i in plots.size():
			if i!=index and not Geometry2D.intersect_polygons(area,plots[i]).is_empty():
				clear=false
				break
		for other in taken:
			if not Geometry2D.intersect_polygons(area,other).is_empty():clear=false
		if clear:
			reach=depth
			taken.append(area)
			return

func architecture():
	if kind==Type.GALLERY:
		var half=width*.46
		var edge=reach-.065
		kit.box(Vector3(0,3.03,-reach*.5),Vector3(half*2+.09,.124,reach),"513627")
		kit.box(Vector3(0,3.81,-edge),Vector3(half*2+.09,.082,.096),"773f29")
		for s in [-1,1]:
			kit.box(Vector3(half*s,3.81,-edge*.5),Vector3(.092,.083,edge),"573626")
			kit.box(Vector3(half*s,4.34,-edge),Vector3(.103,2.71,.103),"532e21")
			kit.beam(Vector3(half*s,5.49,-edge),Vector3(half*s,5.94,-.03),.09,.114,"704532")
		for j in ceili(width/.21):
			var step=width/ceili(width/.21)
			var x=-width*.5+step*(j+.5)
			var a=Vector3(x,5.947,-.04)
			var b=Vector3(x,5.716,-reach)
			kit.beam(a,b,step+.001,.078,"383c3f")
			kit.beam(a+Vector3.UP*.055,b+Vector3.UP*.055,.051,.042,"505554")
		kit.box(Vector3(0,5.64,-edge),Vector3(width,.115,.108),"462f20")
		var bays=ceili(width/1.1)
		for i in bays+1:
			var x=lerpf(-half,half,float(i)/bays)
			kit.box(Vector3(x,3.47,-edge),Vector3(.11,.88,.115),"5d3326")
			kit.beam(Vector3(x,2.62,0),Vector3(x,2.98,-edge),.089,.109,"482d21")
			if i==bays:continue
			var step=half*2/bays
			kit.box(Vector3(x+step*.5,3.22,-edge),Vector3(step,.065,.085),"694434")
			for j in range(1,5):
				if wear>=2 and (id+i+j)%6==0:continue
				kit.box(Vector3(x+j*step*.2,3.49,-edge),Vector3(.044,.59,.048),"583625")
	elif kind!=Type.HOME:
		var span=width-.22
		var n=ceili(span/.213)
		var dx=span/n
		for j in n:
			var x=(j-.5*(n-1))*dx
			var a=Vector3(x,2.94,-.06)
			var b=Vector3(x,2.61,-reach)
			kit.beam(a,b,dx+.002,.073,"3e4241" if j%3 else "494846")
			if wear<2 or (j+id)%5:
				kit.beam(a+Vector3.UP*.053,b+Vector3.UP*.053,.048,.054,"535556")
		kit.box(Vector3(0,2.519,-reach+.045),Vector3(span+.082,.119,.114),"472d22")
		for s in [-1,1]:
			var x=(span*.5-.076)*s
			kit.beam(Vector3(x,2.18,0),Vector3(x,2.52,-reach+.06),.097,.108,"66432d")
			kit.box(Vector3(x,2.42,-.088),Vector3(.13,.7,.146),"5d3422")

const Profile=preload("res://scripts/street_profile.gd")
var drain_runs=0
var shards=0
var steps=0
var entrance=0.
var bay=0.

func floor_at(x,z,land,paving):
	var p=frame*Vector3(x,0,z)
	var flat=Vector2(p.x,p.z)
	var y=Profile.ground(flat,land)
	var lane=paving.sample(flat)
	return Vector2(maxf(y,lane.w)-frame.origin.y,float(is_finite(lane.w)))

func footing(land,paving,special,street):
	var rng=RandomNumberGenerator.new()
	rng.seed=7301+id
	# Shallow dressed stone blocks only occupy the inset of the facade.
	var n=ceili(width/.49)
	var dx=width/n
	for i in n:
		var x=-width*.5+dx*(i+.5)
		var sample=floor_at(x,-.225,land,paving)
		if absf(x-entrance)<.86+dx*.5:continue
		street.stamp(street.foundation,frame.translated_local(Vector3(x,.195,-.048)).scaled_local(Vector3(dx-.009,.21,.188)))
		kit.box(Vector3(x,.317,-.069),Vector3(dx-.004,.065,.187),"807661")
		if sample.y or sample.x<-.7 or sample.x>.16:continue
		var left=x-dx*.49
		var right=x+dx*.49
		var a=floor_at(left,-.244,land,paving)
		var b=floor_at(right,-.244,land,paving)
		if a.y or b.y or absf(a.x-b.x)>.19:continue
		# Soil apron, cobbled sides and recessed dark runnel.
		for strip in [[-.156,.165,.118,"574632"],[-.205,.054,.157,"525343"],[-.261,.082,.108,"333932"],[-.323,.048,.145,"67665b"]]:
			var shift=strip[2]*.5-.082
			kit.beam(Vector3(left,a.x+shift,strip[0]),Vector3(right,b.x+shift,strip[0]),strip[1],strip[2],strip[3])
		drain_runs+=1
		if wear>0 and i%2==id%2:
			for j in 3:
				var px=x+rng.randf_range(-.144,.144)
				var z=rng.randf_range(-.46,-.392)
				var spot=floor_at(px,z,land,paving)
				if spot.y or absf(spot.x-sample.x)>.083:continue
				var pt=Vector3(px,spot.x+.009,z)
				var axis=Vector3.RIGHT.rotated(Vector3.UP,rng.randf_range(-1.,1.))
				kit.beam(pt-axis*.066,pt+axis*.066,.087,.041,"3c4142")
				kit.beam(pt-axis*.06+Vector3.UP*.02,pt+axis*.06+Vector3.UP*.02,.031,.027,"535956")
				shards+=1
	if special:return
	# A threshold stone closes the gap at raised doors. Do not extend over paving.
	var floor0=floor_at(entrance,-.33,land,paving)
	if floor0.y or floor0.x>.055 or floor0.x<-.88:return
	var drop=.12-floor0.x
	var count=clampi(ceili(drop/.17),1,3)
	for j in count:
		var z=-.23-j*.193
		var l=floor_at(entrance-.73,z-.09,land,paving)
		var r=floor_at(entrance+.73,z-.09,land,paving)
		if l.y or r.y:break
		var top=.116-drop*j/count
		var bottom=minf(l.x,r.x)-.09
		if bottom>=top:break
		kit.box(Vector3(entrance,(top+bottom)*.5,z),Vector3(1.54,top-bottom,.215),"625f55")
		kit.box(Vector3(entrance,top,z-.014),Vector3(1.563,.032,.211),"817967")
		steps+=1
		street.collider(frame*Vector3(entrance,(top+bottom)*.5,z),Vector3(1.54,top-bottom+.032,.215),frame.basis.get_euler().y)

var traces=[]
func remnants():
	if kind==Type.SEALED:
		# Paste a pair of faded notices directly on the outer plank faces.
		for s in [-1,1]:
			var a=.16*s
			var p=Vector3(entrance,(.57 if s==1 else 1.76)+.12,-.248)
			var rot=Basis(Vector3.BACK,a)
			kit.box(p,Vector3(.756,.096,.006),"c5ad7c",a)
			kit.box(p+rot*Vector3(.22*s,0,-.005),Vector3(.058,.064,.008),"943b26",a)
			# Square vermilion borders and the two components of 封.
			for end in [-1,1]:
				kit.box(p+rot*Vector3(.22*s+.032*end,0,-.009),Vector3(.005,.072,.004),"812e24",a)
			for row in [[-.019,.026,.034,.005],[-.019,.011,.034,.005],[-.019,.019,.005,.029],[-.019,-.006,.034,.005],[-.019,-.025,.034,.005],[-.019,-.014,.005,.031],[.019,.014,.036,.005],[.026,0,.005,.064],[.01,-.002,.006,.008],[.02,-.029,.016,.005]]:
				kit.box(p+rot*Vector3(row[0],row[1],-.008),Vector3(row[2],row[3],.004),"422e22",a)
		traces.append("seal")
	if kind in [Type.SHOP,Type.DYE,Type.GALLERY] and bay<0:
		var shelf=Vector3(bay,.687,-.218)
		kit.box(shelf,Vector3(1.344,.078,.424),"694633")
		for s in [-1,1]:
			kit.beam(shelf+Vector3(s*.457,-.29,.176),shelf+Vector3(s*.457,-.062,-.139),.064,.071,"473224")
		jar(shelf+Vector3(-.38,.039,-.067),.96,"704432")
		jar(shelf+Vector3(-.094,.039,-.064),.61,"4e5a53")
		if kind==Type.DYE:
			rag(kit,shelf+Vector3(.29,.062,-.234),.37,.559,true)
		else:
			for j in 3:
				kit.box(shelf+Vector3(.34,.07+j*.051,-.038),Vector3(.346,.046,.244),["70634a","63513d","887653"][j])
			kit.box(shelf+Vector3(.34,.135,-.04),Vector3(.039,.196,.26),"352d26")
		traces.append("shelf")
	if kind in [Type.DYE,Type.SHOP] and reach>.55:
		var rail=Vector3(0,2.45,-reach+.092)
		kit.box(rail,Vector3(width-.31,.052,.05),"835c38")
		for j in 5:
			var x=width*(.26-j*.126)
			if j==1 or j==4 and wear>1:continue
			rag(kit,rail+Vector3(x,.026,-.032),width*.119,.378+.12*sin(id+j*3.7),kind==Type.DYE)
		traces.append("valance")

func jar(origin,scale,tint):
	# Octagonal earthenware with a hollow rolled rim.
	var rings=[Vector2(.088,0),Vector2(.129,.17),Vector2(.121,.235),Vector2(.072,.282),Vector2(.083,.308),Vector2(.056,.308),Vector2(.045,.248)]
	for j in 8:
		var radial=func(i,ring):
			return origin+(Vector3.UP*ring.y+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)*ring.x)*scale
		for k in rings.size()-1:
			var a=rings[k]
			var b=rings[k+1]
			kit.quad(radial.call(j,a),radial.call(j,b),radial.call(j+1,b),radial.call(j+1,a),tint if k<4 else "483224")
	kit.box(origin+Vector3.UP*.25*scale,Vector3(.09,.018,.09)*scale,"251f1a")

static func rag(m,at,w,h,indigo):
	# Uneven pleats and a broken hem, with a faded woven stripe.
	var body=["35445a","46576a","344255"] if indigo else ["794031","8d4936","663428"]
	for j in 7:
		var strip=w/7
		var x=-w*.5+j*strip
		var end=h*(.88+.087*sin(j*4.))*(.61 if j==5 else 1.)
		var prev=0.
		for y in ([end] if end<=.67*h else [.62*h,.67*h,end]):
			var point=func(i,v):
				return at+Vector3(x+i*strip,-v,-.024*((j+i)%2)-.061*v)
			var color="b49d73" if prev==.62*h else body[j%3]
			m.quad(point.call(0,y),point.call(1,y),point.call(1,prev),point.call(0,prev),color)
			prev=y
