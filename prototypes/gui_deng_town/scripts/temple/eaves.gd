extends RefCounted
## Finish the existing kit in beam-local metres. +Z faces the approach.
## One surface per facade; both gates share a mesh. No new collision.
const Timber=preload("res://scenes/parts/joinery/timber.gd")
const WOOD="51382b"
const OXIDE="713a2e"
const GREEN="3b5046"
const GILT="986f42"

static func install(temple):
	weather_doors(temple)
	var gate=front(false)
	attach(temple.get_node("temple_gate_beams"),gate)
	attach(temple.get_node("temple_gate_beams2"),gate)
	var hall=temple.get_node("temple_hall_beams")
	attach(hall,front(true))
	var label=Label3D.new()
	label.name="HallTablet"
	label.text="殿 寶 雄 大"
	label.font=preload("res://assets/type/boards/ink.ttf")
	label.font_size=112
	label.pixel_size=.0024
	label.position=Vector3(0,2.68,3.126)
	label.outline_size=0
	label.shaded=true
	label.modulate=Color("d8b477")
	hall.add_child(label)

# Preserve the cast bronze ring and studs. A shared local-space wood grain
# follows the moving leaves; leave the source mesh and all hinges untouched.
static func weather_doors(temple):
	var doors=temple.find_children("temple_door_wing*","Node3D",false,false)
	var surfaces:={}
	for door in doors:
		var model:MeshInstance3D=door.get_node("Visual")
		var source:=model.mesh
		if not surfaces.has(source):
			var copy:=source.duplicate() as ArrayMesh
			for s in copy.get_surface_count():
				var paint:=copy.surface_get_material(s) as StandardMaterial3D
				if not paint or paint.metallic>0. or paint.albedo_texture:continue
				paint=paint.duplicate()
				paint.albedo_texture=preload("res://addons/material_library/textures/rough_wood.jpg")
				paint.uv1_triplanar=true
				paint.uv1_scale=Vector3(1.15,.54,1.15)
				paint.albedo_color=paint.albedo_color.lightened(.19)
				copy.surface_set_material(s,paint)
			surfaces[source]=copy
		model.mesh=surfaces[source]

static func attach(anchor,mesh):
	var part=MeshInstance3D.new()
	part.name="EaveJoinery"
	part.mesh=mesh
	anchor.add_child(part)

static func front(hall:bool):
	var m=Timber.new()
	var half:=5.375 if hall else 3.4
	var depth:=3.76 if hall else 1.86
	var height:=3.21 if hall else 2.91
	var bays:=29 if hall else 18
	# Follow the sixth-power sweep of build_ruined_temple.py at the drip line.
	for i in bays:
		var a:=-1.+2.*i/bays
		var b:=-1.+2.*(i+1)/bays
		var p:=Vector3(a*half,height+.29*pow(absf(a),6),depth)
		var q:=Vector3(b*half,height+.29*pow(absf(b),6),depth)
		var mid:=(p+q)*.5
		var tilt:=atan2(q.y-p.y,q.x-p.x)
		var span:=p.distance_to(q)+.002
		m.box(mid+Vector3(0,-.121,-.043),Vector3(span,.138,.118),WOOD,tilt)
		m.box(mid+Vector3(0,-.158,.021),Vector3(span,.027,.022),"835142",tilt)
		# Shallow ceramic drip apron below each run of cover tiles.
		if not hall or i not in [20,21,25]:
			var tab:=mid+Vector3(0,-.038,.039)
			m.quad(tab+Vector3(-.136,.034,0),tab+Vector3(.136,.034,0),
				tab+Vector3(.063,-.067,0),tab+Vector3(-.063,-.067,0),"424748")
		if i>0 and (not hall or i!=21):
			var hub:=p+Vector3(0,-.013,.059)
			for j in 8:
				var u:=Vector3(cos(j*PI/4),-sin(j*PI/4),0)
				var v:=Vector3(cos((j+1)*PI/4),-sin((j+1)*PI/4),0)
				m.quad(hub+u*.075,hub+v*.075,hub+v*.048,hub+u*.048,"525857")
				m.quad(hub+v*.075,hub+u*.075,hub+u*.075-Vector3.BACK*.081,hub+v*.075-Vector3.BACK*.081,"3a4144")
				m.st.set_color(Color("383e40"))
				for pt in [hub+u*.048,hub+v*.048,hub-Vector3.BACK*.014]:m.st.add_vertex(pt)
	# A through tie and projecting arms carry the outer purlin back to the columns.
	var z:=2.86 if hall else .955
	var y:=height-.327
	m.box(Vector3(0,y,depth-.24),Vector3(half*1.72,.148,.156),OXIDE)
	m.box(Vector3(0,y-.056,depth-.158),Vector3(half*1.72,.018,.016),GILT)
	for sign_x in [-1.,1.]:
		for post in [1.48,4.14 if hall else 2.7]:
			var corner:=.29*pow(post/half,6)
			var joint:=Vector3(sign_x*post,y+corner*.36,z)
			m.box(joint+Vector3(0,-.12,.255),Vector3(.205,.139,.74),OXIDE)
			m.box(joint+Vector3(0,-.035,.4),Vector3(.17,.152,.91),WOOD)
			m.box(joint+Vector3(0,.019,.602),Vector3(.72,.09,.156),GREEN)
			for offset in [-.255,.255]:
				m.box(joint+Vector3(offset,.097,.604),Vector3(.111,.086,.15),OXIDE)
			m.box(joint+Vector3(0,-.062,.86),Vector3(.091,.042,.016),GILT)
		if hall:window(m,sign_x)
	var centre:=Vector3(0,2.68,3.09) if hall else Vector3(0,2.34,1.17)
	var size:=Vector3(1.81,.405,.052) if hall else Vector3(1.46,.36,.038)
	m.box(centre,size,"31211c")
	for side in [-1.,1.]:
		var edge:=centre+Vector3.BACK*(size.z*.5+.004)
		m.box(edge+Vector3.UP*side*(size.y*.5-.029),Vector3(size.x-.06,.015,.009),GILT)
		m.box(edge+Vector3.RIGHT*side*(size.x*.5-.033),Vector3(.015,size.y-.05,.009),GILT)
	ridge_ends(m,half-minf(.78*depth,.54*half),height+(1.66 if hall else 1.14))
	var mesh=m.finish()
	mesh.surface_get_material(0).vertex_color_is_srgb=true
	return mesh

static func window(m,side):
	# Restore the horizontal lattice behind surviving upright muntins.
	var p:=Vector3(side*2.79,1.98,2.82)
	# Tie the lattice into a lower sill, upper rail and two continuous jambs.
	for y in [1.53,2.47]:
		m.box(Vector3(p.x,y,p.z+.191),Vector3(2.46,.095,.138),WOOD)
	for x in [-1.175,1.175]:
		m.box(Vector3(p.x+x,1.431,p.z+.188),Vector3(.092,2.164,.125),OXIDE)
	for i in 5:
		m.box(p+Vector3(0,(i-2)*.172,.17),Vector3(2.38,.029,.069),WOOD)
	for x in [-.58,0.,.58]:
		m.box(p+Vector3(x,0,.205),Vector3(.047,.937,.078),OXIDE)
	for x in [-.87,-.29,.29,.87]:
		for d in [-1.,1.]:
			m.box(p+Vector3(x-.14,d*.14,.195),Vector3(.397,.032,.031),WOOD,d*PI*.25)
			m.box(p+Vector3(x+.14,d*.14,.195),Vector3(.397,.032,.031),WOOD,-d*PI*.25)

# Stacked grey ceramic cornice and low, inward-curling ridge ends.
static func ridge_ends(m,run:float,level:float):
	m.box(Vector3(0,level+.1,0),Vector3(2.*run,.206,.265),"464d4c")
	m.box(Vector3(0,level+.222,0),Vector3(2.*run+.08,.061,.312),"63665e")
	for side in [-1.,1.]:
		var base:=Vector3(run*side,level+.155,0)
		m.box(base,Vector3(.32,.29,.354),"3c4242")
		m.box(base+Vector3.UP*.115,Vector3(.425,.066,.394),"63665e")
		for i in 6:
			var t:=i/5.
			var centre:=base+Vector3(side*(.24*sin(t*2.65)-.042),.18+.42*t,0)
			m.box(centre,Vector3(.30-.18*t,.117,.285-.163*t),"454c4b" if i%2 else "565c58",side*(t-.42))
