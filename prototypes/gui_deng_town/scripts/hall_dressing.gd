extends RefCounted

# Fixed offerings, backing and banners share the hillside's coloured block batches.
const CENTRE=Vector3(138.44,33.41,-27.)
const GOLD="a87c42"

static func build(hill):
	var back=CENTRE+Vector3(.72,.83,0)
	hill.block(back,Vector3(.12,2.65,3.54),"412322")
	for side in [-1,1]:
		hill.block(back+Vector3(-.08,0,1.72*side),Vector3(.17,2.73,.15),"241c19")
		hill.block(back+Vector3(-.16,0,1.58*side),Vector3(.04,2.55,.028),GOLD)
		hill.block(back+Vector3(-.1,side*1.24,0),Vector3(.2,.13,3.82),"281d1b")
		# Split hems and faded bands of the hanging cloth.
		var rail=CENTRE+Vector3(-.94,2.02,side*2.16)
		hill.block(rail,Vector3(.08,.08,.88),"6d472b")
		for strip in 5:
			var length=1.55+.17*sin(strip*12.7+side)+.07*strip
			var drop=rail+Vector3(.02*cos(strip*2.),0,(strip-2)*.116)
			hill.block(drop-Vector3.UP*length*.5,Vector3(.024,length,.119),"782d22" if strip%2 else "64241f")
			for y in [.16,length-.13]:
				hill.block(drop+Vector3(-.015,-y,0),Vector3(.01,.035,.119),GOLD)
		# Staggered memorial tablets on narrow side tables.
		var shelf=CENTRE+Vector3(.08,-.18,2.08*side)
		hill.block(shelf,Vector3(.7,.1,1.4),"482522")
		for z in [-.58,.58]:
			hill.block(shelf+Vector3(0,-.37,z),Vector3(.42,.7,.11),"39201d")
		for i in 5:
			var height=.45+.12*cos(i*3.)+.04*i
			var foot=shelf+Vector3(.055*(i%2),.05,(i-2)*.248)
			hill.block(foot+Vector3.UP*.05,Vector3(.29,.10,.226),"53301f")
			hill.block(foot+Vector3.UP*(.1+height*.5),Vector3(.09,height,.168),"201918")
			hill.block(foot+Vector3(-.053,.12+height*.53,0),Vector3(.012,height*.64,.033),"a07d48")
			hill.block(foot+Vector3(0,height+.12,0),Vector3(.105,.045,.195),GOLD)
		var candle=CENTRE+Vector3(-.31,0,.99*side)
		hill.block(candle+Vector3.UP*.046,Vector3(.18,.085,.18),"674426")
		hill.block(candle+Vector3.UP*.19,Vector3(.08,.226,.08),"9b3522")
		flame(hill,candle+Vector3.UP*.355)
	# Segmented gilt aureole, interrupted at the damaged upper right.
	for i in 32:
		if i in [3,4,18]:continue
		var angle=TAU*i/32.
		var radius=Vector3(0,cos(angle),sin(angle))
		var tangent=Vector3(0,-sin(angle),cos(angle))
		for r in [.77,.88]:
			var p=back+radius*r-Vector3.RIGHT*.095
			var scale=Vector3(.04,.04,r*.201)
			hill.stamp(hill.blocks[GOLD],Transform3D(Basis(Vector3.RIGHT,radius,tangent).scaled_local(scale),p))
		if i%2==0:
			var p=back+radius*1.055-Vector3.RIGHT*.09
			hill.stamp(hill.blocks[GOLD],Transform3D(Basis(Vector3.RIGHT,radius,tangent).scaled_local(Vector3(.04,.22,.029)),p))
	# Weathered deck boards on both overlooks. Keep the original alternating tints.
	for tint in ["675039","79593e"]:
		var mat=hill.blocks[tint].material.duplicate()
		mat.remove_meta("plain_block")
		mat.albedo_texture=preload("res://addons/environment_materials/textures/rough_wood.jpg")
		mat.albedo_color=Color("cdb196") if tint=="675039" else Color("e0c4a5")
		mat.roughness=.79
		mat.uv1_scale=Vector3(.62,.74,1.)
		hill.blocks[tint].material=mat

static func flame(hill,pos:Vector3):
	var wick=MeshInstance3D.new()
	var mesh=SphereMesh.new()
	mesh.radius=.036
	mesh.height=.116
	mesh.radial_segments=6
	mesh.rings=3
	var wax=StandardMaterial3D.new()
	wax.emission_enabled=true
	wax.emission=Color("ff9b3c")
	wax.emission_energy_multiplier=3.8
	mesh.material=wax
	wick.mesh=mesh
	wick.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hill.add_child(wick)
	wick.position=pos
