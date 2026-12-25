extends SceneTree
## Run after actor_lod.py. Import only geometry from the temporary files.
## Bone indices, skin binds, clips and helper bones come from the shipping rig.
const SOURCES=["shen-zhao","spirits/innkeeper/keeper","townsfolk/scholar","townsfolk/elder",
	"spirits/faces/ferry-worker","spirits/faces/paper-artisan","spirits/faces/temple-keeper",
	"townsfolk/physician","townsfolk/butcher","townsfolk/trader","townsfolk/embroiderer"]
const OUT="res://assets/actors_runtime/"
func _initialize():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var args=OS.get_cmdline_user_args()
	for path in SOURCES:
		if args.size()>1 and path not in args.slice(1):continue
		if not bake(path,OS.get_cmdline_user_args()[0]):
			push_error("Could not pack "+path)
			quit(1)
			return
	quit()

func bake(path:String,folder:String)->bool:
	var id=path.get_file()
	var root_node=load("res://assets/"+path+".glb").instantiate()
	var face="InnkeeperFace" if id=="keeper" else "SpiritFace"
	var rig=root_node.find_child("Skeleton3D",true,false)
	var skin=root_node.find_child(face,true,false).skin
	var meshes={face:[], "Wardrobe":[]}
	if id=="shen-zhao":
		for key in ["Bell","Shoe0","Shoe1","Hair Coil"]:meshes[key]=[]
	var bounds={}
	for part in root_node.find_children("*","MeshInstance3D",true,false):
		assert(part.skin==skin and part.transform.is_equal_approx(Transform3D.IDENTITY))
		var group=String(part.name) if meshes.has(String(part.name)) else "Wardrobe"
		var box=part.mesh.get_aabb()
		bounds[group]=bounds[group].merge(box) if bounds.has(group) else box
		part.free()
	if id=="shen-zhao":
		# The four spirit profiles only require rest transforms for retargeting.
		var reference=PackedScene.new()
		var rest=Node3D.new()
		var skeleton=rig.duplicate(0)
		rest.add_child(skeleton)
		skeleton.owner=rest
		assert(skeleton.get_bone_count()==rig.get_bone_count())
		var packed_rest=reference.pack(rest)
		rest.free()
		if packed_rest!=OK:return false
		if ResourceSaver.save(reference,OUT+"shen-rig.scn",ResourceSaver.FLAG_COMPRESS)!=OK:return false
	var totals=[]
	for level in 4:
		var document=GLTFDocument.new()
		var state=GLTFState.new()
		if document.append_from_file(folder.path_join(id+str(level)+".glb"),state)!=OK:return false
		var stage=document.generate_scene(state)
		var total=0
		for key in meshes:
			var sample=stage.find_child(key,true,false)
			if not sample:return false
			var mesh=sample.mesh
			if key==face and mesh.get_blend_shape_count()!=24:return false
			for j in mesh.get_surface_count():
				var mat=mesh.surface_get_material(j)
				if mat.albedo_texture and level==0:
					assert(mat.resource_name.begins_with("Paint"),mat.resource_name)
					var file:String=OUT+"paint/"+mat.resource_name.trim_prefix("Paint")+".png"
					mat.albedo_texture=load(file)
					assert(mat.albedo_texture!=null,file)
				if id=="shen-zhao" and key=="Wardrobe" and level==0 and mat.albedo_texture and mat.albedo_texture.get_width()==1536 and mesh.surface_get_format(j)&Mesh.ARRAY_FORMAT_TEX_UV2:
					mat=mat.duplicate()
					mat.resource_name="Blue-grey robe GNM"
					mesh.surface_set_material(j,mat)
				mat.vertex_color_use_as_albedo=true
				mat.metallic=0.
				mat.roughness=1.
				if level:
					mesh.surface_set_material(j,meshes[key][0].surface_get_material(j))
				total+=mesh.surface_get_array_index_len(j)/3
			meshes[key].append(mesh)
		totals.append(total)
		stage.free()
	# Store the two expensive tiers independently. Never reference these resources
	# directly in the PackedScene, or Godot would load them as dependencies.
	for level in 2:
		var bundle=Resource.new()
		for key in meshes:bundle.set_meta(key.replace(" ","_"),meshes[key][level])
		if ResourceSaver.save(bundle,OUT+id+"-"+str(level)+".res",ResourceSaver.FLAG_COMPRESS)!=OK:return false
	for key in meshes:
		var part=MeshInstance3D.new()
		part.name=key
		part.skin=skin
		part.mesh=meshes[key][2]
		part.set_meta("actor_lods",meshes[key].slice(2))
		part.set_meta("character_rest_bounds",bounds[key])
		rig.add_child(part)
		part.owner=root_node
		part.skeleton=".."
	root_node.set_meta("detail_id",id)
	if id!="shen-zhao":
		var finger=rig.find_bone("right_hand_middle_1")
		var hand=rig.find_bone("hand.R")
		assert(finger>=0 and hand>=0)
		root_node.set_meta("grip",(rig.get_bone_global_rest(hand).affine_inverse()*rig.get_bone_global_rest(finger)).origin*.87)
	add_trade(root_node,id)
	var packed=PackedScene.new()
	var ok=packed.pack(root_node)==OK and ResourceSaver.save(packed,OUT+id+".scn",ResourceSaver.FLAG_COMPRESS)==OK
	print(id," ",totals," ",rig.get_bone_count()," ",ResourceLoader.get_dependencies(OUT+id+".scn"))
	root_node.free()
	return ok

func add_trade(asset,id):
	var detail=preload("res://scripts/characters/actor_detail.gd").new()
	detail.name="Detail"
	detail.aabb=AABB(Vector3(-1.05,-.48,-.95),Vector3(2.1,2.72,1.9))
	asset.add_child(detail)
	detail.owner=asset
	if id=="shen-zhao":return
	var item=MeshInstance3D.new()
	item.name="TradeItem"
	# Auto-fit measures visible meshes before mounting. A hand prop at the
	# origin must not contribute to the capsule or sole reference.
	item.visible=false
	var model=preload("res://scenes/parts/joinery/timber.gd").new()
	if id=="elder":
		model.box(Vector3(0,-.50,0),Vector3(.03,.99,.03),"593424")
		model.box(Vector3(0,-.961,0),Vector3(.034,.078,.034),"372322")
		model.box(Vector3(0,-.085,0),Vector3(.037,.04,.037),"aa7946")
		model.box(Vector3(0,0,.023),Vector3(.041,.045,.153),"74432b")
		model.box(Vector3(0,-.012,.097),Vector3(.041,.063,.038),"91613a")
	elif id=="scholar":
		# Bamboo roller, paper, silk ties and dark end caps along local Z.
		for i in 12:
			var a=Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/12.)*.034
			var b=Vector3.RIGHT.rotated(Vector3.BACK,(i+1)*TAU/12.)*.034
			var dz=Vector3.BACK*.176
			model.quad(a-dz,b-dz,b+dz,a+dz,"ceb17e" if i%3 else "dec898")
			for sign in [-1,1]:
				model.quad(dz*sign,a+dz*sign,b+dz*sign,dz*sign,"ac854b")
		model.box(Vector3.ZERO,Vector3(.03,.03,.414),"593826")
		for z in [-.116,.116]:model.box(Vector3(0,0,z),Vector3(.068,.068,.015),"30485a")
	elif id=="ferry-worker":
		# Short river paddle with a tapered blade and two binding rings.
		model.box(Vector3(0,.19,0),Vector3(.037,1.30,.036),"80502f")
		model.box(Vector3(0,.84,0),Vector3(.135,.035,.043),"503324")
		for y in [-.20,-.23,.73,.76]:
			model.box(Vector3(0,y,0),Vector3(.044,.024,.044),"c49253")
		for side in [-1.,1.]:
			model.quad(Vector3(0,-.24,0),Vector3(.085*side,-.36,0),Vector3(.072*side,-.59,0),Vector3(0,-.61,0),"996039" if side>0 else "805132")
			model.box(Vector3(.05*side,-.469,0),Vector3(.009,.21,.014),"613924",-.04*side)
	elif id=="paper-artisan":
		# Pleated paper lamp with a bamboo frame and red tassel.
		for side in [-1,1]:
			model.box(Vector3(.04*side,-.052,0),Vector3(.009,.137,.009),"66452e",.67*side)
		for i in 8:
			var a=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.)*.10
			var b=Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/8.)*.10
			model.quad(a*.6+Vector3.DOWN*.10,b*.6+Vector3.DOWN*.10,b+Vector3.DOWN*.15,a+Vector3.DOWN*.15,"bd6835")
			model.quad(a+Vector3.DOWN*.15,b+Vector3.DOWN*.15,b*.65+Vector3.DOWN*.295,a*.65+Vector3.DOWN*.295,"e7bc79" if i%2 else "d99755")
			model.beam(a+Vector3.DOWN*.15,a*.65+Vector3.DOWN*.295,.007,.007,"8e3c29")
		for y in [-.1,-.295]:model.box(Vector3(0,y,0),Vector3(.118,.018,.118),"8e3428")
		model.box(Vector3(0,-.35,0),Vector3(.023,.10,.023),"af3523")
	elif id=="temple-keeper":
		model.box(Vector3.ZERO,Vector3(.026,.18,.026),"65432e")
		for j in 4:
			var r=.037+.013*j
			for i in 10:
				var a=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/10.)
				var b=Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/10.)
				var h=Vector3.DOWN*(.075+.033*j)
				model.quad(h+a*r,h+b*r,h+b*(r+.013)+Vector3.DOWN*.033,h+a*(r+.013)+Vector3.DOWN*.033,["c39553","95713b","766543","bd914d"][j])
		model.box(Vector3(0,-.21,0),Vector3(.031,.046,.031),"65432e")
	elif id=="physician":
		model.box(Vector3(0,-.082,0),Vector3(.162,.12,.105),"bd9b67",-.07)
		for x in [-.045,.045]:model.box(Vector3(x,-.08,0),Vector3(.008,.14,.112),"573626",-.07)
		model.box(Vector3(0,-.075,.057),Vector3(.044,.083,.005),"e1c58c")
		for y in [-.05,-.068,-.086]:model.box(Vector3(0,y,.061),Vector3(.022,.008,.004),"7b3023")
	elif id=="butcher":
		model.box(Vector3.ZERO,Vector3(.032,.16,.029),"633820")
		model.box(Vector3(0,-.077,0),Vector3(.048,.019,.041),"bc8a48")
		model.box(Vector3(-.039,-.188,0),Vector3(.117,.205,.014),"55595a")
		model.box(Vector3(-.097,-.188,0),Vector3(.013,.206,.009),"b4b7ac")
		for y in [.052,-.04]:model.box(Vector3(0,y,0),Vector3(.012,.01,.035),"cfa770")
	elif id=="trader":
		model.box(Vector3.ZERO,Vector3(.394,.019,.019),"784323")
		for i in 8:model.box(Vector3(.01*i,.012,0),Vector3(.004,.008,.021),"d8b56a")
		for side in [-1,1]:
			model.beam(Vector3(-.14,0,0),Vector3(-.14+.076*side,-.18,0),.006,.006,"795533")
		model.box(Vector3(-.14,-.18,0),Vector3(.165,.022,.124),"b38749")
		model.box(Vector3(.135,-.05,0),Vector3(.01,.1,.01),"613822")
		model.box(Vector3(.135,-.108,0),Vector3(.05,.073,.05),"524934")
	elif id=="embroiderer":
		# Lacquered silk bobbin. The hoop is already bound to the waist.
		model.box(Vector3.ZERO,Vector3(.034,.166,.034),"97532f")
		for side in [-1,1]:
			model.box(Vector3(0,.071*side,0),Vector3(.078,.013,.078),"ad7b46")
		for i in 10:model.box(Vector3(0,-.056+i*.012,0),Vector3(.061,.013,.061),"a73139" if i%2 else "ca5348")
		model.box(Vector3(-.03,-.121,0),Vector3(.008,.144,.008),"ab2331",-.17)
	else:
		# Indigo account book with thread binding, paper block and a title slip.
		model.box(Vector3(-.041,-.067,0),Vector3(.155,.205,.033),"d4b57d")
		for z in [-.02,.02]:model.box(Vector3(-.041,-.067,z),Vector3(.166,.216,.008),"253c4b")
		model.box(Vector3(-.07,-.062,.025),Vector3(.032,.116,.003),"dabf8d")
		for y in [-.032,-.051,-.07,-.089]:model.box(Vector3(-.07,y,.027),Vector3(.016,.01,.002),"553722")
		for y in [-.14,-.085,-.03,.02]:model.box(Vector3(.037,y,0),Vector3(.014,.007,.053),"ad8652")
	item.mesh=model.finish()
	item.mesh.surface_get_material(0).cull_mode=BaseMaterial3D.CULL_DISABLED
	detail.add_child(item)
	item.owner=asset
