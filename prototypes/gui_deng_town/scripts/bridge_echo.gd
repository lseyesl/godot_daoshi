extends RefCounted
## The prints follow the visible sloping deck, independently of its simplified collider.
const FOOT := preload("res://assets/foley/creak.ogg")
const WOOD := preload("res://scripts/player.gd").STEPS
const BEATS := [.75,1.39,1.96,2.45,2.88,3.26,3.61]
var ORIGIN:Vector3
var span:Node3D
var elapsed := -1.
var count := 0
var spent := false
var marks: Array[MeshInstance3D] = []
var step: AudioStreamPlayer3D
var splash: AudioStreamPlayer3D
var caption := ""
var energy := 0.
var paper: StandardMaterial3D
var emission := 0.
var mount := Node3D.new()
var memory_tags := Node3D.new()

func setup(town) -> void:
	span = town.anchors.at("bridge.span")
	ORIGIN = span.to_global(Vector3(.38,0,-1.25))
	step = town.AUDIO.emitter(town,"CrossingSteps",ORIGIN,14.,4.)
	splash = town.AUDIO.emitter(town,"BridgeCreak",ORIGIN,15.,5.)
	splash.stream = FOOT
	splash.volume_db = -9.
	span.add_child(memory_tags)
	memory_tags.name = "BridgeMemory"
	span.add_child(mount)
	mount.name = "TagMount"
	piece(mount,Vector3(.04,2.32,-2.06),Vector3(.09,.046,.78),Color("663d24"))
	mount.hide()
	var deck = span.get_node("Visual")
	var surface: TriangleMesh = deck.mesh.generate_triangle_mesh()
	var inverse: Transform3D = deck.global_transform.affine_inverse()
	for i in BEATS.size():
		var side := 1. if i%2==0 else -1.
		var p := ORIGIN+span.global_basis*Vector3(.14+i*.50,0.,side*.125)
		var hit := surface.intersect_segment(inverse*(p+Vector3.UP*3.),inverse*(p+Vector3.DOWN))
		if hit.is_empty():
			push_error("Missing bridge tread "+str(i))
			continue
		var up: Vector3 = (inverse.basis.transposed()*hit.normal).normalized()
		if up.y<0.:up = -up
		var along := span.global_basis.x.slide(up).normalized()
		var mark := MeshInstance3D.new()
		mark.name = "WetPrint%d"%i
		mark.mesh = sole(side)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		town.add_child(mark)
		mark.global_transform = Transform3D(Basis(along,up,along.cross(up)).rotated(up,-.09*side),deck.global_transform*hit.position+up*.007)
		mark.hide()
		marks.append(mark)
	splash.global_position = marks.back().global_position+Vector3.DOWN*.4 if not marks.is_empty() else ORIGIN

func sole(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	st.set_material(mat)
	# Tapered cloth shoe with a dry arch, wet heel and broken glints at the toe.
	var outline := PackedVector2Array([
		Vector2(-.165,-.037),Vector2(-.13,-.06),Vector2(-.06,-.052),
		Vector2(-.012,-.036),Vector2(.046,-.06),Vector2(.126,-.064),
		Vector2(.173,-.035),Vector2(.18,.018),Vector2(.146,.059),
		Vector2(.076,.073),Vector2(-.025,.056),Vector2(-.116,.058),
		Vector2(-.164,.037)])
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		st.set_color(Color("0b1115d5"))
		st.add_vertex(Vector3.ZERO)
		for v in [a,b]:
			st.set_color(Color("243437c8"))
			st.add_vertex(Vector3(v.x,0.,v.y*side*.88))
		if i in [1,5,6,9]:
			st.set_color(Color("749394b5"))
			for v in [a,b,(a+b)*.446]:
				st.add_vertex(Vector3(v.x,.001,v.y*side*.88))
	for offset in [Vector3(-.19,0.,.046*side),Vector3(-.218,0.,-.032*side)]:
		st.set_color(Color("34565cce"))
		st.add_vertex(offset+Vector3.LEFT*.018)
		st.add_vertex(offset+Vector3(.014,0.,.013))
		st.add_vertex(offset+Vector3(.012,0.,-.012))
	return st.commit()

func piece(parent: Node3D, pos: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	box.material = material
	part.mesh = box
	part.position = pos
	parent.add_child(part)
	return part

func remember(town) -> void:
	for child in memory_tags.get_children():
		child.free()
	mount.show()
	var names: bool = town.inner.memory=="names"
	var number := 4 if names else 1
	for i in number:
		var length := .34+.036*(i%2) if names else .51
		var width := .092 if names else .175
		var pos := Vector3(.034,2.32-length*.5,-1.98+(i-1.5)*.123 if names else -1.98)
		var tag := piece(memory_tags,pos,Vector3(.012,length,width),Color("e7cc94") if names else Color("a92b20"))
		tag.rotation.x = -.057+.032*i
		for j in 4:
			var tint := Color("532e21") if names else Color("dfac61")
			piece(tag,Vector3(-.008,length*(.26-j*.109),.006*sin(j+i)),Vector3(.004,.012,width*(.32+.17*cos(i+2*j))),tint)
		piece(tag,Vector3(-.009,-length*.32,0.),Vector3(.004,.04,.039),Color("962e21") if names else Color("521912"))

func clear(town) -> void:
	if elapsed>=0. and is_instance_valid(town.hook_light):
		town.hook_light.light_energy = energy
	if paper:
		paper.emission_energy_multiplier = emission
		paper = null
	if town.echo_caption.text==caption:
		town.echo_caption.text = ""
	for mark in marks:
		mark.hide()
	step.stop()
	splash.stop()
	elapsed = -1.
	count = 0

func advance(town, delta: float, allowed: bool) -> void:
	var distance := ORIGIN.distance_to(town.player.global_position)
	if not town.clock.is_night() or not town.ritual_done or distance>8. or town.inner.age>=0.:
		if elapsed>=0.:
			clear(town)
		return
	if elapsed<0.:
		if not allowed or spent or distance>4.8 or marks.size()!=BEATS.size():
			return
		elapsed = 0.
		energy = town.hook_light.light_energy
		var lantern = town.hanging_lantern.get_node("Visual")
		paper = lantern.get_active_material(0).duplicate()
		lantern.set_surface_override_material(0,paper)
		emission = paper.emission_energy_multiplier
		caption = "灯下的石板，一块接一块地湿了。"
		if town.inner.memory=="names":
			caption = "桥柱上多了四张名签。"
		elif town.inner.memory=="words":
			caption = "桥灯是我挂的。"
		town.echo_caption.text = caption
	elapsed += delta
	while count<BEATS.size() and elapsed>=BEATS[count]:
		spent = true
		var mark := marks[count]
		mark.show()
		step.global_position = mark.global_position
		step.stream = WOOD[&"stone"][count%4]
		step.volume_db = -9.+count*.65
		step.pitch_scale = .84+count*.048
		step.play()
		count += 1
		if count==BEATS.size():
			splash.play()
	var dim := smoothstep(.3,3.65,elapsed)*(1.-smoothstep(4.1,5.8,elapsed))
	town.hook_light.light_energy = energy*(1.-.95*dim)
	paper.emission_energy_multiplier = emission*(1.-.99*dim)
	for i in count:
		marks[i].transparency = smoothstep(4.4+i*.13,6.4+i*.13,elapsed)
	if elapsed>=7.3:
		clear(town)
