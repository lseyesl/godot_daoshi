@tool
extends "tree_generator.gd"
## Breadth-first growth. A path, not the number of surviving siblings, seeds each draw.
const Space = preload("growth_space.gd")
const Profile = preload("growth_profile.gd")
const DEFAULT_CAP := [2000,1600,6400,3200]
const MAX_CAP := [3600,2600,8200,4200]
const TURNS := [0.,.47,-.47,1.05,-1.05,1.78,-1.78,2.55,-2.55]
var segments: Array[Dictionary] = []
var roots: Array[PackedVector3Array] = []
var centres: Array[Vector3] = []
var centre: Vector3
var bias: Vector3
var stats := {"segments":0,"triangles":0,"avoidances":0,"pruned":0,"queries":0,
	"attempts":0,"limit":"","error":"","fans":0,"sprays":0,"us":0}
var cfg: Profile
var env: Space
var key: int
var colour_key: int
var budget: int
var phase: float
var buffered := false
var vertices := PackedVector3Array()
var colours := PackedColorArray()

func generate(node: MeshInstance3D) -> ArrayMesh:
	cfg = node.growth
	species = node.species
	key = node.tree_seed
	colour_key = node.colour_seed
	env = Space.new(node,stats)
	budget = MAX_CAP[species]
	if cfg.depth<=[2,3,2,2][species] and cfg.children<=2:
		budget = DEFAULT_CAP[species]
	shape.seed = key
	phase = shape.randf()*TAU
	var manual := cfg.direction.normalized()*cfg.strength
	var ambient := env.preference*cfg.environment_strength*(1.-manual.length())
	bias = (manual+ambient)*minf(2.65,cfg.height*.45)
	bias.y = clampf(bias.y,-cfg.height*.19,cfg.height*.19)
	centre = Vector3.UP*cfg.height*(.67+.22*cfg.first_branch)+cfg.offset+bias*.7
	if not skeleton():
		return null
	stats.segments = segments.size()
	grow_roots()
	pigment.seed = hash([key,colour_key])
	bark = Color(BARK[pigment.randi_range(0,BARK.size()-1)])
	leaf = Color(LEAVES[species][pigment.randi_range(0,LEAVES[species].size()-1)])
	if species==Species.WILLOW:
		leaf = leaf.lerp(Color("385b42"),.43)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .96
	surface.set_material(material)
	wood()
	dress()
	surface.generate_normals()
	return surface.commit()

func stream(path: String):
	shape.seed = hash([key,path])
	pigment.seed = hash([key,colour_key,path])

func add(path:String,parent:String,level:int,a:Vector3,b:Vector3,r:float,tip:float) -> Dictionary:
	var part := {"id":path,"parent":parent,"level":level,"a":a,"b":b,"r":r,"tip":tip}
	segments.append(part)
	return part

func skeleton() -> bool:
	var a := Vector3.ZERO
	var radius := cfg.radius*1.32
	var parent := ""
	var primary: Array[Dictionary] = []
	var bare := species==Species.LOCUST
	for i in range(1,11):
		var path := "T%d"%i
		stream(path)
		var t := i*.1
		var b := Vector3.UP*(cfg.height*t)+bias*t*t+cfg.offset*t*t*.55
		b += radial(phase+i*1.51)*minf(1.,cfg.height/4.)*t*shape.randf_range(.08,.38 if bare else .21)
		b += radial(phase)*t*t*.26
		# A guide may point through a road. Ease the lateral lean locally,
		# without translating the root or relaxing collision clearance.
		var goal := b
		var accepted := false
		var attempts := 1 if bias.is_zero_approx() else mini(cfg.attempts,5)
		for trial in attempts:
			var fraction := 1.-float(trial)/maxi(1,attempts-1)
			b = goal if trial==0 else Vector3(a.x,goal.y,a.z).lerp(goal,fraction)
			stats.attempts += 1
			if env.clear_segment(a,b,radius*1.15):
				accepted = true
				break
			stats.avoidances += 1
			if stats.limit=="queries": break
		if not accepted:
			stats.error = "Trunk conflict %s local %s → %s, world %s [%s]"%[path,a,b,env.tree.to_global(b),stats.limit]
			return false
		var tip := cfg.radius*(1.-.91*t)
		var joint := add(path,parent,0,a,b,radius,tip)
		if b.y>=cfg.height*cfg.first_branch and i<10:
			primary.append(joint)
		a = b
		radius = tip
		parent = path
	var parents := primary
	for level in range(1,cfg.depth+1):
		var next: Array[Dictionary] = []
		for joint in parents:
			for slot in (1 if level==1 else cfg.children):
				var path := "%s/%s"%[joint.id,slot]
				stream(path)
				if level>1 and shape.randf()>=cfg.probability:
					continue
				# Reserve room for roots, trunk and silhouette foliage before fine twigs.
				if segments.size()+2>mini(cfg.segments,(budget-550)/10):
					stats.limit = "segments"
					return true
				var part := branch(joint,path,level,slot)
				if not part.is_empty():
					next.append(part)
				if stats.limit=="queries":
					return true
		parents = next
	return true

func branch(joint:Dictionary,path:String,level:int,slot:int) -> Dictionary:
	var a: Vector3 = joint.b
	var t := clampf(a.y/cfg.height,0.,1.)
	var angle: float = phase+joint.id.substr(1).to_int()*GOLDEN_ANGLE+shape.randf_range(-.32,.32)
	var d := radial(angle)
	var run := Vector3(d.x*cfg.radii.x,0,d.z*cfg.radii.z)
	var r: float = joint.tip*cfg.radius_decay
	var bend := shape.randf_range(-.42,.42)
	var lift := .1
	if level==1:
		run *= shape.randf_range(.67,.9)*(1.23-.65*t)
		match species:
			Species.PINE: lift = shape.randf_range(.14,.42)
			Species.LOCUST:
				lift = shape.randf_range(.64,1.45)
				bend *= 1.9
			Species.WILLOW: lift = shape.randf_range(.23,.6)
			Species.GINKGO:
				run *= .84
				lift = shape.randf_range(.85,1.4)
		run.y = lift*cfg.height/5.4
		run += (bias+cfg.offset)*(.22+.36*t)
	else:
		var axis: Vector3 = (joint.b-joint.a).normalized()
		var u := axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.FORWARD).normalized()
		var roll := TAU*slot/cfg.children+shape.randf_range(-.83,.83)+phase+level
		var spread := u*cos(roll)+axis.cross(u)*sin(roll)
		run = (axis+spread*1.21+Vector3.UP*(.16 if species==0 else .56)).normalized()*joint.length*cfg.length_decay
		if species==0:
			run.y *= .47
	var elbow := run*.54+Vector3.UP*run.length()*(.21 if species==2 else .035)
	var end := elbow+(run-elbow).rotated(Vector3.UP,bend)
	var turns := maxi(1,ceili(cfg.attempts*.66))
	for i in cfg.attempts:
		stats.attempts += 1
		var rotation: float = TURNS[i if i<turns else (i-turns)%3]
		var scale := 1. if i<turns else (.56 if i<turns+2 else .32)
		var b := a+elbow.rotated(Vector3.UP,rotation)*scale
		var c := a+end.rotated(Vector3.UP,rotation)*scale
		if minf(b.y,c.y)<.18 or not env.clear_segment(a,b,r*1.15) or not env.clear_segment(b,c,r*.88):
			stats.avoidances += 1
			if stats.limit=="queries": break
			continue
		add(path+"a",joint.id,level,a,b,r,r*.76)
		var part := add(path,path+"a",level,b,c,r*.76,r*.56)
		part.length = a.distance_to(b)+b.distance_to(c)
		return part
	stats.pruned += 1
	return {}

func grow_roots():
	for i in 6:
		stream("root%d"%i)
		var out := radial(phase+i*TAU/6.)*shape.randf_range(.82,1.26)
		var points := PackedVector3Array([Vector3.UP*minf(.39,cfg.height*.12)])
		var last_y := 0.
		for t:float in [.16,.5,.78,1.]:
			var p := out*t
			if env.tree.snap_roots:
				var hit = env.floor_at(p)
				if hit==null or absf(hit.y-last_y)>.42:
					break
				last_y = hit.y
				p.y = last_y
			p.y += lerpf(cfg.radius*.62,-.115,t)
			if not env.clear_segment(points[-1],p,cfg.radius*.68):
				break
			points.append(p)
		if points.size()==5:
			roots.append(points)

func wood():
	var damp := shade(bark,1.-.35*cfg.wet_tint*env.wetness)
	for points in roots:
		stream(str(points[-1]))
		for i in 4:
			limb(points[i],points[i+1],cfg.radius*(.68-.16*i),cfg.radius*(.52-.16*i),5,damp)
	for part in segments:
		stream(part.id)
		var sides := 7 if part.level==0 else 4
		var axis: Vector3 = (part.b-part.a).normalized()
		var base: Vector3 = part.a-axis*part.r*.36
		var end: Vector3 = part.b+axis*part.tip*.56
		var tint := damp.lerp(bark,smoothstep(0.,1.45,part.a.y))
		limb(base,end,part.r,part.tip,sides,tint)

func triangle(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	if buffered:
		vertices.append(a)
		vertices.append(b)
		vertices.append(c)
		colours.append(tint)
	else:
		super.triangle(a,b,c,tint)
		stats.triangles += 1

func flush(check_ground := false) -> bool:
	buffered = false
	var ok: bool = stats.triangles+colours.size()<=budget
	if ok:
		var box := AABB(vertices[0],Vector3.ZERO)
		for point in vertices:
			box = box.expand(point)
		ok = box.position.y>=.025 and env.clear_box(box.grow(env.tree.clearance+.001),check_ground)
		if not ok: stats.pruned += 1
	else:
		stats.limit = "triangles"
	if ok:
		for i in colours.size():
			triangle(vertices[i*3],vertices[i*3+1],vertices[i*3+2],colours[i])
	vertices.clear()
	colours.clear()
	return ok

func dress():
	var pads: Array[Dictionary] = []
	for part in segments:
		if part.id!="T10" and not part.has("length"):
			continue
		stream(part.id+"leaf")
		var p: Vector3 = part.b
		# A tip may extend beyond the target. Keep the pad on the actual bough.
		if species!=Species.LOCUST and ((p-centre)/cfg.radii).length()>1.:
			for i in range(1,10):
				var inset: Vector3 = part.b.lerp(part.a,i*.1)
				if ((inset-centre)/cfg.radii).length()<=1.:
					p = inset
					break
		if species==Species.LOCUST:
			var d: Vector3 = (part.b-part.a).normalized()
			var tip := p+(d+Vector3.UP)*.16
			if stats.triangles+4<=budget and env.clear_segment(p,tip,part.tip):
				limb(p,tip,part.tip,0.,4,bark)
			if shape.randf()>=cfg.fullness*.42:
				continue
		var normal := (p-centre)/cfg.radii
		var anchor := centre+normal.limit_length()*cfg.radii
		var size: float = [.98,.21,.9,.87][species]*shape.randf_range(.83,1.12)
		size *= clampf(cfg.radii.x/2.8,.48,1.34)*pow(.76,maxi(0,part.level-1))
		var flat: float = [.39,.63,.62,.78][species]
		# Shift only if the branch tip remains inside the leaf mass.
		if ((anchor-p)/Vector3(size,size*flat,size*.88)).length()>.35:
			continue
		var tint := shade(leaf,.64+.32*clampf(p.y/cfg.height,0,1))
		for scale:float in [1.,.67,.4]:
			if anchor.distance_to(p)>size*flat*scale*.4: break
			buffered = true
			crown(anchor,size*scale,size*.88*scale,size*flat*scale,tint)
			if flush():
				centres.append(anchor)
				pads.append({"id":part.id,"point":anchor,"size":size*scale,"tint":tint})
				break
	# Give every main pad its characteristic decoration before secondary tufts.
	for j in 5:
		for pad in pads:
			if stats.triangles+18>budget:
				stats.limit = "triangles"
				return
			if stats.limit=="queries":
				return
			stream(pad.id+"tuft"+str(j))
			if species==1 or (j>0 and shape.randf()>=cfg.fullness):
				continue
			var size: float = pad.size
			var d := radial(phase+j*GOLDEN_ANGLE+shape.randf_range(-.42,.42))
			var p: Vector3 = pad.point+d*size*(.58 if j else .39)
			if j>0:
				buffered = true
				crown(p,size*.56,size*.53,size*(.27 if species==0 else .44),pad.tint)
				if not flush(): continue
			if species==2:
				for k in 2:
					var start: Vector3 = p+(d.cross(Vector3.UP)*size*.13 if k else Vector3.ZERO)
					buffered = true
					willow_spray(start,d*size)
					if flush(true): stats.sprays += 1
			elif species==3:
				for k in 3:
					var dir := d.rotated(Vector3.UP,(k-1)*1.22)
					var stem := p+dir*size*(.28 if j else .13)
					var tip := stem+dir*.25+Vector3.UP*shape.randf_range(.12,.28)
					var side := dir.cross(Vector3.UP)*.16
					var gold := shade(pad.tint,pigment.randf_range(1.25,1.54))
					buffered = true
					triangle(stem,tip-side,tip+dir*.06,gold)
					triangle(stem,tip+dir*.06,tip+side,gold)
					if flush(): stats.fans += 1
