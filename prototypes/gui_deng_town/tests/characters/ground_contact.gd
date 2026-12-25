extends SceneTree
## Read the transient pose inside the modifier callback. Use the real mesh,
## including hem vertices, independently of the IK contact samples.
const Resident = preload("res://scripts/characters/resident.gd")
const Visual = preload("res://addons/character_system/visual.gd")
var rows := []
var held := []
var pose := []
var failures := 0
var platform := StaticBody3D.new()
var tread := StaticBody3D.new()
var scenario := ""
var baseline := false
var slope := 0.

func _initialize():call_deferred("run")

func floor_box(body, depth):
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(8,.2,depth)
	shape.position.y = -.1
	body.add_child(shape)
	root.add_child(body)

func skin(v):
	var hand = v.bone("RightHand") if "residents" in OS.get_cmdline_user_args() else -1
	rows.clear()
	held.clear()
	var sk:Skeleton3D = v.skeleton
	for m in v.skin.find_children("*","MeshInstance3D",true,false):
		if not m.skin:continue
		for surf in m.mesh.get_surface_count():
			var data = m.mesh.surface_get_arrays(surf)
			var verts:PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var stride:int = data[Mesh.ARRAY_WEIGHTS].size()/verts.size()
			for i in verts.size():
				if (sk.global_transform*verts[i]).y > .38:continue
				var row := []
				for j in stride:
					var w:float = data[Mesh.ARRAY_WEIGHTS][stride*i+j]
					if w < .00001:continue
					var bind:int = data[Mesh.ARRAY_BONES][stride*i+j]
					var bone := sk.find_bone(m.skin.get_bind_name(bind))
					if bone < 0:bone = m.skin.get_bind_bone(bind)
					row.append([bone,w,m.skin.get_bind_pose(bind)*verts[i]])
				# A hand-held cane is not a foot or garment. Only exclude rigid hand weights.
				if hand>=0 and row.size()==1 and row[0][0]==hand:
					held.append(row)
					continue
				if not row.is_empty():rows.append(row)

func capture(sk:Skeleton3D):
	pose.clear()
	for b in sk.get_bone_count():
		pose.append(sk.global_transform*sk.get_bone_global_pose(b))

func gap(samples:Array) -> float:
	var result := INF
	for row in samples:
		var p := Vector3.ZERO
		for f in row:p += f[1]*(pose[f[0]]*f[2])
		var h := p.z*slope
		if scenario in ["step","ascent","descent"] and p.z<0.:h=.14
		result = minf(result,p.y-h)
	return result

func run():
	baseline = "baseline" in OS.get_cmdline_user_args()
	floor_box(platform,50.)
	floor_box(tread,5.)
	for terrain in (["flat"] if baseline else ["flat","up","down","step","ascent","descent","blend"]):
		scenario = terrain
		slope = tan(.21) if terrain=="up" else (-tan(.21) if terrain=="down" else 0.)
		platform.rotation.x = -atan(slope)
		tread.position = Vector3(0,.14 if terrain in ["step","ascent","descent"] else -3.,-2.50)
		await physics_frame
		await physics_frame
		var residents = "residents" in OS.get_cmdline_user_args()
		var ids = Resident.IDS if residents else ["shen_zhao","innkeeper","ferry_worker","temple_keeper","paper_artisan"]
		for id in ids:
			var v
			var owner
			if residents:
				owner = Resident.new()
				root.add_child(owner)
				assert(owner.setup(id,null,true))
				v = owner.visual
				assert(v.metrics.left_sole.samples>0 and v.metrics.right_sole.samples>0)
				v.set_grounding(false)
				assert(not v._feet.active and not v.is_physics_processing())
				v.set_grounding(true)
				assert(v._feet.active and v.is_physics_processing())
			else:
				v = Visual.new()
				v.profile = load("res://characters/"+id+".tres")
				owner = v
				root.add_child(owner)
			v.set_physics_process(false)
			var sk:Skeleton3D = v.skeleton
			sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
			v.animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			v._feet.modification_processed.connect(capture.bind(sk))
			skin(v)
			if rows.is_empty() or v._feet.soles.size()!=2:
				quit(1)
				return
			for action in ["walk","run"]:
				v.play_action(action,0.,1.,true)
				var low = INF
				var prop_low = INF
				var peak = -INF
				var slip := 0.
				var count := 120 if terrain=="flat" else 48
				var last := {}
				v._feet.locks.clear()
				var period:float = v.duration(action)
				var speed:float = v.pace(action,0.,0.)
				var at := 0
				for i in count:
					if terrain=="blend":
						if i%8==0:
							v.play_action(action,0.,1.,true)
							v.animation.seek(period*i/count,true)
							v.play_action("run" if action=="walk" else "walk",.13,1.)
						v.animation.advance(1./60.)
					else:
						v.animation.seek(period*i/count,true)
					var z:float = 0. if terrain in ["step","blend"] else speed*period*i/count
					var y := z*slope
					if terrain in ["ascent","descent"]:
						z -= speed*period*.5
						z += .013
						if terrain=="ascent":z = -z
						y = .14*smoothstep(-.14,.14,-z)
						v.rotation.y = PI if terrain=="ascent" else 0.
					v.position = Vector3(0,y,z)
					pose.clear()
					if baseline:capture(sk)
					else:
						v._feet.sample()
						sk.advance(period/count)
						await physics_frame
					if pose.is_empty():
						push_error("Modifier did not run")
						quit(1)
						return
					var g := gap(rows)
					if held:prop_low=minf(prop_low,gap(held))
					if g<low:
						low=g
						at=i
					peak=maxf(peak,g)
					if terrain=="flat" and not baseline:
						for side in ["left","right"]:
							if v._feet.stance(side)<.99:
								last.erase(side)
								continue
							var ankle:Vector3=pose[v._feet.soles[side].foot].origin
							if not last.has(side):last[side]=ankle
							slip=maxf(slip,(ankle-last[side]).slide(Vector3.UP).length())
				print("%s %s %s low=%.2fmm at=%d high=%.2fmm slip=%.2fmm"%[terrain,id,action,low*1000,at,peak*1000,slip*1000])
				if held:print("Hand prop %s %s %s low=%.2fmm"%[terrain,id,action,prop_low*1000])
				if not baseline and (low<-.001 or not is_finite(low) or slip>.006 or (terrain=="flat" and action=="walk" and peak>.02)):failures+=1
			owner.free()
	print("Ground failures ",failures)
	quit(int(failures>0))
