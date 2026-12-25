extends RefCounted
## Camera-specific dressing. Keep original collisions, anchors and room dimensions.
const Batch=preload("res://scripts/world/landscape_builder.gd")
var paper:Node3D
var joinery:Node3D
var leak:StandardMaterial3D
var latch:Node3D

func bind(town):
	var window=town.town.get_node("Architecture/wall_window4")
	paper=Batch.new()
	window.add_child(paper)
	# Behind the outer grille. The fourth beat briefly interrupts one paper light.
	paper.block(Vector3(1.58,1.83,.092),Vector3(.137,.354,.008),"301f19")
	paper.finish()
	paper.hide()

func furnish(guest):
	joinery=Batch.new()
	guest.add_child(joinery)
	joinery.hide()
	# Recess the original planks between matching jambs on the inside.
	for side in [-1.,1.]:
		joinery.block(Vector3(side*.61,1.24,3.78),Vector3(.32,2.5,.13),"432c20")
		joinery.block(Vector3(side*.48,1.2,3.69),Vector3(.062,2.4,.075),"281710")
		joinery.block(Vector3(side*.62,.17,3.68),Vector3(.32,.34,.12),"2e2421")
	joinery.block(Vector3(0,2.48,3.74),Vector3(1.73,.2,.21),"362219")
	for y in [.22,1.03,2.22]:
		joinery.block(Vector3(0,y,3.765),Vector3(.89,.08,.09),"301d16")
		for x in [-.37,.37]:
			joinery.block(Vector3(x,y,3.71),Vector3(.035,.035,.02),"aa7140")
	joinery.block(Vector3(.30,1.15,3.74),Vector3(.12,.16,.06),"c49751")
	latch=Batch.new()
	joinery.add_child(latch)
	latch.block(Vector3(.28,1.16,3.68),Vector3(.39,.047,.052),"392416")
	latch.block(Vector3(.125,1.16,3.65),Vector3(.04,.08,.05),"bd904f")
	latch.finish()
	# Folded bedding and a hanging bed valance leave the three nameplates clear.
	for i in 9:
		joinery.block(Vector3(-1.29,2.55,-2.66+i*.29),Vector3(.075,.28+.025*(i%3),.285),"672722" if i%2 else "51201c")
	for i in 2:
		joinery.block(Vector3(-2.14,.9+i*.07,-.65),Vector3(1.43,.07,.58),"535342" if i else "62604b")
	joinery.finish()
	leak=StandardMaterial3D.new()
	leak.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for vertical in [false,true]:
		var slit=MeshInstance3D.new()
		var mesh=BoxMesh.new()
		mesh.size=Vector3(.012,2.34,.012) if vertical else Vector3(.86,.022,.01)
		mesh.material=leak
		slit.mesh=mesh
		slit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		joinery.add_child(slit)
		slit.position=Vector3(.433,1.19,3.79) if vertical else Vector3(0,.036,3.79)

func show_room(enabled:bool,shake:=0.):
	if not joinery:return
	joinery.visible=enabled
	if enabled:
		leak.albedo_color=Color("da9551").lerp(Color("341d13"),shake)
		latch.position.y=.017*shake
