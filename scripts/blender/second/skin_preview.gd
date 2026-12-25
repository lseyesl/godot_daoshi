extends SceneTree
## Run against an imported game with --resolution 1200x300 --fixed-fps 60 -- OUTPUT
const FILES = ["shen-zhao","spirits/innkeeper/keeper","spirits/faces/ferry-worker",
	"spirits/faces/paper-artisan","spirits/faces/temple-keeper","townsfolk/trader",
	"townsfolk/butcher","townsfolk/elder","townsfolk/scholar","townsfolk/physician","townsfolk/embroiderer"]
func _initialize():
	call_deferred("run")

func run():
	var args = OS.get_cmdline_user_args()
	var dest = args[0]
	var profile = args.has("--shen")
	var collars = args.has("--collars")
	DirAccess.make_dir_recursive_absolute(dest)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.
	camera.position.z = 4
	camera.environment = Environment.new()
	var env = camera.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("c5bfb5")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e6ecff")
	env.ambient_light_energy = .72
	root.add_child(camera)
	var sun = DirectionalLight3D.new()
	root.add_child(sun)
	sun.rotation_degrees = Vector3(-35,-28,0)
	sun.light_color = Color("fff0d9")
	sun.light_energy = 1.03
	for mode in (["lit","flat","bare","jaw","turn","ears"] if profile else FILES):
		var file = "shen-zhao" if profile else mode
		var scene = load("res://assets/"+file+".glb")
		var sheet = Image.create_empty(1200,300,false,Image.FORMAT_RGB8)
		for k in 4:
			var obj = scene.instantiate()
			root.add_child(obj)
			for part in obj.find_children("*","MeshInstance3D",true,false) if profile else []:
				if mode=="bare" and (part.name.begins_with("Temple lock") or part.name.begins_with("Wisp")):part.hide()
				if mode in ["flat","bare"]:
					for j in part.mesh.get_surface_count():
						var mat=part.get_active_material(j).duplicate()
						mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
						part.set_surface_override_material(j,mat)
				if mode=="jaw" and part.mesh.get_blend_shape_count()>0:
					var jaw=part.find_blend_shape_by_name("jaw_drop")
					if jaw>=0:part.set_blend_shape_value(jaw,1.)
			var sk = obj.find_children("*","Skeleton3D",true,false)[0]
			var bone = "Head" if k<3 or profile or collars else "Hand.L"
			var idx = sk.find_bone(bone)
			if idx<0: idx=sk.find_bone(bone.to_lower().replace(".l",".L"))
			assert(idx>=0,bone)
			var focus = sk.to_global(sk.get_bone_global_rest(idx).origin)
			if profile: focus += Vector3(0,.008,.045)
			elif k<3: focus += Vector3(0,.036,.012)
			else: focus += Vector3(.006,.005,0)
			obj.rotation.y = deg_to_rad([0,-54,-90,54][k] if profile else [0,-78,78,-49][k])
			if mode=="ears":
				focus = sk.to_global(sk.get_bone_global_rest(idx).origin)+Vector3(0,.049,.012)
				obj.rotation.y=deg_to_rad([-90,90,-122,122][k])
			if mode=="turn":
				obj.rotation.y=0
				var pose=sk.get_bone_global_pose(idx)
				var yaw=deg_to_rad([-60,-35,35,60][k])
				pose.basis=Basis(Vector3.UP,yaw)*pose.basis
				sk.set_bone_global_pose(idx,pose)
			if collars:
				focus = sk.to_global(sk.get_bone_global_rest(idx).origin)+Vector3(0,-.025,.018)
				obj.rotation.y=deg_to_rad([0,-90,90,-50][k])
				if k==3:
					var pose=sk.get_bone_global_pose(idx)
					pose.basis=Basis(Vector3.RIGHT,deg_to_rad(24))*Basis(Vector3.UP,deg_to_rad(20))*pose.basis
					sk.set_bone_global_pose(idx,pose)
			obj.position = -(obj.basis*focus)
			camera.size = .38 if collars else .195 if mode=="ears" else .285 if profile else .32 if k<3 else .41
			await process_frame
			await RenderingServer.frame_post_draw
			var frame = root.get_texture().get_image()
			frame.convert(Image.FORMAT_RGB8)
			var cut = frame.get_region(Rect2i(450,0,300,300))

			sheet.blit_rect(cut,Rect2i(0,0,300,300),Vector2i(300*k,0))
			obj.free()
		assert(sheet.save_png(dest.path_join(mode.get_file()+".png"))==OK)
		if args.size()>1 and not args[1].begins_with("--"):
			var previous = Image.load_from_file(args[1].path_join(mode.get_file()+".png"))
			assert(previous and previous.get_size()==sheet.get_size())
			previous.convert(Image.FORMAT_RGB8)
			var pair = Image.create_empty(1200,606,false,Image.FORMAT_RGB8)
			pair.fill(Color("372e29"))
			pair.blit_rect(previous,Rect2i(0,0,1200,300),Vector2i.ZERO)
			pair.blit_rect(sheet,Rect2i(0,0,1200,300),Vector2i(0,306))
			assert(pair.save_png(dest.path_join(mode.get_file()+"-compare.png"))==OK)
		print(mode)
	quit()
