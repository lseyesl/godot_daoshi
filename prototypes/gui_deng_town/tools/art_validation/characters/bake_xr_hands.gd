extends SceneTree
## Rebuild from the same painted LOD0 and bind skeleton as third person.
const ROOT="res://assets/actors_runtime/"
func _initialize():
	var actor=load(ROOT+"shen-zhao.scn").instantiate()
	var rig=actor.find_children("*","Skeleton3D",true,false)[0]
	var near=load(ROOT+"shen-zhao-0.res")
	for side in ["left","right"]:
		var suffix=".L" if side=="left" else ".R"
		var wrist=rig.find_bone("Hand"+suffix)
		var frame=rig.get_bone_global_rest(wrist).affine_inverse()
		var hand=Skeleton3D.new()
		hand.name=side+"Palm"
		hand.add_bone("Wrist")
		var ids={"Hand"+suffix:0,"Forearm"+suffix:0,"Cuff"+suffix:0,"Sleeve"+suffix:0}
		for i in 3:ids[side+"_elbow_twist_"+str(i+1)]=0
		for digit in ["thumb","index","middle","ring","pinky"]:
			var parent=0
			for i in 3:
				var key=side+"_hand_"+digit+"_"+str(i+1)
				var bone=rig.find_bone(key)
				assert(bone>=0)
				var joint=hand.add_bone(key)
				hand.set_bone_parent(joint,parent)
				hand.set_bone_rest(joint,rig.get_bone_rest(bone))
				ids[key]=joint
				parent=joint
		var arm=hand.add_bone("Cuff")
		hand.set_bone_parent(arm,0)
		for key in ids:
			if ids[key]==0 and key!="Hand"+suffix:ids[key]=arm
		hand.set_bone_parent(hand.add_bone("UpperSleeve"),arm)
		hand.reset_bone_poses()
		var part=MeshInstance3D.new()
		part.name="HandAndCuff"
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hand.add_child(part)
		part.owner=hand
		part.mesh=ArrayMesh.new()
		part.skin=hand.create_skin_from_rest_transforms()
		var merged=[]
		merged.resize(Mesh.ARRAY_MAX)
		for key in ["SpiritFace","Wardrobe"]:
			var source=near.get_meta(key)
			var skin=actor.find_child(key,true,false).skin
			var surface=1 if key=="SpiritFace" else 3
			if key=="Wardrobe":ids["DEF."+side+"_arm"]=arm
			var elbow=frame*rig.get_bone_global_rest(rig.find_bone("Forearm"+suffix)).origin
			var data=extract(source,surface,frame,skin,ids,elbow.normalized())
			if key=="SpiritFace":
				preload("palm_reduce.gd").reduce(data,hand,side=="left")
			append_part(merged,data,key=="Wardrobe")
		part.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,merged)
		var paint=ShaderMaterial.new()
		paint.shader=preload("res://scripts/characters/xr_palm.gdshader")
		paint.set_shader_parameter("robe",near.get_meta("Wardrobe").surface_get_material(3).albedo_texture)
		part.mesh.surface_set_material(0,paint)
		print(side," merged ",merged[Mesh.ARRAY_INDEX].size()/3," triangles")
		var packed=PackedScene.new()
		var path=ROOT+"shen-"+side+".scn"
		if packed.pack(hand)!=OK or ResourceSaver.save(packed,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			push_error("Could not bake "+path)
			hand.free()
			actor.free()
			quit(1)
			return
		hand.free()
	actor.free()
	quit()

func extract(source,surface,frame,skin,ids,direction):
	var a=source.surface_get_arrays(surface)
	var out=[]
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX]=PackedVector3Array()
	out[Mesh.ARRAY_NORMAL]=PackedVector3Array()
	out[Mesh.ARRAY_BONES]=PackedInt32Array()
	out[Mesh.ARRAY_WEIGHTS]=PackedFloat32Array()
	out[Mesh.ARRAY_INDEX]=PackedInt32Array()
	for slot in [Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV]:
		if a[slot]!=null:out[slot]=a[slot].slice(0,0)
	var used={}
	var map=[]
	for i in skin.get_bind_count():map.append(ids.get(skin.get_bind_name(i),-1))
	for i in range(0,a[Mesh.ARRAY_INDEX].size(),3):
		var tri=a[Mesh.ARRAY_INDEX].slice(i,i+3)
		var keep=true
		for j in tri:
			if map[a[Mesh.ARRAY_BONES][4*j]]<0 or (frame*a[Mesh.ARRAY_VERTEX][j]).dot(direction)>.408:keep=false
		if not keep:continue
		for j in tri:
			if not used.has(j):
				used[j]=used.size()
				out[Mesh.ARRAY_VERTEX].append(frame*a[Mesh.ARRAY_VERTEX][j])
				out[Mesh.ARRAY_NORMAL].append((frame.basis*a[Mesh.ARRAY_NORMAL][j]).normalized())
				for slot in [Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV]:
					if a[slot]!=null:out[slot].append(a[slot][j])
				if surface==3:
					var blend=smoothstep(.16,.39,(frame*a[Mesh.ARRAY_VERTEX][j]).dot(direction))
					out[Mesh.ARRAY_BONES].append_array(PackedInt32Array([16,17,0,0]))
					out[Mesh.ARRAY_WEIGHTS].append_array(PackedFloat32Array([1.-blend,blend,0.,0.]))
				else:
					for k in range(4*j,4*j+4):
						out[Mesh.ARRAY_BONES].append(maxi(0,map[a[Mesh.ARRAY_BONES][k]]))
						out[Mesh.ARRAY_WEIGHTS].append(a[Mesh.ARRAY_WEIGHTS][k])
			out[Mesh.ARRAY_INDEX].append(used[j])
	print(used.size()," vertices, ",out[Mesh.ARRAY_INDEX].size()/3," triangles")
	assert(used.size()>100)
	return out

func append_part(dest,a,cloth):
	for slot in a.size():
		if a[slot]!=null and dest[slot]==null:dest[slot]=a[slot].slice(0,0)
	var used={}
	for j in a[Mesh.ARRAY_INDEX]:
		if not used.has(j):
			used[j]=dest[Mesh.ARRAY_VERTEX].size()
			for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV]:
				dest[slot].append(a[slot][j])
			var color=a[Mesh.ARRAY_COLOR][j]
			color.a=1. if cloth else 0.
			dest[Mesh.ARRAY_COLOR].append(color)
			for slot in [Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
				dest[slot].append_array(a[slot].slice(j*4,j*4+4))
		dest[Mesh.ARRAY_INDEX].append(used[j])
