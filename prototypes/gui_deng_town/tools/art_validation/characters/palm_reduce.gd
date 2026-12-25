extends RefCounted
## Offline endpoint collapses. Retain the source normals, colors and
## corrected weights on surviving vertices, without blending fingers.
const V=Mesh.ARRAY_VERTEX
const I=Mesh.ARRAY_INDEX
const B=Mesh.ARRAY_BONES
const W=Mesh.ARRAY_WEIGHTS
const N=Mesh.ARRAY_NORMAL
const C=Mesh.ARRAY_COLOR

# Evaluate the actual game pose before simplifying. Keep the entire contact
# strip on all digits and reject edges that separate under flexion.
static func reduce(a,hand,left):
	support_thumb(a)
	var protect={}
	var curled=sample_grip(a,hand,left,protect)
	simplify(a,curled,protect)

# Decouple the thumb root from the independently aimed sleeve.
static func support_thumb(a):
	for i in a[V].size():
		var point=a[V][i]
		var fade=smoothstep(.015,.032,-point.z)*smoothstep(-.022,.008,point.y)
		if fade<=0.:continue
		var wrist=a[B].slice(i*4,i*4+4).find(0)
		if wrist<0:continue
		for j in range(i*4,i*4+4):
			if a[B][j]==1:
				var support=fade*(1.-smoothstep(.03,.055,point.y))
				var transfer=minf(a[W][i*4+wrist],support*(smoothstep(-.005,.049,point.y)-a[W][j]))
				a[W][i*4+wrist]-=transfer
				a[W][j]+=transfer
			if a[B][j]==16:
				var amount=a[W][j]*fade
				a[W][i*4+wrist]+=amount
				a[W][j]-=amount

static func sample_grip(a,hand,left,protect):
	var grip=preload("res://scripts/characters/xr_palm.gd").new()
	grip.palm=hand
	grip.left=left
	grip.bind_joints()
	grip.holding=true
	grip.curl(Vector2.ONE)
	var poses=[]
	var transforms=[]
	for i in hand.get_bone_count():
		var parent=hand.get_bone_parent(i)
		var pose=hand.get_bone_pose(i)
		if parent>=0:pose=poses[parent]*pose
		poses.append(pose)
		transforms.append(pose*hand.get_bone_global_rest(i).affine_inverse())
	hand.reset_bone_poses()
	var center=grip.BELL_GRIP if left else grip.PEN_GRIP
	var axis=(grip.BELL_AXIS if left else grip.PEN_AXIS).normalized()
	grip.free()
	var curled=PackedVector3Array()
	for i in a[V].size():
		var p=Vector3.ZERO
		for j in range(i*4,i*4+4):p+=transforms[a[B][j]]*a[V][i]*a[W][j]
		curled.append(p)
		if (p-center).cross(axis).length()<.014:protect[i]=true
		# The thumb web folds during opposition. Keep its support loops.
		if a[V][i].z<-.022 and a[V][i].y<.054 and a[V][i].y>-.008:protect[i]=true
	return curled

static func simplify(a,curled,protect):
	var goal=int(a[I].size()*.56)
	var points=a[V]
	for iteration in 12:
		var faces={}
		var neighbors={}
		var idx=a[I]
		for t in range(0,idx.size(),3):
			for k in 3:
				var x=idx[t+k]
				var y=idx[t+(k+1)%3]
				var z=idx[t+(k+2)%3]
				if not faces.has(x):
					faces[x]=[]
					neighbors[x]={}
				faces[x].append(Vector2i(y,z))
				for v in [y,z]:neighbors[x][v]=neighbors[x].get(v,0)+1
		var choices=[]
		for x in faces:
			# Do not remove a seam or boundary vertex.
			if protect.has(x) or neighbors[x].values().any(func(n):return n!=2):continue
			var best=INF
			var dest=-1
			for y in neighbors[x]:
				if a[B][4*x]!=a[B][4*y]:continue
				var edge=points[y]-points[x]
				if curled[x].distance_to(curled[y])>.010 or edge.length()>.009 or a[N][x].dot(a[N][y])<.84:continue
				var common=0
				for v in neighbors[x]:
					if neighbors[y].has(v):common+=1
				if common!=2:continue
				var error=0.
				for pair in faces[x]:
					var p=points[pair.x]-points[x]
					var q=points[pair.y]-points[x]
					var normal=p.cross(q).normalized()
					error=maxf(error,absf(edge.dot(normal)))
					if y!=pair.x and y!=pair.y and normal.dot((p-edge).cross(q-edge).normalized())<.62:
						error=INF
						break
				if error>.0011:continue
				var skin=0.
				for j in 4:
					var w=a[W][4*x+j]
					for k in 4:
						if a[B][4*x+j]==a[B][4*y+k]:
							w-=a[W][4*y+k]
							break
					skin+=absf(w)
				var tint=Vector3(a[C][x].r-a[C][y].r,a[C][x].g-a[C][y].g,a[C][x].b-a[C][y].b)
				var score=error+edge.length()*.08+skin*.001+tint.length()*.003
				if score<best:
					best=score
					dest=y
			if dest>=0:choices.append([best,x,dest])
		choices.sort_custom(func(l,r):return l[0]<r[0])
		var omit={}
		var locked={}
		for item in choices:
			var x=item[1]
			var y=item[2]
			if locked.has(x) or locked.has(y):continue
			omit[x]=y
			locked[x]=true
			for v in neighbors[x]:locked[v]=true
			if idx.size()-omit.size()*6<=goal:break
		if omit.is_empty():break
		var result=PackedInt32Array()
		for t in range(0,idx.size(),3):
			var x=omit.get(idx[t],idx[t])
			var y=omit.get(idx[t+1],idx[t+1])
			var z=omit.get(idx[t+2],idx[t+2])
			if x!=y and y!=z and z!=x:result.append_array(PackedInt32Array([x,y,z]))
		a[I]=result
		if result.size()<=goal:break
