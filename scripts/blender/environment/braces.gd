extends SceneTree
const Timber=preload("res://scenes/parts/joinery/timber.gd")

func _initialize():
	for id in ["ferry_waiting_shelter","watch_pavilion","market_gate"]:
		var wood=Timber.new()
		if id=="ferry_waiting_shelter":
			for side in [-1,1]:
				wood.box(Vector3(side*1.39,2.60,0),Vector3(.15,.19,3.93),"573320")
				wood.box(Vector3(0,2.52,side*1.66),Vector3(3.52,.22,.19),"673b25")
				for k in [-1,1]:
					var p=Vector3(1.56*side,2.37,k*1.66)
					wood.box(p,Vector3(.36,.18,.32),"6b442e")
					wood.beam(p,Vector3(1.18*side,2.78,1.52*k),.17,.17,"58321e")
					wood.box(Vector3(1.18*side,2.74,k*1.5),Vector3(.35,.14,.41),"805039")
		else:
			for z in [0.,-3.]:
				for x in [0.,3.]:
					var end=1. if x==0 else -1.
					wood.beam(Vector3(x,2.35,z),Vector3(x+end*.46,2.92,z),.112,.12,"7b4e30")
				wood.box(Vector3(1.5,3.02,z),Vector3(3.6,.17,.17),"562f20")
			for x in [0.,3.]:
				wood.box(Vector3(x,3.04,-1.5),Vector3(.19,.22,3.5),"633921")
		attach("res://scenes/buildings/"+id,".",wood.finish())
	var frame=Timber.new()
	for s in [-1,1]:
		frame.box(Vector3(.25*s,.16,0),Vector3(.138,.05,.57),"3f261d")
		frame.box(Vector3(.25*s,.45,0),Vector3(.12,.035,.52),"a07949")
		for i in 18:
			var a=TAU*i/18.
			frame.box(Vector3(.28*cos(a),.86+.28*sin(a),.304*s),Vector3(.022,.022,.019),"b48948",a)
	frame.box(Vector3(0,.35,0),Vector3(.48,.065,.07),"764331")
	attach("res://scenes/systems/town_clock","DrumPavilion/Drum",frame.finish())
	quit()

func attach(path,parent,mesh):
	var res=path+"_braces.res"
	assert(ResourceSaver.save(mesh,res,ResourceSaver.FLAG_COMPRESS)==OK)
	var file=path+".tscn"
	var text=FileAccess.get_file_as_string(file)
	if text.contains(res):return
	if parent!=".":
		text=text.replace("radial_segments = 12","radial_segments = 36")
	var ext='[ext_resource type="ArrayMesh" path="'+res+'" id="braces"]\n'
	text=text.insert(text.find("\n")+1,ext)
	var ix=text.find("\n[connection")
	if ix<0:ix=text.length()
	text=text.insert(ix,'\n[node name="Braces" type="MeshInstance3D" parent="'+parent+'"]\nmesh = ExtResource("braces")\n')
	FileAccess.open(file,FileAccess.WRITE).store_string(text)
	print("Fitted ",file)
