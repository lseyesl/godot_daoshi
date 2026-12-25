@tool
extends Node3D
const Timber=preload("res://scenes/parts/joinery/timber.gd")
const Front=preload("res://scenes/parts/joinery/frontage.gd")
var lamp:OmniLight3D
var flame:MeshInstance3D
@export_storage var furniture_names:Array[String]=[]
@export_storage var desk:Vector3
@export_storage var scroll_x:float
@export_storage var trace:Vector3
@export_storage var prop_height:=0.
@export_storage var resident:Array=[]
@export_storage var zones:Array[String]=[]
@export_storage var layout_style:="原版"
@export_storage var layout_items:Array[Dictionary]=[]
var bounce:OmniLight3D
var panel:Node3D
var slip:MeshInstance3D
var slide:=0.

func part(m,parent=self):
	var mesh:=MeshInstance3D.new()
	mesh.mesh=m.finish()
	parent.add_child(mesh)
	return mesh

# Only static interiors enter the session cache. Door and window skins
# belong to external pivots and must follow the lifetime of this instance.
@export_storage var skins:Array[Mesh]=[]
@export_storage var finish_material:Material

func fit_skin(pivot,geometry):
	var skin=MeshInstance3D.new()
	skin.mesh=geometry
	skin.name="InsideFinish"
	skin.material_override=finish_material
	pivot.add_child(skin)
	tree_exiting.connect(skin.queue_free,CONNECT_ONE_SHOT)

func resume(h):
	lamp=get_node("Lamp")
	flame=get_node("Flame")
	bounce=get_node_or_null("Bounce")
	set_process(false)
	h.place_contacts(desk,trace)
	for i in skins.size():
		fit_skin(h.wings[i] if i<2 else h.sash,skins[i])

func furnish(h,preview_row:Array=[]):
	lamp=OmniLight3D.new()
	var w:float=h.width
	var d:float=h.depth
	var m=preload("painted_room.gd").new()
	if h.lot!=3:
		resident=preview_row if not preview_row.is_empty() else preload("res://scenes/interiors/residents.tres").row(h.lot)
	var lining
	var sample=preload("room_lining.gd").SAMPLES.get(h.lot)
	if resident and (not sample or resident[0]==sample[0]):
		# SurfaceTool requires the finish channel before the first vertex, even in catalog previews.
		m.st.set_uv(Vector2.ZERO)
		if h is Node and h.has_meta("room_faces"):
			lining=preload("room_lining.gd").new(household(h.lot,-1).means)
			lining.build(self,h,m)
	if not lining:
		var boards:=ceili(w/.24)
		var span:=w/boards
		for i in boards:
			m.box(Vector3((i+.5)*span-w*.5,.155,d*.5),Vector3(span-.003,.056,d),["694630","71513a","624430"][(i+h.lot)%3])
	var top=3. if h.get("loft") else 0.
	m.box(Vector3(0,top+2.9,d*.5),Vector3(w,.12,d),"38271e")
	for i in 4:
		m.box(Vector3(0,top+2.76,d*(i+.5)/4),Vector3(w,.17,.16),"513427")
	for s in [-1,1]:
		m.box(Vector3(s*(w*.5-.19),.37,d*.5),Vector3(.055,.37,d),"432b21")
		for z in [.22,d-.22]:
			m.box(Vector3(s*(w*.5-.22),1.49,z),Vector3(.17,2.71,.17),"573726")
	# Low writing table, stitched register, oil cup and a faded hanging scroll.
	desk=Vector3(-w*.5+.65,.93,d-.71)
	scroll_x=desk.x
	trace=Vector3(w*.5-.76,.18,d-.81)
	var kit
	var props=Front.new(Transform3D.IDENTITY,w,h.lot,0,false,false)
	props.kit=m
	if h.lot!=3:
		var plan=preload("room_plan.gd").new()
		zones=plan.build(self,h,m,props,resident[0],household(h.lot,h.get_meta("wear_grade",-1) if h is Node else -1))
		kit=plan.furniture
		# Rear bed posts replace the same patch of decorative wall shelving.
		if not (kit and kit.grade>0 and layout_items.any(func(item):return item.type=="bed")):
			room_identity(m,h,resident[0])
		if kit:
			furniture_names.assign([kit.desk,kit.lamp])
			if resident[0] not in preload("residents.gd").PROPS:furniture_names.append(kit.stand)
			if layout_items.any(func(item):return item.type=="seat"):furniture_names.append(kit.seat)
			furniture_names.append_array(plan.storage.names)
			furniture_names.append_array(plan.equipment.names)
			kit.writing(Vector3(desk.x,.18,desk.z),plan.personal)
			furniture_names.append_array(plan.personal.names)
		if h is Node:h.place_contacts(desk,trace)
	if not kit:
		# Protected rooms retain their desk, ledger and light anchors.
		m.insert_part("table_0",Vector3(desk.x,.18,desk.z),Vector3(.77/1.15,.7975/.78,.91/.72))
		m.box(desk+Vector3(.075,.076,-.15),Vector3(.33,.045,.37),"ba9962")
		m.box(desk+Vector3(.075,.104,-.15),Vector3(.35,.017,.39),"324349")
		m.box(desk+Vector3(.17,.115,-.15),Vector3(.076,.008,.22),"dfc890")
	for y in [1.19,2.53]:
		m.box(Vector3(scroll_x,y,d-.25),Vector3(.65,.048,.06),"916336")
	m.box(Vector3(scroll_x,1.86,d-.23),Vector3(.52,1.34,.045),"635644")
	m.box(Vector3(scroll_x,1.86,d-.26),Vector3(.39,1.09,.024),"baa575")
	if h.lot==3:Front.rag(m,Vector3(w*.5-.64,2.46,d-.24),.68,1.49,h.lot%2==0)
	var cup:=desk+Vector3(-.07,.095,.17)
	if not kit:
		m.insert_part("lamp_9",cup-Vector3.UP*.0475,Vector3(1,.2525/.218,1))
	var fire=Timber.new()
	if kit:preload("furniture_kit.gd").flame(fire,cup+Vector3.UP*.1645)
	else:fire.box(cup+Vector3.UP*.255,Vector3(.04,.1,.04),"ffce83")
	flame=part(fire)
	flame.name="Flame"
	var mat=flame.mesh.surface_get_material(0)
	mat.emission_enabled=true
	mat.emission=Color("ffb963")
	mat.emission_energy_multiplier=3.
	lamp.name="Lamp"
	add_child(lamp)
	lamp.position=cup+Vector3(.18,.42,-.16)
	lamp.omni_range=3.25
	lamp.light_color=Color("ffbf80")
	lamp.light_energy=1.35
	if h.lot!=3:
		if resident[0] in preload("res://scenes/interiors/residents.gd").PROPS:
			prop_height=preload("display_prop.gd").build(self,m,trace,resident[0])
		else:
			var furnishing=preload("res://scenes/interiors/keepsakes.gd").new()
			furnishing.furnish(m,h,props,resident[0],trace.y,trace,kit)
			trace=furnishing.origin
		# A short, shadowless return from the oil lamp. Only the occupied room
		# uses it, including when the street door and shutter are both closed.
		bounce=OmniLight3D.new()
		bounce.name="Bounce"
		add_child(bounce)
		bounce.position=trace+Vector3(-.66,1.62,-.85)
		bounce.light_cull_mask=1<<16
		bounce.light_color=Color("ffc38d")
		bounce.light_energy=.86
		bounce.omni_range=2.42
		bounce.hide()
	else:
		for i in 3:
			props.jar(Vector3(w*.5-.51,.19,d-.52-i*.31),1.42-i*.26,"70503a")
		var paper=Timber.new()
		var pos:=Vector3(w*.5-.71,1.56,d-.32)
		paper.box(pos,Vector3(.3,.45,.027),"e1bc79")
		for i in 9:
			paper.box(pos+Vector3((i%3-1)*.071,(floori(i/3.)-1)*.1,-.018),Vector3(.034,.076,.01),"9a3423")
		slip=part(paper)
		for s in [-1,1]:
			var infill:float=w*.5-s*h.entry-.6
			m.box(Vector3(h.entry+s*(.6+infill*.5),1.5,.19),Vector3(infill,2.7,.045),"886b50")
			m.box(Vector3(h.entry+s*.62,1.4,.2),Vector3(.12,2.58,.13),"503323")
		m.box(Vector3(h.entry,2.55,.18),Vector3(1.41,.65,.17),"533127")
		m.box(Vector3(h.entry,.23,.09),Vector3(1.34,.1,.25),"523626")
		# Fully lined vestibule travels with the player. No outside sightline.
		for s in [-1,1]:
			m.box(Vector3(s*(w*.5-.19),1.5,d*.5),Vector3(.04,2.68,d),"886b50")
			m.box(Vector3(s*.89,1.48,d-.22),Vector3(.12,2.62,.15),"6b3924")
			m.box(Vector3(s*(w*.5+.82)*.5,1.5,d-.17),Vector3(w*.5-.82,2.7,.09),"80684e")
		m.box(Vector3(0,2.61,d-.23),Vector3(1.84,.28,.14),"553528")
		panel=Node3D.new()
		add_child(panel)
		var screen=Timber.new()
		for i in 10:
			screen.box(Vector3((i-4.5)*.168,1.33,d-.182),Vector3(.167,2.35,.072),"693c2b" if i%2 else "784934")
		for y in [.46,2.23]:screen.box(Vector3(0,y,d-.235),Vector3(1.7,.09,.06),"422b22")
		screen.box(Vector3(0,1.52,d-.226),Vector3(.21,.71,.03),"b4803b")
		part(screen,panel)
	var furniture=part(m)
	if lining:furniture.material_override=lining.material
	if bounce:furniture.layers |= 1<<16
	set_process(false)

func illuminate(lit:bool):
	if bounce and not lit:bounce.hide()
	lamp.visible=lit
	flame.visible=lit

func reveal(value:bool):
	if value:set_process(true)
	else:
		slide=0.
		panel.position.y=0.
		set_process(false)

func _process(delta):
	slide=move_toward(slide,1.,delta*1.3)
	panel.position.y=smoothstep(0.,1.,slide)*2.42
	if slide==1.:set_process(false)

# Dress the perimeter only. Keep the central walking strip and trace slots clear.
func room_identity(m,h,kind:String):
	var wall=h.depth-.24
	var half=h.width*.5
	match h.lot:
		7:
			# Ancestral tablets on two tiers. One blank tablet in the middle.
			m.box(Vector3(0,1.58,wall),Vector3(1.8,2.19,.076),"31211b")
			for row in 2:
				var y=1.03+row*.62
				var z=wall-.28+row*.125
				m.box(Vector3(0,y,z),Vector3(1.86,.09,.32),"733f24")
				for j in range(-2,3):
					var x=.321*j
					m.box(Vector3(x,y+.12,z),Vector3(.244,.127,.165),"381811")
					m.box(Vector3(x,y+.327,z),Vector3(.183,.435,.085),"59291d")
					m.box(Vector3(x,y+.547,z),Vector3(.123,.052,.08),"9f713a")
					if j or row:m.box(Vector3(x,y+.36,z-.046),Vector3(.052,.29,.012),"d9ac5c")
			for x in [-.77,.77]:m.box(Vector3(x,.61,wall-.29),Vector3(.13,.88,.14),"4b261c")
			m.box(Vector3(0,2.37,wall-.067),Vector3(1.45,.12,.12),"965633")
		15:
			m.box(Vector3(0,2.52,wall-.34),Vector3(h.width-.4,.17,.14),"67321d")
			for s in [-1,1]:
				for i in 9:
					var x=s*(half-.34-i*.11)
					var y=.5+.125*i
					m.box(Vector3(x,(2.5+y)*.5,wall-.35-.058*(i%2)),Vector3(.121,2.5-y,.045),["832b24","50191a"][i%2])
					m.box(Vector3(x,y,wall-.37-.058*(i%2)),Vector3(.128,.057,.03),"c4954e")
			var chest=Vector3(0,.44,wall-.33)
			m.box(chest,Vector3(1.12,.51,.53),"742f22")
			for x in [-.45,.45]:
				m.box(chest+Vector3(x,0,-.273),Vector3(.053,.51,.026),"b08d51")
			m.box(chest+Vector3(0,.276,.03),Vector3(1.18,.081,.56),"492419")
		31:
			m.box(Vector3(0,2.58,wall-.23),Vector3(1.92,.086,.08),"4b3428")
			for j in 5:
				var x=(j-2)*.34
				var length=1.+.18*((h.lot+j)%4)
				m.box(Vector3(x,2.58-length*.5,wall-.23),Vector3(.318,length,.025),"aca88e")
				m.box(Vector3(x,2.,wall-.25),Vector3(.047,.46,.011),"554941")
			for y in [.45,.72]:m.box(Vector3(0,y,wall-.26),Vector3(1.78,.19,.35),"35251d")
			for x in [-.63,.63]:m.box(Vector3(x,.32,wall-.26),Vector3(.13,.28,.43),"5d4730")
		5:
			for i in 5:
				var size=.32+.05*(i%3)
				var x=.33*(i-2)
				m.box(Vector3(x,.18+size*.5,wall-.14),Vector3(.309,size,.36),"a38658")
				m.box(Vector3(x,.2+size,wall-.14),Vector3(.17,.063,.19),"79623f")
		_:
			# Occupation and plot determine how many items have been left out.
			# Visual dressing only. Explicit lot overrides take precedence over stable defaults.
			var look=household(h.lot,h.get_meta("wear_grade",-1) if h is Node else -1)
			var dyes={"dye":"3b5368","silk":"8a4535","herbs":"728054","net":"59675c","paper":"c4ab77"}
			if kind=="meal":
				var total=1+look.means
				if look.exit=="packed":
					m.box(Vector3(.17,1.39,wall-.085),Vector3(.54,.31,.23),"746441")
					for x in [.016,.32]:m.box(Vector3(x,1.39,wall-.085),Vector3(.038,.32,.24),"393422")
				if look.means==2:
					for side in [-1,1]:
						m.box(Vector3(.54*side,1.21,wall-.106),Vector3(.069,1.89,.086),"452b1e")
						m.box(Vector3(.54*side,1.24,wall-.16),Vector3(.072,.044,.038),"b4945c")
					m.box(Vector3(0,2.15,wall-.113),Vector3(1.23,.082,.126),"6a3624")
				# The supper tableau supplies the usable bowls.
				for j in (0 if h.lot==19 else total):
					var plate=Vector3(-.31+.31*j,1.24,wall-.102)
					m.box(plate,Vector3(.27,.012,.18),"896144")
					m.box(plate+Vector3.UP*.06,Vector3(.14,.11,.12),"ad9170")
					m.box(plate+Vector3.UP*.117,Vector3(.17,.021,.15),"436260")
				m.box(Vector3(0,1.19,wall),Vector3(1.12,.082,.45),"503221")
			var count=2+look.means
			var timber=["564339","684630","693324"][look.means]
			if look.wear>=2:timber="514439"
			if look.exit=="packed":count=1
			var x0=-.45 if h.lot%2 else .45
			var y=1.93+.13*(h.lot%3)
			m.box(Vector3(x0,y,wall),Vector3(.98,.065,.21),timber)
			if look.means==2:
				m.box(Vector3(x0,y-.015,wall-.114),Vector3(.95,.015,.017),"ba8c4e")
			if look.exit=="packed":
				m.box(Vector3(x0+.17,y+.112,wall),Vector3(.39,.16,.18),"877353")
				for x in [.08,.25]:m.box(Vector3(x0+x,y+.115,wall),Vector3(.022,.17,.2),"43342b")
			if look.wear>0:
				for i in look.wear:
					m.box(Vector3(x0-.26+i*.19,y-.04,wall-.112),Vector3(.096,.022,.014),"312921")
			for j in count:
				var x=x0+(j-float(count-1)/2.)*.163
				if look.exit=="packed":x=x0-.32
				if look.exit=="hurried" and j==0:
					m.box(Vector3(x0-.33,.219,wall-.18),Vector3(.18,.07,.115),"93734c",.09)
					continue
				if dyes.has(kind):
					var length=.48+.073*((h.lot+j)%5)
					m.box(Vector3(x,y-length*.5,wall-.09),Vector3(.119,length,.037),dyes[kind])
					m.box(Vector3(x,y-length+.077,wall-.112),Vector3(.122,.031,.016),"b69965")
				else:
					var height=.117+.044*((j+h.lot)%4)
					m.box(Vector3(x,y+.034+height*.5,wall),Vector3(.139,height,.128),["925940","5d4431","887753"][j%3])
					m.box(Vector3(x,y+.044+height,wall),Vector3(.098,.04,.095),"472919")

# Staging hints do not grant evidence or imply a new story state.
const HOUSEHOLD_OVERRIDES={19:[1,"interrupted"],25:[2,"interrupted"],11:[1,"hurried"],13:[0,"packed"],40:[2,"interrupted"]}
static func household(lot:int,wear:int)->Dictionary:
	var slot=((lot-(3 if lot>30 else 2))*17)%45
	if wear<0:wear=0 if slot<9 else (1 if slot<27 else (2 if slot<41 else 3))
	var choice=HOUSEHOLD_OVERRIDES.get(lot,[lot%3,["packed","hurried","interrupted"][floori(lot/3.)%3]])
	return {"means":choice[0],"exit":choice[1],"wear":wear}
