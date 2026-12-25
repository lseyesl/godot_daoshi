@tool
extends RefCounted
## Emit only approved placements. All contacts belong to the streamed room.
const WOOD="4b2b20"
var plan
var m

func furnish(builder,layout):
	plan=builder
	m=plan.mesh
	for item in layout.items:
		var center=item.rect.get_center()
		var p=Vector3(center.x,.184,center.y)
		var w:float=item.rect.size.x
		var d:float=item.rect.size.y
		match item.type:
			"bed","cross_bed":
				zone("卧室")
				plan.cot(p,item.type=="cross_bed")
			"work":
				zone("作坊")
				plan.workbench(p,w)
			"stove":
				zone("厨房")
				plan.stove(p,w)
			"rack":
				zone("供具间" if layout.lot in layout.PUBLIC else "储藏间")
				plan.rack(p,w,layout.depth>=4. and plan.details.habit!="fold")
			"slats","solid":
				plan.screen(p-Vector3.BACK*d*.5,Vector3.BACK,d,item.type=="solid")
			"veil":
				# The fabric stops inside its posts. The open side is the doorway.
				plan.screen(p-Vector3.RIGHT*w*.5,Vector3.RIGHT,w,false)
				plan.details.goods.drape(p+Vector3(0,2.1,-.061),Vector3.FORWARD,w-.06,0.,1.514,plan.tint,plan.details.trim)
			"supplies","linen","supper":companion(item.type,p,w,d,layout.means)
			"island":island(p,w,d)
			"daybed":
				zone("卧室")
				zone("作坊")
				if plan.storage:
					plan.solid(p+Vector3.UP*.2075,Vector3(w,.415,d))
					plan.storage.chest(p,w,d,.415)
				else:casework(p,w,d,.415)
				m.box(p+Vector3(-w*.11,.463,0),Vector3(w*.68,.092,d-.061),plan.tint)
				for i in 2:m.box(p+Vector3(-w*.33,.519,.003+i*.046),Vector3(.23,.022,.021),plan.details.trim)
				plan.details.goods.bundle(p+Vector3(w*.35,.421,0),.234,.135,.362,.07,"c49564")
				plan.details.goods.drape(p+Vector3(-w*.19,.512,d*.5),Vector3.BACK,.304,.396,.297,"81644a",plan.details.trim)
				for i in 4:
					plan.details.goods.box(p+Vector3(-.04,.522,.12+i*.029),Vector3(.213,.012,.012),WOOD,.046*i)
			"turn":
				zone("铺面")
				table(p,w,d,.909)
				m.box(p+Vector3(.131,.43,0),Vector3(.044,.729,d-.1),plan.timber)
				plan.details.goods.bundle(p+Vector3(0,.911,-.143),.281,.142,.284,.07,"b78856")
				plan.ceramics.bowl(p+Vector3(0,.91,.154))
			"counter":
				zone("铺面")
				casework(p,w,d,.944)
				var top=p+Vector3.UP*.946
				plan.details.goods.bundle(top+Vector3(-w*.212,0,0),.293,.148,d*.68,.061,"c29a61")
				plan.ceramics.bowl(top+Vector3(w*.212,0,0))
			"low","bin":
				zone("储藏间")
				if plan.storage:
					plan.solid(p+Vector3.UP*.2685,Vector3(w,.537,d))
					if item.type=="bin":
						plan.storage.bin(p)
						continue
					plan.storage.chest(p,w,d,.537)
					if plan.personal.chest(p+Vector3.UP*.537,w):continue
					if w>.54:plan.details.goods.bundle(p+Vector3.UP*.537,.31,.154,d*.7,.06,"b59760")
					continue
				casework(p,w,d,.537)
				if w>.54:
					plan.details.goods.drape(p+Vector3(0,.54,d*.5),Vector3.BACK,minf(.428,w*.68),d*.67,.332,plan.tint,plan.details.trim)
				else:
					plan.props.jar(p+Vector3.UP*.537,.72,plan.tint)
			"seat","tea":
				var seat=item.type=="seat"
				if seat and plan.furniture:
					plan.solid(p+Vector3.UP*.1965,Vector3(w,.393,d))
					plan.furniture.stool(p,w,d)
				else:table(p,w,d,.393 if seat else .655)
				if not seat and plan.personal:
					plan.personal.leftovers(p+Vector3.UP*.655)
				elif not seat:
					plan.ceramics.bowl(p+Vector3(.147,.658,0))
					plan.props.jar(p+Vector3(-.157,.658,0),.78,plan.tint)
	# Keep mats out of the shop front and the foot of the stair.
	var length=clampf(layout.depth-3.41,.45,1.78)
	var offset=clampf(layout.entry*.58,-.56,.56) if not layout.tall else -.226
	var z=layout.depth*.54
	if layout.style in ["前店后宅","前堂后寝"]:
		offset=.63
		length=.72
	if layout.depth>3.85:plan.details.runner(Vector3(offset,.19,z),length)

func zone(label:String):
	if not label in plan.zones:plan.zones.append(label)

func table(p:Vector3,w:float,d:float,h:float):
	plan.solid(p+Vector3.UP*h*.5,Vector3(w,h,d))
	for x in [-1,1]:
		for z in [-1,1]:
			m.box(p+Vector3((w*.5-.059)*x,h*.5,(d*.5-.059)*z),Vector3(.062,h,.062),WOOD)
		m.box(p+Vector3(0,h-.117,(d*.5-.06)*x),Vector3(w-.121,.093,.037),plan.timber)
	m.box(p+Vector3.UP*(h-.034),Vector3(w,.068,d),plan.timber)

func casework(p:Vector3,w:float,d:float,h:float,reverse:=false):
	table(p,w,d,h)
	m.box(p+Vector3.UP*(h*.5),Vector3(w-.081,h-.134,d-.104),WOOD)
	var n=maxi(1,roundi(w/.436))
	var span=(w-.135)/n
	for j in n:
		var sign_z=-1. if reverse else 1.
		var face=p+Vector3(span*(j-(n-1)*.5),h*.46,sign_z*(d*.5-.043))
		m.box(face,Vector3(span-.032,h*.62,.027),plan.timber)
		m.box(face+Vector3(0,h*.143,sign_z*.028),Vector3(.067,.038,.036),plan.details.trim)

func island(p:Vector3,w:float,d:float):
	# A self-supporting folding screen across the sightline to the catch.
	plan.solid(p+Vector3.UP*.943,Vector3(w,1.886,d))
	for j in 4:
		var at=p+Vector3(0,0,d*(j/3.-.5)*.96)
		m.box(at+Vector3.UP*.948,Vector3(.054,1.895,.052),WOOD)
		if j in [0,3]:m.box(at+Vector3.UP*.047,Vector3(w,.094,.064),plan.timber)
	for j in 3:
		var at=p+Vector3(0,0,d*.32*(j-1))
		m.box(at+Vector3.UP*.988,Vector3(.036,1.62,d*.31),plan.tint)
		for y in [.21,.474,1.68,1.81]:
			m.box(at+Vector3.UP*y,Vector3(.067,.051,d*.32),plan.timber)
		for k in 5:
			var start=at+Vector3(0,.541,.067*(k-2))
			var tip=start+Vector3(0,.41+.161*((j+k)%4),.054)
			m.beam(start,tip,.014,.053,"b09660")
			m.beam(tip,tip+Vector3(0,.078,-.06),.027,.054,"c4a16a")

func companion(kind:String,p:Vector3,w:float,d:float,grade:int):
	# Fronts face the aisle. The top remains below the sill and hanging scroll.
	var height=.67 if kind=="supplies" else (.52 if kind=="linen" else .47)
	if grade==0 or kind=="supper":
		table(p,w,d,height)
	else:
		casework(p,w,d,height,true)
	if plan.personal and kind=="supper":
		plan.personal.tucked(p,w)
	var top=p+Vector3.UP*height
	if plan.personal and plan.personal.rear(top,w,d,kind):return
	var left=top-Vector3.RIGHT*(w*.5-.227)
	var right=top+Vector3.RIGHT*(w*.5-.217)
	match kind:
		"supplies":
			plan.props.jar(left,1.18,plan.tint)
			plan.details.goods.bundle(right,.345,.217,.324,-.05,"be925e")
			if w>1.2:plan.props.jar(top,.88,"685443")
		"linen":
			plan.details.goods.drape(left+Vector3.FORWARD*d*.5,Vector3.FORWARD,.362,d*.78,.351,plan.tint,plan.details.trim)
			for i in 3:
				plan.details.goods.box(right+Vector3.UP*(.032+i*.064),Vector3(.351,.061,.328),plan.tint if i!=1 else "b19a72",.036*i)
			if w>1.2:plan.details.goods.bundle(top,.31,.175,.3,.04,"978361")
		"supper":
			plan.props.jar(left,.91,plan.tint)
			plan.ceramics.bowl(right)
			if w>1.2:plan.ceramics.bowl(top)
			for i in 2:m.box(right+Vector3(0,.012,-.165-i*.029),Vector3(.241,.018,.015),"bf9659")
