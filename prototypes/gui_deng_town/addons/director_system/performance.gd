extends Node
## Numeric tracks are sampled absolutely. Sound events fire on forward traversal only.
var poses:Array=[]
var sounds:Array=[]
var voices=[]
var visibility:Array=[]
var original={}
var bank={}
var onset={}

func key(t:float,angles:Dictionary):
	poses=poses.filter(func(k):return absf(k.t-t)>.0001)
	poses.append({"t":t,"angles":angles.duplicate()})
	poses.sort_custom(func(a,b):return a.t<b.t)

func show_at(t,id,value):
	visibility=visibility.filter(func(k):return k.id!=id or absf(k.t-t)>.0001)
	visibility.append({"t":t,"id":id,"shown":value})
	visibility.sort_custom(func(a,b):return a.t<b.t)

func sound(t,id,gain=0.,pan=0.):
	if not bank.has(id) or t<0:return false
	sounds.append({"t":t,"id":id,"db":clampf(gain,-60.,6.),"pan":clampf(pan,-1.,1.)})
	sounds.sort_custom(func(a,b):return a.t<b.t)
	return true

func length():
	var end=0.
	for track in [poses,visibility,sounds]:
		for k in track:
			var tail=.001
			if k.has("db") and bank.has(k.id):tail=bank[k.id].get_length()
			end=maxf(end,k.t+tail-onset.get(k.get("id",""),0.))
	return end

func pose(rig:Skeleton3D,t):
	if not rig or poses.is_empty() or t<poses[0].t:return
	var a=poses.front()
	var b=a
	for k in poses:
		b=k
		if k.t>t:break
		a=k
	var u=smoothstep(0.,maxf(.00001,b.t-a.t),t-a.t)
	# Apply in skeleton coordinates so the controls do not depend on bone roll.
	for i in rig.get_bone_count():
		var id=String(rig.get_bone_name(i))
		if not a.angles.has(id) and not b.angles.has(id):continue
		var x:Vector3=a.angles.get(id,Vector3.ZERO)
		var y:Vector3=b.angles.get(id,Vector3.ZERO)
		var parent=rig.get_bone_parent(i)
		var basis=Basis.IDENTITY if parent<0 else rig.get_bone_global_pose(parent).basis.orthonormalized()
		var delta=basis.inverse()*Basis.from_euler(x.lerp(y,u)*PI/180.)*basis
		rig.set_bone_pose_rotation(i,delta.get_rotation_quaternion()*rig.get_bone_pose_rotation(i))

func apply_visibility(actors,t):
	for k in visibility:
		if actors.has(k.id) and not original.has(k.id):original[k.id]=actors[k.id].visible
	for id in original:
		if actors.has(id):actors[id].visible=original[id]
	for k in visibility:
		if k.t<=t and actors.has(k.id):actors[k.id].visible=k.shown

func silence():
	for v in voices:
		if is_instance_valid(v):v.queue_free()
	voices.clear()

func restore(actors):
	silence()
	for id in original:
		if actors.has(id):actors[id].visible=original[id]
	original.clear()

func fire(start,end):
	for k in sounds:
		if k.t<start or k.t>=end or not bank.has(k.id):continue
		var v=AudioStreamPlayer.new()
		v.stream=bank[k.id]
		v.volume_db=k.db
		add_child(v)
		voices.append(v)
		v.finished.connect(v.queue_free)
		v.play(onset.get(k.id,0.))

func snapshot():
	return {"poses":poses,"sounds":sounds,"visibility":visibility}

func load_tracks(data):
	poses=data.get("poses",[])
	sounds=data.get("sounds",[])
	visibility=data.get("visibility",[])

func audio_args(seconds):
	var args=[]
	var links=[]
	var tracks=""
	for k in sounds:
		if not bank.has(k.id) or k.t>=seconds:continue
		var path=ProjectSettings.globalize_path(bank[k.id].resource_path)
		if not FileAccess.file_exists(path):continue
		var i=links.size()+1
		args.append_array(["-i",path])
		links.append("[%d:a]atrim=start=%.6f,asetpts=PTS-STARTPTS,aformat=sample_rates=48000:channel_layouts=mono,volume=%.3fdB,pan=stereo|c0=%.5f*c0|c1=%.5f*c0,adelay=%dS:all=1[v%d]"%[i,onset.get(k.id,0.),k.db,sqrt(1.-k.pan),sqrt(1.+k.pan),roundi(k.t*48000),i])
		tracks+="[v%d]"%i
	if links:
		links.append(tracks+"amix=inputs=%d:normalize=0,apad,atrim=duration=%.6f[out]"%[links.size(),seconds])
		args.append_array(["-filter_complex",";".join(links),"-map","0:v","-map","[out]","-c:a","aac"])
	return args
