@tool
extends RefCounted
## Plan first. Only emit geometry after the complete furniture group fits.
const SETTINGS=preload("residents.gd").LAYOUT_SETTINGS
const PILOTS={43:"单间混居",36:"前堂后寝",18:"左右分间",4:"前店后宅",23:"偏厅",35:"环绕",29:"下店上宅",41:"下居上储"}
const PUBLIC=[7,15,31,42]
const CRAFT=["paper","dye","silk"]
const COOK=["meal","mill","herbs","net","watch"]
const FAMILIES=[10,14,27,36,40]
var items:Array[Dictionary]=[]
var style:String
var locked:Dictionary
var half:float
var depth:float
var entry:float
var tall:bool
var lot:int
var trade:String
var habit:String
var means:int

func choose(h,kind:String,routine:String,grade:int)->bool:
	items.clear()
	style="原版"
	lot=h.lot
	half=h.width*.5
	depth=h.depth
	entry=h.entry
	tall=h.get("loft")!=null
	trade=kind
	habit=routine
	means=grade
	var settings=SETTINGS
	locked=settings.locks.get(lot,{})
	var forced=settings.styles.get(lot,"")
	if forced=="原版":return false
	var choices=[forced] if forced else [preferred(h)]
	if not forced and not tall and choices[0]!="单间混居":choices.append("单间混居")
	for candidate in choices:
		items.clear()
		style=candidate
		if arrange(h) and valid():return true
	items.clear()
	style="原版"
	return false

func preferred(h)->String:
	if tall:return "下店上宅" if h.loft.has_bed(lot) else "下居上储"
	if lot in [16,32]:return "前店后宅"
	if lot in [40,22,24]:return "前堂后寝"
	if half>2.86:return "环绕" if trade=="net" else "左右分间"
	if lot in [10,46] or depth<3.75:return "单间混居"
	if lot in FAMILIES and half>=2.32 and depth>=4.6:return "前堂后寝"
	if trade in CRAFT and (habit!="fold" or means==2):return "前店后宅"
	if trade=="herbs" and depth>4.:return "前店后宅"
	if habit=="fold" or depth<4.2:return "单间混居"
	return "偏厅"

func add(key:String,type:String,x:float,z:float,w:float,d:float):
	var center=locked.get(key,Vector2(x,z))
	if not center is Vector2:center=Vector2.INF
	var size=Vector2(w,d)
	items.append({"key":key,"type":type,"rect":Rect2(center-size*.5,size)})

func arrange(h)->bool:
	var side=-1. if entry<-.1 else 1.
	var span=half+absf(entry)-1.12
	var width=minf(span,1.58 if means>0 else 1.32)
	if style=="前店后宅" and depth>=4.5:width=minf(width,half-1.065)
	var x=side*(-half+.33+width*.5)
	var offset=.08 if habit=="working" and absf(entry)>.5 else 0.
	var job="stove" if trade in COOK else "rack"
	if trade in CRAFT and width>=1.2:job="work"
	var loft_type=style in ["下店上宅","下居上储"]
	if tall!=loft_type or (lot==10 and style!="单间混居"):return false
	if tall and h.loft.has_bed(lot)!=(style=="下店上宅"):return false
	if lot in PUBLIC and style not in ["单间混居","偏厅","左右分间"]:return false
	match style:
		"单间混居":
			if trade=="cradle" and span>=1.86:
				add("main","bed",side*(-half+1.24),.79,1.86,.86)
			elif depth<3.4:
				add("main","daybed",x,.649,width,.65)
			else:
				add("main",job,x+side*offset,.77,width,.84 if job=="stove" else .56)
				if depth>=4.38 and habit=="fold":
					add("seat","seat",x+side*.21,1.48,.37,.35)
		"前堂后寝","前店后宅":
			if style=="前堂后寝":
				if depth<4.6 or half<2.32:return false
				add("main","low",x,.665,width,.54)
				add("bed","bed",-half+2.055,depth-.769,1.86,.86)
				add("veil","veil",-.755,depth-1.873,.77,.12)
			else:
				if span<1.28 or depth<3.98:return false
				add("main",job,x,.76,width,.84 if job=="stove" else .56)
				if depth>=4.5 and absf(entry)>.82:
					# Return counter faces into the hall. Keep the workbench accessible.
					add("counter","turn",side*(-half+width+.581),1.064,.408,.644)
					add("return","slats",side*(-half+width+.47),.505,.12,.386)
				else:
					add("counter","counter",x,1.462,width-.31,.42)
					add("return","slats",side*(-half+width+.47),.793,.12,.94)
				if depth>4.5 and half>2.28:
					add("bed","bed",-half+2.055,depth-.769,1.86,.86)
		"左右分间":
			if half<2.86 or depth<4.6:return false
			add("main",job,x,.76,width,.84 if job=="stove" else .56)
			add("left","slats",-.964,.805,.12,.99)
			add("right","solid",1.43,1.307,.12,1.98)
			if lot in PUBLIC:add("store","rack",half-.83,.689,.94,.52)
			else:add("bed","cross_bed",half-.889,1.335,.86,1.86)
			if habit=="fold":add("seat","seat",-1.591,1.391,.36,.34)
		"偏厅":
			if span<1.75:return false
			add("main",job,x,.755,width,.84 if job=="stove" else .56)
			var split=side*(-half+width+.52)
			var short=job=="rack" and habit=="working"
			add("return","solid",split,.785 if short else .95,.12,.94 if short else 1.27)
			if short:add("wing","low",split-side*.416,1.259,.656,.342)
			else:add("wing","low",split-side*.416,1.506,.656,.48)
			if habit=="stock" and depth>4.55:
				add("bin","bin",side*(-half+.55),1.534,.425,.419)
		"环绕":
			if half<2.95 or depth<4.8:return false
			add("main",job,x,.767,width,.84 if job=="stove" else .56)
			add("island","island",1.53,1.706,.36,1.44)
			add("store","low",-half+.65,1.496,.621,.494)
		"下店上宅","下居上储":
			width=minf(span-.26,1.46)
			x=-half+.34+width*.5
			add("main",job,x,.754,width,.84 if job=="stove" else .56)
			if style=="下店上宅":
				add("counter","counter",x+.12,2.146 if trade in CRAFT else 1.422,width-.18,.396)
				add("side","slats",-half+width+.47,.718,.12,.79)
			else:
				# Keep a clear diagonal between the window and the exit in lot 33.
				var tucked=lot==33 and habit=="stock"
				var length=1.06 if tucked else 1.34
				add("side","solid",-half+width+.50,.329+length*.5,.12,length)
				if habit=="working":add("table","tea",-half+.61,1.673,.594,.53)
				else:
					add("table","tea",x-.04,1.62 if tucked else 1.79,.81,.53)
					if habit=="stock":add("seat","seat",x-.64 if tucked else x+.61,1.62 if tucked else 1.945,.333,.34)
		_:return false
	return true

# Keep a capsule corridor between the door, central aisle, lamp and both interaction slots.
func valid()->bool:
	var inside=Rect2(-half+.237,.23,2.*half-.474,depth-.46)
	var blocked=[Rect2(entry-.777,0,1.554,1.025),
		Rect2(-half+.23,depth-1.19,.832,1.),Rect2(half-1.2,depth-1.25,.90,1.1)]
	if tall:blocked.append(Rect2(half-1.5,1.4,1.5,depth-1.4))
	var mid=Vector2(0,depth*.5)
	var entry_at=Vector2(entry,1.32)
	var paths=[[Vector2(entry,.58),entry_at],[entry_at,mid],
		[mid,Vector2(-half+.86,mid.y)],[Vector2(-half+.86,mid.y),Vector2(-half+.86,depth-1.563)],
		[mid,Vector2(half-1.55,depth-1.56)]]
	if tall:paths.append([Vector2(entry,1.),Vector2(half-.82,1.)])
	if lot==33:paths.append([Vector2(-half+.88,mid.y-.39),entry_at])
	if lot==10:paths.append([Vector2(half-1.38,depth-1.55),Vector2(-half+1.13,depth-1.55)])
	if locked:
		# A manual placement must not occupy the window, evidence approach or landing.
		paths.append([mid,Vector2(half-1.57,depth-.86)])
		paths.append([Vector2(-half+.88,depth*.5-.39),mid])
	var keys=[]
	for item in items:
		var rect:Rect2=item.rect
		if not rect.is_finite() or not inside.encloses(rect):return false
		for other in blocked:
			if rect.intersects(other):return false
		var box=AABB(Vector3(rect.position.x,0,rect.position.y),Vector3(rect.size.x,1,rect.size.y)).grow(.333)
		for path in paths:
			if box.intersects_segment(Vector3(path[0].x,0,path[0].y),Vector3(path[1].x,0,path[1].y))!=null:return false
		blocked.append(rect.grow(.012))
		keys.append(item.key)
	for key in locked:
		if not key in keys:return false
	return true

# Keep scripted interactions, authored placements and rear sleeping bays intact.
# Reserve the window cross-aisle and the walk down the middle to both tables.
func group_furniture(room):
	if locked or lot in PUBLIC or lot in [5,9,10,11,12,22] or depth<3.55:return
	if items.any(func(i):return i.key=="bed" and i.type=="bed"):return
	var wide=half>=2.86
	var inset=wide or tall or habit=="working"
	# A wall desk needs a second standing position past the sash.
	var reach=minf(depth*.5-.91,1.56) if inset else minf(depth*.5-1.12,1.32)
	if reach<.71:return
	if tall:reach={"stock":1.46,"working":1.96,"fold":1.68}.get(habit,1.68)
	var x=-.89 if inset else -half+.65
	if tall and habit=="fold":x=-half+.7
	if wide and trade=="silk":x=-1.09
	var desk=Vector2(x,depth-reach)
	var study=Rect2(desk-Vector2(.385,.455),Vector2(.77,.91))
	if study.position.x< -half+.23 or study.end.x>-.39:return
	for item in items:
		if study.grow(.04).intersects(item.rect):return
	var start=items.size()
	var trace=room.trace
	# Leave the stair landing and the narrow passage around the fishing screen free.
	var pull=.69 if habit=="working" else (.48 if habit=="stock" else .61)
	if not tall and style!="环绕" and depth>=4.1:
		var at=Vector2(half-.76,depth-.81-pull)
		var evidence=Rect2(at-Vector2(.415,.41),Vector2(.83,.82))
		if evidence.position.y>depth*.5+.12 and not items.any(func(i):return evidence.grow(.15).intersects(i.rect)):
			trace.z=at.y
	var width=minf(1.68,half-.74)
	var storage="supplies" if habit=="stock" else ("linen" if trade in CRAFT or trade=="cradle" else "supper")
	if inset and reach>=1.38:
		add("back",storage,-half+.32+width*.5,depth-.535,width,.52)
		if tall and habit=="fold":
			add("bench","seat",x+.676,desk.y+.14,.36,.35)
		elif trade=="mill" and habit=="stock" and half>=2.37:
			add("grain","bin",-half+.655,desk.y,.425,.419)
		elif wide or tall and half>=2.37:
			add("bench","tea" if trade in COOK else "low",-half+.655,desk.y,.66,.62)
		if wide:add("perch","seat",x-.628,desk.y+.07,.35,.34)
	elif not inset and half>=2.18:
		add("companion",storage,-half+1.51,depth-.649,.81,.61)
	elif not inset and depth>=3.85:
		add("perch","seat",x+.647,desk.y+.08,.37,.35)

	var taken=[study,Rect2(trace.x-.415,trace.z-.41,.83,.82)]
	for i in items.size():
		var area:Rect2=items[i].rect
		if i>=start and (area.end.x>-.367 or area.position.y<depth*.5+.345 or area.position.x< -half+.23):
			items.resize(start)
			return
		for other in taken:
			if area.grow(.012).intersects(other):
				items.resize(start)
				return
		taken.append(area)
	room.desk=Vector3(x,room.desk.y,desk.y)
	room.trace=trace
