extends Node3D
## Lantern Lane. Positions are in metres, from the south entrance to the north shrine.
const House=preload("res://addons/procedural_buildings/building.gd")
const Roof=preload("res://addons/procedural_roofs/roof.gd")
const Path=preload("res://addons/procedural_paths/path.gd")
const TreeMaker=preload("res://addons/procedural_trees/detailed_tree.gd")
const Foliage=preload("res://addons/procedural_trees/paint_profile.gd")
const Paint=preload("res://addons/art_style/painted.gd")
const VIEWS=[
	["market",Vector3(.26,1.68,20.8),Vector3(-.46,2.68,8.6)],
	["bend",Vector3(-1.53,1.61,7.8),Vector3(2.21,1.95,.75)],
	["stairs",Vector3(3.85,1.63,.87),Vector3(2.83,3.22,-9.7)],
	["shrine",Vector3(1.68,2.9,-6.1),Vector3(3.19,4.2,-17.2)],
	["return",Vector3(3.24,3.04,-5.8),Vector3(1.25,1.34,6.6)]]
const HEIGHT=1.28
var paint=Paint.mid_palette()
var stone=Paint.make("tile",1.38,Color(1.18,1.14,1.05),.8)
var earth=Paint.make("stone",3.7,Color(.62,.64,.57),.86)
var red:=StandardMaterial3D.new()
var halo:=ShaderMaterial.new()
var paper:=StandardMaterial3D.new()
var camera:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var env:=Environment.new()
var lights:=Node3D.new()
var walker:=CharacterBody3D.new()
var night:=false
var recording:=false
var index:=0
var dice:=RandomNumberGenerator.new()
var batches:={}
var foliage=Foliage.new()
var tree_maker=TreeMaker.new()

const Mist=preload("res://addons/local_fog/bank.gd")
const Surface=preload("lane_surfaces.gdshader")
const REST_PHASE=4.2
const LAMP_ENERGY=1.62
const SHADE_ENERGY=.89
const HANG=.52
var pendulums: Array[Node3D]=[]
var sky_material:=ShaderMaterial.new()
var phase:=REST_PHASE
var frozen:=false
var banks: Array[Node3D]=[]
var flames: Array[OmniLight3D]=[]
var shades: Array[StandardMaterial3D]=[]
var halos: Array[ShaderMaterial]=[]
var blooms: Array[MeshInstance3D]=[]
var positions:=PackedVector4Array()
var plinths: Array[ShaderMaterial]=[]
var plaster: Array[ShaderMaterial]=[]
var stair_stone: ShaderMaterial

func surfaces():
	var noise:=FastNoiseLite.new()
	noise.seed=2704
	noise.frequency=.054
	noise.fractal_octaves=4
	var field:=noise.get_seamless_image(512,512)
	field.generate_mipmaps()
	var mask:=ImageTexture.create_from_image(field)
	sky_material.set_shader_parameter("clouds",mask)
	for i in 3:
		var mat:=ShaderMaterial.new()
		mat.shader=Surface
		mat.set_shader_parameter("field",mask)
		mat.set_shader_parameter("paving",i==2)
		mat.set_shader_parameter("base_height",HEIGHT if i==1 else 0.)
		mat.set_shader_parameter("brush",Paint.PAINT.plaster if i==2 else Paint.PAINT.tile)
		if i==2: paint.slab=mat
		else:
			plinths.append(mat)
			var lime:ShaderMaterial=mat.duplicate()
			lime.set_shader_parameter("washed_lime",true)
			lime.set_shader_parameter("brush",Paint.PAINT.plaster)
			plaster.append(lime)
	stair_stone=plinths[0].duplicate()
	stair_stone.set_shader_parameter("stair_edge",true)
	earth.set_shader_parameter("wetness",.57)

func mist(pos:Vector3,extent:Vector3,density:float,tilt:=0.):
	var bank=Mist.new()
	bank.position=pos
	bank.size=extent
	bank.rotation.x=tilt
	bank.density=density
	bank.clear_radius=1.24
	bank.scale_m=2.8
	bank.wind=Vector2(.18,-.054)
	bank.day_amount=.52
	bank.day_color=Color("949d9b")
	bank.night_color=Color("475e70")
	bank.noise_seed=137+banks.size()*31
	bank.phase=REST_PHASE
	bank.frozen=true # All motion is driven by the same clock as the lanterns.
	add_child(bank)
	banks.append(bank)

func animate_at(seconds:float):
	phase=seconds
	for bank in banks:
		bank.phase=seconds
	for i in flames.size():
		# A passing gust reaches the housings at slightly different times.
		var pivot:=pendulums[i]
		var wind:=seconds+.095*pivot.position.z
		var gust:=pow(maxf(0.,sin(wind*1.36+.7)),4.)
		var t:=seconds*(1.+i*.037)+i*4.61
		var roll:=(.103+.135*gust)*sin(t*3.82)+.039*sin(1.54*wind)
		pivot.rotation=Vector3(.074*sin(2.91*t+.8),0.,roll)
		if not night: continue
		var center:=pivot.transform*(Vector3.DOWN*HANG)
		var flutter:=.98+.111*sin(4.23*t)+.067*sin(8.11*t+.13)+.031*sin(16.4*t)
		var power:=flutter-.34*gust
		var flame:=center+Vector3(.045*sin(7.3*t),-.33+.039*sin(6.*t),.025*cos(5.*t))
		flames[i].position=flame
		flames[i].light_energy=LAMP_ENERGY*power
		flames[i].light_color=Color("ff7736").lerp(Color("ffb961"),clampf(power-.38,0.,1.))
		shades[i].emission_energy_multiplier=SHADE_ENERGY*power
		halos[i].set_shader_parameter("power",power)
		blooms[i].position=center
		positions[i]=Vector4(center.x,center.y,center.z,power)
	paint.slab.set_shader_parameter("lamps",positions)

func _process(delta:float):
	if not recording and not frozen:
		animate_at(phase+delta)

func box(p:Vector3,size:Vector3,mat:Material,solid:=false,basis3:=Basis.IDENTITY):
	if not batches.has(mat): batches[mat]=[]
	batches[mat].append(Transform3D(basis3.scaled_local(size),p))
	if solid:
		var body:=StaticBody3D.new()
		var shape:=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=size
		body.transform=Transform3D(basis3,p)
		body.add_child(shape)
		add_child(body)

func finish_boxes():
	for mat in batches:
		var view:=MultiMeshInstance3D.new()
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		var mesh:=BoxMesh.new()
		mesh.material=mat
		batch.mesh=mesh
		batch.instance_count=batches[mat].size()
		for j in batch.instance_count:
			batch.set_instance_transform(j,batches[mat][j])
		view.multimesh=batch
		add_child(view)
	batches.clear()

func house(style:int,pos:Vector3,yaw:float,seed_id:int,lit:=false):
	var h=House.new()
	h.style=style
	h.apply_preset()
	h.position=pos
	h.rotation.y=yaw
	h.mid_poly=true
	h.crafted_facade=true
	h.household_details=true
	h.seed_value=seed_id
	h.decay=.22+.051*(seed_id%9)
	h.weathering=.44+.05*(seed_id%7)
	h.timber=paint.post
	h.trim=paint.beam
	h.plaster=paint.lime
	h.stone_base=plinths[int(pos.y>0.)]
	h.exterior_only=true
	h.open_door=false
	if lit: h.window_paper=paper
	var roof=Roof.new()
	roof.auto_fit=true
	roof.form=[0,2,1,2][style]
	roof.crown=style+1
	roof.gable_finish=paint.lime
	roof.rise=[1.73,2.,1.39,2.55][style]
	roof.overhang=.8
	roof.tiles=paint.tile
	roof.wood=paint.beam
	roof.mid_poly=true
	h.add_child(roof)
	add_child(h)

func path(points:Array,width:float,stairs:=false):
	var lane=Path.new()
	lane.curve=Curve3D.new()
	for point in points: lane.curve.add_point(point)
	lane.width=width
	lane.join_paths=false
	lane.mid_poly=true
	lane.stairs=stairs
	lane.slab_length=.48 if stairs else .65
	lane.curb_height=.02
	lane.stone=paint.slab
	add_child(lane)

func wall(a:Vector3,b:Vector3,h:float):
	var axis:Vector3=(b-a).normalized()
	var rot:=Basis(axis,Vector3.UP,axis.cross(Vector3.UP))
	var length:=a.distance_to(b)
	var p:=(a+b)/2.
	var base:=plinths[int(a.y>0.)]
	box(p+Vector3.UP*h*.5,Vector3(length,h,.31),plaster[int(a.y>0.)],true,rot)
	box(p+Vector3.UP*.26,Vector3(length,.52,.38),base,false,rot)
	box(p+Vector3.UP*(h+.06),Vector3(length+.21,.17,.57),paint.tile,false,rot)
	var n:=ceili(length/.215)
	for i in n:
		var q:=a+axis*(i+.5)*length/n+Vector3.UP*(h+.15)
		for s in [-1,1]:
			box(q+rot.z*.17*s,Vector3(.135,.092,.41),paint.tile,false,rot*Basis(Vector3.RIGHT,.27*s))
	for end in [a,b]:
		box(end+Vector3.UP*h*.5,Vector3(.48,h+.12,.48),base,true)
		box(end+Vector3.UP*(h+.17),Vector3(.63,.23,.63),paint.tile)

func hanging_part(pivot:Node3D,y:float,size:Vector3,mat:Material):
	var part:=MeshInstance3D.new()
	part.mesh=BoxMesh.new()
	part.mesh.size=size
	part.mesh.material=mat
	part.position.y=y-HANG
	pivot.add_child(part)

func lamp(p:Vector3,pole:=false):
	var pivot:=Node3D.new()
	pivot.position=p+Vector3.UP*HANG
	add_child(pivot)
	pendulums.append(pivot)
	var shade:StandardMaterial3D=red.duplicate()
	shades.append(shade)
	positions.append(Vector4(p.x,p.y,p.z,1.))
	if pole:
		box(p+Vector3(0,-.92,-.48),Vector3(.109,3.,.109),paint.post,true)
		box(p+Vector3(0,.52,-.32),Vector3(.13,.12,.94),paint.beam)
		box(p+Vector3(0,-2.24,-.48),Vector3(.32,.35,.32),stone)
	hanging_part(pivot,.415,Vector3(.028,.21,.028),paint.beam)
	for j in range(-3,4):
		var r:=.27-.011*j*j
		var ring:=CylinderMesh.new()
		ring.radial_segments=12
		ring.height=.085
		ring.top_radius=r-.009*j
		ring.bottom_radius=r+.009*j
		ring.material=shade
		var part:=MeshInstance3D.new()
		if j%2==0:
			var rib:=CylinderMesh.new()
			rib.top_radius=r+.004
			rib.bottom_radius=r+.004
			rib.radial_segments=12
			rib.height=.012
			rib.material=paint.beam
			var rim:=MeshInstance3D.new()
			rim.mesh=rib
			rim.position.y=j*.085-HANG
			pivot.add_child(rim)
		part.mesh=ring
		part.position.y=j*.085-HANG
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(part)
	for s in [-1,1]:
		hanging_part(pivot,.304*s,Vector3(.3,.064,.3),paint.beam)
	hanging_part(pivot,-.47,Vector3(.057,.29,.057),red)
	var glow:=OmniLight3D.new()
	glow.position=p+Vector3.DOWN*.34
	glow.light_color=Color("ffac58")
	glow.light_energy=1.85
	glow.omni_range=4.95
	lights.add_child(glow)
	flames.append(glow)
	var bloom:=MeshInstance3D.new()
	bloom.mesh=QuadMesh.new()
	bloom.mesh.size=Vector2(2.55,2.55)
	halos.append(halo.duplicate())
	bloom.material_override=halos.back()
	bloom.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bloom.position=p
	lights.add_child(bloom)
	blooms.append(bloom)

func tree_at(pos:Vector3,kind:int,factor:float):
	var tree:=MeshInstance3D.new()
	tree.mesh=foliage.finish(tree_maker.build(kind,dice.randi_range(10,9980),245),kind)
	tree.position=pos
	tree.scale=Vector3.ONE*factor
	tree.rotation.y=dice.randf()*TAU
	add_child(tree)

func skyline():
	# Two overlapping ridge lines in world space. Fog separates them from the roofs.
	for side in [-1,1]:
		for layer in 2:
			var rock:=StandardMaterial3D.new()
			rock.cull_mode=BaseMaterial3D.CULL_DISABLED
			rock.albedo_color=Color("354945" if layer==0 else "637773")
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var prev:=Vector3.ZERO
			for j in 89:
				var x:=1.87*(j-44)
				var h:=14.+layer*10.+sin(x*.132+side+layer)*4.5+cos(x*.303+layer)*2.+dice.randf_range(-1.26,1.26)
				var p:=Vector3(x,h,side*(40.+layer*15.+cos(.2*x)*3.5))
				if j>0:
					var f:=Vector3(p.x,-1.,p.z-side*9.)
					var g:=Vector3(prev.x,-1.,prev.z-side*9.)
					for pt in [prev,p,f,prev,f,g]: st.add_vertex(pt)
				prev=p
			st.generate_normals()
			var ridge:=MeshInstance3D.new()
			ridge.mesh=st.commit()
			ridge.material_override=rock
			ridge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(ridge)

func dressing():
	var grass:=StandardMaterial3D.new()
	grass.albedo_color=Color("56603c")
	var flax:=StandardMaterial3D.new()
	flax.albedo_color=Color("a38d53")
	var faded:=StandardMaterial3D.new()
	faded.albedo_color=Color("812825")
	for group in [[Vector3(-3.6,0,1.67),Vector3(.4,0,1.67)],[Vector3(5.32,0,4.45),Vector3(5.32,0,-.67)],[Vector3(-3.9,0,6.1),Vector3(-3.68,0,8.1)],[Vector3(3.29,0,10.32),Vector3(3.29,0,15.62)],[Vector3(6.72,HEIGHT,-6.42),Vector3(6.72,HEIGHT,-14.24)],[Vector3(-.73,HEIGHT,-5.84),Vector3(-.24,HEIGHT,-5.54)]]:
		for i in 14:
			var p:Vector3=group[0].lerp(group[1],dice.randf())+Vector3(dice.randf_range(-.18,.18),0,dice.randf_range(-.17,.17))
			if i%4==0:
				box(p,Vector3(.27,.19,.33),stone,false,Basis(Vector3.UP,dice.randf()*PI)*Basis(Vector3.RIGHT,.29))
			for j in 9:
				var rot:=Basis(Vector3.UP,dice.randf()*TAU)*Basis(Vector3.RIGHT,dice.randf_range(.17,1.19))
				var h:=dice.randf_range(.14,.49)
				box(p+rot.y*h*.5,Vector3(.027,h,.013),grass if j%3 else flax,false,rot)
	# Votive strips hang on a shallow V between two supports behind the wall.
	for side in [-1,1]:
		var x:float=-2.+side*1.69
		box(Vector3(x,2.43,.04),Vector3(.065,4.86,.066),paint.beam)
		box(Vector3(-2.+side*.845,4.549,.04),Vector3(1.81,.023,.023),paint.beam,false,Basis(Vector3.BACK,side*.319))
	for j in 8:
		var x:=dice.randf_range(-3.34,-.47)
		var p:=Vector3(x,3.71+absf(x+2.)*.33,.04)
		box(p,Vector3(.013,1.12,.012),paint.beam)
		box(p-Vector3.UP*.62,Vector3(.071,dice.randf_range(.36,.72),.021),faded,false,Basis(Vector3.BACK,dice.randf_range(-.21,.21)))
	for x in [-3.3,3.3]:
		tree_at(Vector3(x,0,24.),0,1.45)
	# Close side alleys between the shells while keeping the central route clear.
	wall(Vector3(3.96,0,7.95),Vector3(3.88,0,9.65),1.81)
	wall(Vector3(3.6,0,18.75),Vector3(3.73,0,17.87),1.72)
	wall(Vector3(-3.6,0,18.75),Vector3(-3.95,0,17.8),1.72)
	wall(Vector3(-1.14,HEIGHT,-15.04),Vector3(-1.33,HEIGHT,-17.22),1.83)
	wall(Vector3(7.21,HEIGHT,-15.46),Vector3(7.33,HEIGHT,-17.21),1.69)
	for x in [-3.3,3.3]:
		box(Vector3(x,1.2,21.65),Vector3(.31,2.4,.36),paint.post,true)
	box(Vector3(0,2.97,21.7),Vector3(7.39,.28,.68),paint.beam)
	box(Vector3(0,3.16,21.7),Vector3(7.61,.17,.91),paint.tile)

func build():
	dice.seed=412
	paint.post.set_shader_parameter("pigment_scale",Vector3(.84,.86,.88))
	paint.lime.set_shader_parameter("pigment_scale",Vector3(.75,.78,.75))
	paint.tile.set_shader_parameter("pigment_scale",Vector3(.74,.84,.94))
	box(Vector3(0,-.23,0),Vector3(95,.4,96),earth,true)
	box(Vector3(0,.61,-23.5),Vector3(60,1.28,37),earth,true)
	path([Vector3(0,0,22),Vector3(-.24,0,12),Vector3(0,0,7),Vector3(.86,0,5.1),Vector3(2.81,0,3.18),Vector3(3.4,0,1.72),Vector3(3.4,0,-1)],3.37)
	path([Vector3(3.4,0,-1),Vector3(3.4,HEIGHT,-5)],3.45,true)
	path([Vector3(3.4,HEIGHT,-5),Vector3(3.18,HEIGHT,-10),Vector3(2.72,HEIGHT,-17)],3.5)
	house(1,Vector3(-7.88,0,12.8),PI/2,51,true)
	house(2,Vector3(6.22,0,13.75),-PI/2,93)
	house(0,Vector3(-7.54,0,1.34),PI/2,20)
	house(0,Vector3(9.4,0,3.3),-PI/2,42)
	house(3,Vector3(2.76,HEIGHT,-21.2),0.,73,true)
	house(2,Vector3(-3.7,HEIGHT,-10.95),PI/2,38)
	house(0,Vector3(10.2,HEIGHT,-11.),-PI/2,19)
	wall(Vector3(-4.53,0,1.2),Vector3(1.09,0,1.2),2.47)
	wall(Vector3(1.09,0,1.2),Vector3(1.09,0,-5),2.47)
	wall(Vector3(5.66,0,-5),Vector3(5.66,0,4.6),2.08)
	wall(Vector3(5.66,0,4.6),Vector3(3.96,0,7.95),2.08)
	wall(Vector3(-4.5,0,6.04),Vector3(-3.9,0,7.57),1.67)
	for x in [1.38,5.42]:
		for j in 9:
			var h:float=HEIGHT*(j+1)/9.
			box(Vector3(x,h*.5+.16,-1.22-j*4./9.),Vector3(.4,h+.32,.45),stair_stone,true)
		for j in [0,4,8]:
			box(Vector3(x,HEIGHT*(j+1)/9.+.52,-1.22-j*4./9.),Vector3(.33,1.1,.33),stair_stone,true)
	for x in [-3.6,3.6]:
		wall(Vector3(x,0,18.75),Vector3(x,0,22.),2.44)
	wall(Vector3(-3.6,0,22.),Vector3(3.6,0,22.),3.)
	wall(Vector3(-1.13,HEIGHT,-6.33),Vector3(.61,HEIGHT,-5.32),1.91)
	wall(Vector3(5.96,HEIGHT,-5.32),Vector3(7.22,HEIGHT,-6.35),2.22)
	# Recessed circular lattice on the blind wall.
	var centre:=Vector3(-1.57,1.54,1.39)
	for i in 24:
		var turn:=Basis(Vector3.BACK,i*TAU/24.)
		box(centre+turn.y*.71,Vector3(.207,.088,.08),paint.beam,false,turn)
	for j in range(-3,4):
		var d:=sqrt(.49-pow(j*.192,2.))*2.
		box(centre+Vector3(.192*j,0,0),Vector3(.041,d,.05),paint.post)
		box(centre+Vector3(0,.192*j,0),Vector3(d,.041,.05),paint.post)
	for p in [Vector3(-2.26,2.4,15.54),Vector3(2.7,2.4,9.3),Vector3(.83,2.4,2.23),Vector3(5.14,3.68,-5.44),Vector3(.44,3.68,-12.24),Vector3(5.13,3.68,-15.74)]:
		lamp(p,true)
	tree_maker.tag_parts=true
	foliage.edge_density=.57
	tree_at(Vector3(-1.88,0,-1.86),1,1.09)
	tree_at(Vector3(5.4,0,7.5),2,.93)
	tree_at(Vector3(7.96,HEIGHT,-5.44),0,1.13)
	tree_at(Vector3(-2.94,HEIGHT,-16.04),3,.84)
	for i in 16:
		tree_at(Vector3((i%2*2-1)*dice.randf_range(16.,20.),0,21-i*2.85),0,dice.randf_range(1.48,2.4))
	for i in 10:
		tree_at(Vector3(i*4.8-18,HEIGHT,-31.),0,dice.randf_range(1.2,1.97))
	for i in 470:
		var z:=dice.randf_range(-16.,20.)
		if z<1. and z> -5.2: continue
		var pos:=Vector3((3.3 if z<0 else 0.)+dice.randfn(0.,1.64),1.316 if z<0 else .036,z)
		box(pos,Vector3(dice.randf_range(.058,.14),.006,.043),paint.beam if i%3 else paint.post,false,Basis(Vector3.UP,dice.randf()*TAU))
	skyline()
	dressing()
	finish_boxes()

func lighting(dark:bool):
	night=dark
	lights.visible=dark
	sky_material.set_shader_parameter("night",dark)
	env.ambient_light_color=Color("667991" if dark else "abb5b7")
	env.ambient_light_energy=.19 if dark else .57
	env.fog_density=.028 if dark else .023
	env.fog_light_color=Color("111c28" if dark else "818a88")
	sun.rotation_degrees=Vector3(-53,31,0) if dark else Vector3(-64,-29,0)
	sun.light_color=Color("829ec1" if dark else "cdd6da")
	sun.light_energy=.14 if dark else .24
	sun.shadow_opacity=.69 if dark else .22
	sun.light_specular=.46 if dark else .19
	for shade in shades: shade.emission_enabled=dark
	for bank in banks: bank.apply_weather(0. if dark else 1.,0.)
	paint.slab.set_shader_parameter("night",dark)
	animate_at(phase)
	paper.emission_enabled=dark

func viewpoint(i:int):
	index=i
	walker.position=VIEWS[i][1]-Vector3.UP*1.60
	walker.velocity=Vector3.ZERO
	camera.look_at(VIEWS[i][2])

func _ready():
	halo.shader=Shader.new()
	halo.shader.code="""
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, fog_disabled;
uniform float power=1.;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float d=length(UV-.5);
	ALBEDO=vec3(1.,.29,.055);
	ALPHA=.52*power*pow(max(0.,1.-2.*d),3.);
}
"""
	red.albedo_color=Color("b52714")
	red.emission=Color("e95414")
	red.emission_energy_multiplier=.9
	paper.albedo_color=Color("aa8656")
	paper.emission=Color("e59348")
	paper.emission_energy_multiplier=.32
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky_material.shader=preload("lane_sky.gdshader")
	env.sky.sky_material=sky_material
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled=true
	env.fog_sky_affect=.28
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=42.
	add_child(sun)
	add_child(lights)
	surfaces()
	build()
	mist(Vector3(-.53,.41,11.72),Vector3(8.,1.21,10.8),.091)
	mist(Vector3(1.35,.51,3.64),Vector3(8.,1.49,6.2),.136)
	mist(Vector3(3.5,1.08,-3.21),Vector3(5.5,1.24,6.),.104,.31)
	mist(Vector3(3.24,1.78,-12.7),Vector3(12.,1.38,10.),.085)
	add_child(walker)
	var collider:=CollisionShape3D.new()
	collider.shape=CapsuleShape3D.new()
	collider.shape.radius=.29
	collider.shape.height=1.75
	collider.position.y=.875
	walker.add_child(collider)
	walker.floor_snap_length=.31
	walker.add_child(camera)
	camera.position.y=1.60
	camera.environment=env
	camera.fov=60.
	lighting(false)
	viewpoint(0)
	var out:=OS.get_environment("LANE_OUT")
	if out.is_empty(): return
	recording=true
	DirAccess.make_dir_recursive_absolute(out)
	for j in 5: await get_tree().process_frame
	if OS.get_environment("LANE_FILM")=="1":
		viewpoint(1)
		lighting(true)
		for j in 72:
			animate_at(REST_PHASE+j/18.)
			await RenderingServer.frame_post_draw
			var still:=get_viewport().get_texture().get_image()
			if still.save_png(out.path_join("%03d.png"%j))!=OK:
				get_tree().quit(1)
				return
		get_tree().quit()
		return
	var records:={}
	for i in VIEWS.size():
		viewpoint(i)
		for period in ["day","night"]:
			lighting(period=="night")
			for j in 2: await RenderingServer.frame_post_draw
			var key:String=VIEWS[i][0]+"-"+period
			var frame:=get_viewport().get_texture().get_image()
			if frame.save_png(out.path_join(key+".png"))!=OK:
				get_tree().quit(1)
				return
			records[key]=[str(camera.global_transform),camera.fov,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
			print(key," ",records[key][2])
	# Film the corner at fixed time offsets for deterministic motion comparisons.
	viewpoint(1)
	for j in 4:
		animate_at(REST_PHASE+[.24,.61,1.34,5.9][j])
		for k in 2: await RenderingServer.frame_post_draw
		var frame:=get_viewport().get_texture().get_image()
		if frame.save_png(out.path_join("motion%d.png"%j))!=OK:
			get_tree().quit(1)
			return
	FileAccess.open(out.path_join("views.json"),FileAccess.WRITE).store_string(JSON.stringify(records,"  "))
	get_tree().quit()

func _input(event):
	if recording: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F: frozen=not frozen
		if event.keycode==KEY_R: animate_at(REST_PHASE)
		if event.keycode==KEY_N: lighting(not night)
		if event.keycode>=KEY_1 and event.keycode<=KEY_5: viewpoint(event.keycode-KEY_1)
		if event.keycode==KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		camera.rotation.y-=event.relative.x*.003
		camera.rotation.x=clampf(camera.rotation.x-event.relative.y*.003,-1.32,1.32)

func walk(direction:Vector3,delta:float):
	walker.velocity.x=direction.x*3.45
	walker.velocity.z=direction.z*3.45
	walker.velocity.y-=18.*delta
	walker.move_and_slide()

func _physics_process(delta):
	if recording: return
	var v:=Vector3(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),0,int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	walk(v.normalized().rotated(Vector3.UP,camera.rotation.y),delta)
