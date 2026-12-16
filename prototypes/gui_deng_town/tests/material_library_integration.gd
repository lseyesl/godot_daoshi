extends SceneTree
const Lib=preload("res://addons/material_library/library.gd")
var failures:=0
func check(ok:bool,label:String):
	if not ok:
		failures+=1
		push_error(label)

func rendered(node,mat):
	for child in node.get_children(true):
		if child is MultiMeshInstance3D and child.multimesh.mesh.surface_get_material(0)==mat:return true
		if child is MeshInstance3D and child.mesh and child.mesh.surface_get_material(0)==mat:return true
		if rendered(child,mat):return true
	return false

func _initialize():call_deferred("run")
func run():
	var t=preload("res://examples/materials/material_courtyard.tscn").instantiate()
	root.add_child(t)
	var west=t.get_node("West")
	var east=t.get_node("East")
	var a=west.get_node("House")
	var b=east.get_node("House")
	var roof=a.get_node("Roof")
	var path=west.get_node("Drive")
	var f=west.get_node("Field")
	var g=east.get_node("Field")
	var w=west.get_node("Weather")
	w.set_process(false)
	for i in 4:await process_frame
	var lib=t.library
	var shared=b.timber
	check(a.timber==shared and a.plaster!=b.plaster,"shared fixed, distinct fields")
	var undo=UndoRedo.new()
	var new_mat=lib.get_material("wood_rough",{"aging":.85})
	undo.create_action("edit")
	undo.add_do_property(a,"timber",new_mat)
	undo.add_undo_property(a,"timber",shared)
	undo.commit_action()
	check(a.timber==new_mat and b.timber==shared,"local edit")
	undo.undo()
	check(a.timber==shared,"undo")
	undo.redo()
	undo.free()
	check(a.timber==new_mat and b.timber==shared,"redo")
	var values=[a.timber,a.plaster,roof.tiles,roof.wood,path.stone]
	for i in 20:
		a.bays=3 if i%2 else 1
		roof.rise=1.3+i*.01
		path.curve.set_point_position(1,Vector3(.01*i,0,9))
		await process_frame
		check(values==[a.timber,a.plaster,roof.tiles,roof.wood,path.stone] and f.materials.size()==2,"stable slots")
	for i in 3:await process_frame
	check(is_equal_approx(roof.span,a.bays*a.bay_width),"roof fit")
	for i in 5:check(rendered([a,a,roof,roof,path][i],values[i]),"actual material "+str(i))
	check(f.materials.has(path.stone) and not g.materials.has(path.stone),"field identity")
	var maps=path.stone.get_shader_parameter("weather_data")
	w.target_rain=1.
	for i in 50:w.advance(.1)
	var dip=f.to_global(Vector3(.75,0,2))
	var cover=f.to_global(Vector3(0,0,-1.93))
	var open=f.to_global(Vector3(-3,0,2))
	check(f.sample_world(open).r>f.sample_world(cover).r+.25 and f.puddle_world(dip)>.8 and f.puddle_world(open)<.01,"cover and depressions")
	check(path.stone.get_shader_parameter("surface_water")>.9 and east.get_node("Drive").stone.get_shader_parameter("surface_water")==0.,"west only")
	w.target_rain=0.
	for i in 9:w.advance(.1)
	check(path.stone.get_shader_parameter("rainfall").x==0. and w.surface_water>.8,"rain stops before drying")
	for i in 130:w.advance(.1)
	check(w.surface_water==0. and maps==path.stone.get_shader_parameter("weather_data"),"dry without rebake")
	f.set_surface_water(-1.)
	check(path.stone.get_shader_parameter("surface_water")==-1.,"static fallback")
	f.position.x+=1.
	f.rotation.y=.43
	for i in 3:await process_frame
	check(path.stone.get_shader_parameter("field_inverse").is_equal_approx(f.global_transform.affine_inverse()),"moved field")
	lib.apply(path,"stone","stone_paving",{},g)
	check(f.materials.size()==1 and g.materials.size()==2 and path.stone==east.get_node("Drive").stone,"rebind and reuse")
	lib.apply(path,"stone","stone_paving")
	check(g.materials.size()==2 and not g.materials.has(path.stone),"detach shared")
	lib.apply(path,"stone","stone_paving",{},f)
	t.propagate_notification(Node.NOTIFICATION_EDITOR_PRE_SAVE)
	var scene:=PackedScene.new()
	var file="user://ml_scene_%s.tscn"%OS.get_process_id()
	check(scene.pack(t)==OK and ResourceSaver.save(scene,file)==OK,"pack scene")
	t.propagate_notification(Node.NOTIFICATION_EDITOR_POST_SAVE)
	await process_frame
	t.free()
	check(Lib.Link.leases.is_empty(),"no leaked bindings")
	var restored=ResourceLoader.load(file,"",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.add_child(restored)
	for i in 4:await process_frame
	check(restored.get_node("West/House").timber.get_shader_parameter("aging")>.8 and restored.get_node("East/House").timber.get_shader_parameter("aging")==0.,"saved distinct timber")
	check(restored.get_node("West/Field").materials.has(restored.get_node("West/Drive").stone),"restored lease")
	restored.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("Material Library integration 20 rebuilds / weather / reopen failures ",failures)
	quit(int(failures>0))
