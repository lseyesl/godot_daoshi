extends SceneTree
## Run with --resolution 384x384 in a graphical environment.
const Library=preload("res://addons/material_library/library.gd")
const Studio=preload("res://addons/material_library/studio.gd")
var lib:=Library.new()
var rig:=Studio.new()
var failures:=0
func _initialize():call_deferred("run")

func sample(id:String,values:Dictionary,state:=0):
	var item=lib.presets[id].duplicate(false)
	item.parameters=item.parameters.duplicate()
	item.parameters.merge(values,true)
	rig.preview(item,1 if state else 0,23,false,state)
	# Provide a real vertex colour when measuring its contribution.
	var sphere=rig.props.get_child(0)
	var arrays=sphere.mesh.get_mesh_arrays()
	var colors:=PackedColorArray()
	colors.resize(arrays[Mesh.ARRAY_VERTEX].size())
	colors.fill(Color(.72,.84,.86))
	arrays[Mesh.ARRAY_COLOR]=colors
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	sphere.mesh=mesh
	for i in 2:await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()

func run():
	root.add_child(rig)
	var defaults:={}
	for id in Library.BUILTINS:
		defaults[id]=await sample(id,{})
		if defaults[id].is_empty():failures+=1
		print("Rendered ",id," ",hash(defaults[id]))
	var params={"blend":0.,"relief":0.,"rough":.15,"metres":.83,"angle":80.,"shift":Vector2(.28,.12),
		"mapping":0,"tint":Color("995624"),"wet":.76,"moss":.9,"wear":1.,"aging":1.,
		"variation":32,"vertex_mix":0.,"stain":1.,"damage":0.,"puddle":0.}
	for key in params:
		var id:="plaster_damaged" if key=="damage" else "stone_paving"
		var state:=1 if key=="puddle" else 0
		var a:PackedByteArray=await sample(id,{},1) if state else defaults[id]
		var b:PackedByteArray=await sample(id,{key:params[key]},state)
		var delta:=0
		for i in a.size():delta+=int(a[i]!=b[i])
		print(key," changed bytes ",delta)
		if delta==0:failures+=1
	var again=await sample("wood_aged",{})
	if again!=defaults.wood_aged:failures+=1
	print("Pixel parameter failures ",failures)
	rig.free()
	quit(int(failures>0))
