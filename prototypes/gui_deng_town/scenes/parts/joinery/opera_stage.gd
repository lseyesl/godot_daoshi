extends RefCounted
## South-facing extension of the dressing room. Local zero is the threshold,
## +Z faces the audience. The stage and steps use a single continuous walk surface.
const Roof=preload("street_roof.gd")
const Field=preload("res://terrain/terraces.gd")
const RED="85392b"
const GOLD="c09556"
const TEAL="385453"
const WOOD="503026"
var m=preload("timber.gd").new()
var body=StaticBody3D.new()

func build(street,home):
	body.name="OperaStage"
	street.add_child(body)
	body.position=home.position+Vector3.UP*.18
	var roof_at=body.transform.translated_local(Vector3(0,4.28,2.9))
	var compact="--xr-sim" in OS.get_cmdline_user_args() or "--pcvr" in OS.get_cmdline_user_args()
	for far in [false,true]:
		var roof=Roof.build(7.95,6.35,1,15,Roof.Form.SWEPT,far,compact)
		if not far:street.roof_triangles+=roof.surface_get_array_index_len(0)/3
		street.collect_part(roof,roof_at,true,far)
	court()
	deck()
	scenery()
	canopy(street)
	embroidery()
	street.landmarks[15]=tablet("旧戏台",Vector3(0,3.57,5.4),2.26,.72)
	street.landmarks[15].name="Sign15"
	street.collect_part(m.finish(),body.transform,false)

func solid(at,size,basis=Basis.IDENTITY):
	var hit=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=size
	hit.transform=Transform3D(basis,at)
	body.add_child(hit)

func tablet(title,at,w,h):
	m.box(at,Vector3(w,h,.12),"302320")
	for s in [-1,1]:
		m.box(at+Vector3(0,s*(h*.5-.045),.066),Vector3(w-.064,.024,.018),GOLD)
		m.box(at+Vector3(s*(w*.5-.044),0,.066),Vector3(.023,h-.07,.018),GOLD)
	var label=Label3D.new()
	label.text=title
	label.position=at+Vector3.BACK*.082
	label.font_size=88
	label.pixel_size=h*.0083
	label.outline_size=0
	label.shaded=true
	label.modulate=Color("f3cd85")
	label.visibility_range_end=45.
	body.add_child(label)
	return label

func ground(x,z):
	return Field.street(body.position.x+x,body.position.z+z)-body.position.y+.015

func court():
	# Slabs follow the crossfall of the terrace. The through street sits above them.
	for i in 10:
		var x=(i-4.5)*.79
		var a=ground(x-.395,9.)
		var b=ground(x+.395,9.)
		var basis=Basis(Vector3.BACK,atan2(b-a,.79))
		var center=Vector3(x,(a+b)*.5,9.55)
		solid(center-basis.y*.06,Vector3(Vector2(.79,b-a).length(),.12,8.5),basis)
		m.box(center-basis.y*.079,Vector3(.79/basis.x.x,.14,8.5),"514b44",basis.get_euler().z)
		var edge=basis.x*(.393/basis.x.x)
		for j in 17:
			var p=center+Vector3(0,0,(j-8)*.5)
			var dz=Vector3.BACK*.247
			m.quad(p-edge-dz,p+edge-dz,p+edge+dz,p-edge+dz,["847969","827869","8a7e6e","807767"][(i*7+j*j+i*j)%4])
	for s in [-1,1]:
		var x=s*3.51
		var seat=Vector3(x,ground(x,7.)+.44,6.64)
		m.box(seat,Vector3(.36,.09,1.87),"785338")
		for z in [-.69,.69]:m.box(seat+Vector3(0,-.25,z),Vector3(.29,.46,.14),WOOD)
		solid(seat-Vector3.UP*.2,Vector3(.36,.49,1.87))

func deck():
	m.box(Vector3(0,-.87,2.65),Vector3(6.84,1.53,5.29),"534e46")
	solid(Vector3(0,-.82,2.65),Vector3(6.9,1.64,5.3))
	for j in 4:
		for i in 9:
			m.box(Vector3((i-4)*.756,-.27-.262*j,5.302),Vector3(.747,.25,.08),["726859","675f54","605c52"][(i+j)%3])
	for i in 22:
		m.box(Vector3(0,-.07,(i+.5)*5.3/22),Vector3(6.92,.14,.239),["8e5d41","855638","7e5237"][i%3])
	for s in [-1,1]:
		var x=s*2.14
		var rise=-ground(x,7.4)
		for i in 7:
			var top=-i*rise/7.
			m.box(Vector3(x,top*.5-.75,5.45+.3*i),Vector3(1.55,1.5+top,.3),"756858")
			m.box(Vector3(x,top-.035,5.45+.3*i),Vector3(1.6,.07,.318),"94846d")
		var slope=Basis(Vector3.RIGHT,atan2(rise,2.1))
		solid(Vector3(x,-rise*.5,6.35)-slope.y*.06,Vector3(1.55,.12,Vector2(2.1,rise).length()),slope)
		for h in [.15,.61,.79]:m.box(Vector3(s*3.24,h,2.66),Vector3(.13,.099,4.84),RED)
		for j in 14:m.box(Vector3(s*3.24,.42,.34+j*.35),Vector3(.07,.75,.075),WOOD)
		solid(Vector3(s*3.24,.42,2.65),Vector3(.17,.86,5.11))

func scenery():
	# Freestanding shoujiu between two playable stage entrances.
	m.box(Vector3(0,1.57,1.98),Vector3(2.5,3.14,.42),WOOD)
	solid(Vector3(0,1.57,1.98),Vector3(2.5,3.14,.42))
	m.box(Vector3(0,1.63,2.2),Vector3(2.26,2.69,.04),TEAL)
	for h in [.34,2.91]:m.box(Vector3(0,h,2.24),Vector3(2.21,.035,.045),GOLD)
	m.box(Vector3(0,2.99,1.98),Vector3(6.32,.87,.29),RED)
	for s in [-1,1]:
		for x in [1.27,2.88]:
			m.box(Vector3(s*x,1.38,1.98),Vector3(.16,2.76,.24),RED)
			solid(Vector3(s*x,1.38,1.98),Vector3(.16,2.76,.24))
		tablet("出将" if s<0 else "入相",Vector3(s*2.08,2.85,2.17),1.15,.48)
		for x in [1.39,2.76]:
			m.box(Vector3(s*x,1.57,2.136),Vector3(.105,2.04,.1),"732028")
			m.box(Vector3(s*x,1.18,2.136),Vector3(.13,.08,.136),GOLD)

		# Costume trunks flank the backstage crossover, outside the door sweep.
		var chest=Vector3(s*2.59,.33,.43)
		m.box(chest,Vector3(1.02,.66,.61),WOOD)
		solid(chest,Vector3(1.02,.66,.61))
		m.box(chest+Vector3.UP*.26,Vector3(1.05,.11,.64),RED)
		for side in [-1,1]:
			m.box(chest+Vector3.RIGHT*side*.32,Vector3(.051,.675,.65),"997548")
		for i in 3:
			m.box(chest+Vector3(.08*i,.38+.083*i,0),Vector3(.61,.081,.47),[TEAL,"a37554","77332b"][i])

func canopy(street):
	for s in [-1,1]:
		var x=s*3.24
		m.box(Vector3(x,3.99,2.73),Vector3(.3,.52,5.36),WOOD)
		for z in [.34,1.98,5.06]:
			var foot=Vector3(x,0,z)
			m.box(foot+Vector3.UP*1.8,Vector3(.26,3.6,.26),RED)
			solid(foot+Vector3.UP*1.8,Vector3(.29,3.6,.29))
			m.box(foot+Vector3.UP*.16,Vector3(.39,.32,.39),"746858")
			for y in [.34,3.17,3.34]:m.box(foot+Vector3.UP*y,Vector3(.29,.062,.29),GOLD)
			for k in 4:
				var p=foot+Vector3.UP*(3.49+.2*k)
				var span=.45+k*.32
				m.box(p,Vector3(span,.135,.29),[TEAL,RED][k%2])
				m.box(p+Vector3.UP*.094,Vector3(.23,.12,span),WOOD)
				for t in [-1,1]:m.box(p+Vector3(t*(span-.18)*.5,.09,0),Vector3(.18,.13,.32),GOLD)
		m.box(Vector3(s*2.76,3.34,5.06),Vector3(1.31,.17,.23),RED,s*.69)
		var hook=Vector3(s*3.33,3.1,5.68)
		m.box(hook+Vector3.UP*.63,Vector3(.039,1.02,.039),WOOD)
		var light=street.facade_lamp(body.transform*hook,15,1)
		light.get_meta("hanger").scale=Vector3.ONE*1.47
		light.light_energy=2.06
		light.omni_range=4.86
		light.distance_fade_begin=15.
		light.distance_fade_length=5.
	for z in [1.98,5.08]:
		m.box(Vector3(0,3.98,z),Vector3(7.37,.58,.43),TEAL)
		for h in [3.73,4.19]:m.box(Vector3(0,h,z),Vector3(7.46,.069,.48),RED)
	m.box(Vector3(0,4.213,2.83),Vector3(6.43,.12,4.74),WOOD)
	for i in 6:
		var w=3.32-.45*i
		for s in [-1,1]:
			var y=3.81+.053*i
			m.box(Vector3(s*w*.5,y,3.47),Vector3(.18,.17,w),[RED,GOLD,TEAL][i%3])
			m.box(Vector3(0,y,3.47+s*w*.5),Vector3(w,.17,.18),[RED,GOLD,TEAL][i%3])

# One opaque atlas for the shoujiu, the painted lintels and two gathered curtains.
# UV coordinates below are pixels in the 1024 square source. Keep a gutter at seams.
func embroidery():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	panel(st,Vector3(-1.11,2.94,2.226),Vector3(1.11,2.94,2.226),
		Vector3(-1.11,.31,2.226),Vector3(1.11,.31,2.226),Rect2(3,3,634,794))
	for z in [2.202,5.302]:
		for i in 4:
			var left=Vector3(-3.6+1.8*i,4.16,z)
			var right=left+Vector3.RIGHT*1.8
			panel(st,left,right,left+Vector3.DOWN*.39,right+Vector3.DOWN*.39,Rect2(4,805,1016,214))
	for side in [-1,1]:
		for i in 36:
			var u=i/36.
			var v=(i+1)/36.
			for j in 8:
				var a=j/8.
				var b=(j+1)/8.
				panel(st,fold(side,u,a),fold(side,v,a),fold(side,u,b),fold(side,v,b),
					Rect2(644+376*u,4+792*a,376*(v-u),792*(b-a)),side<0)
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=preload("opera_silk.svg")
	mat.roughness=.88
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	st.generate_normals()
	st.index()
	var silk=MeshInstance3D.new()
	silk.name="OperaSilk"
	silk.mesh=st.commit()
	silk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(silk)

func fold(side,u,v):
	var wave=sin(TAU*(6.*u+.12*v))
	var x=lerpf(1.19+1.95*u,2.29+.85*u,v)+.042*sin(TAU*v)
	var y=3.75-v*(.86+2.2*pow(u,1.32))+.026*v*wave
	return Vector3(side*x,y,5.26+.055*wave+.075*sin(v*PI))

func panel(st,a,b,c,d,rect,reverse=false):
	var points=[a,b,c,d]
	var uv=[rect.position,Vector2(rect.end.x,rect.position.y),Vector2(rect.position.x,rect.end.y),rect.end]
	for k in ([0,2,1,2,3,1] if reverse else [0,1,2,2,1,3]):
		st.set_uv(uv[k]/1024.)
		st.add_vertex(points[k])
