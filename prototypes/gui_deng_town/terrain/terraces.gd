extends RefCounted
const PLAN = preload("plan.gd")
var trail := PackedVector3Array()
var stream := PackedVector3Array()
var widths := PackedFloat32Array()
var noise := FastNoiseLite.new()

func _init():
	noise.frequency=.09
	for r in PLAN.TRAIL:
		trail.append(Vector3(r[0],r[1],r[2]))
		widths.append(r[3])
	for r in PLAN.STREAM:
		stream.append(Vector3(r[1],r[2],r[3]))

# Shared quay edges, metres. Keep the inn and ferry lane clear at the bridge.
static func banks(z:float)->Vector2:
	var bridge=1.-smoothstep(2.,6.,absf(z+22.5))
	var market=1.-smoothstep(3.,6.,absf(z+29.))
	var south=smoothstep(-15.,-6.,z)
	var north=smoothstep(40.,56.,-z)
	return Vector2(4.18-.58*bridge-1.7*market-2.5*north,12.8+1.65*south+1.45*north)

static func street(x:float,z:float)->float:
	return 3.2*smoothstep(10.,35.,-x) + (1.-smoothstep(6.,12.,absf(x)))*smoothstep(2.,11.,z)*(1.-smoothstep(12.,19.,z))+.5*smoothstep(15.,20.,x)

# Keep a straight run on shallow bends. At square corners a half-width
# setback leaves room for the inside edges to meet without crossing.
func setback(index:int,arrival:bool)->float:
	if index==0 or index==trail.size()-1:return 0.
	if index in [PLAN.STOPS.D,PLAN.STOPS.I,PLAN.STOPS.G]:return 3.3 if arrival else 3.
	var incoming=flat(trail[index]-trail[index-1])
	var outgoing=flat(trail[index+1]-trail[index])
	var angle=absf(incoming.angle_to(outgoing))
	var half=(widths[index]+maxf(widths[index-1],widths[index+1]))*.25
	return maxf(.36,half*tan(angle*.5)+.09)

func flat(p):return Vector2(p.x,p.z)
func nearest(p,curve,trail):
	var best=Vector3(10000,0,0)
	for i in range(1,curve.size()):
		var a=flat(curve[i-1])
		var v=flat(curve[i])-a
		var f=clampf((p-a).dot(v)/v.length_squared(),0,1)
		var w=lerpf(widths[i-1],widths[i],f)*.5 if trail else 2.1
		var dist=p.distance_to(a+v*f)-w
		if dist<best.x:best=Vector3(dist,lerpf(curve[i-1].y,curve[i].y,f),i)
	return best

func surface(x:float,z:float,original:float)->float:
	if z > 20 or z < -83 or x < -54 or x > 181:return original
	var h:=street(x,z)-.08
	var p:=Vector2(x,z)
	if x>=19:
		var r:Vector3=nearest(p,trail,true)
		# Cut the approach under the landing before the existing temple apron.
		if x>=86 and x<97.5 and absf(z+27)<3.4:
			r.y=minf(r.y,27.+5.*clampf((x-89.)/8.35,0.,1.))
		var n:=noise.get_noise_2d(x,z)
		var hill:=.31*(x-34)+maxf(0.,-z-61)*1.45+6*n
		if z< -43:
			var shelf:=3+.1*(x-63)+10*smoothstep(77,80,x)+14*smoothstep(102,105,x)
			hill=lerpf(hill,shelf+maxf(0.,-z-60)*1.5+4*n,smoothstep(43,54,-z))
		hill=lerpf(hill,31.94,smoothstep(96,100,x)*smoothstep(-54,-50,z)*(1.-smoothstep(-3,5,z)))
		hill=lerpf(r.y-.31,hill,smoothstep(.65,6,r.x))
		h=lerpf(h,hill,smoothstep(34,46,x))
		h=lerpf(h,r.y-.31,(1.-smoothstep(.45,2.,r.x))*smoothstep(19,24,x))
		# Allow for the flat landing at the uphill start of each flight.
		if r.x<1.8 and x>29.:
			var i=int(r.z)
			var a=trail[i-1]
			var b=trail[i]
			var start=setback(i-1,false)
			var run=flat(b-a).length()-start-setback(i,true)
			var along=(p-flat(a)).dot(flat(b-a).normalized())
			var bed=lerpf(a.y,b.y,clampf((along-start)/run,0.,1.))-.39
			h=lerpf(minf(h,bed),h,smoothstep(.25,1.8,r.x))
		# Cut back the rock under the two decks and the final switchback.
		for id in [PLAN.STOPS.D,PLAN.STOPS.I,PLAN.STOPS.G]:
			var stop=trail[id]
			var offset=maxf(absf(x-stop.x),absf(z-stop.z))
			h=lerpf(minf(h,stop.y-.65),h,smoothstep(3.65,5.,offset))
	if x>=9:
		var w:Vector3=nearest(p,stream,false)
		h=lerpf(w.y-.72,h,smoothstep(.38,2.8,w.x))
	var edges=banks(z)
	var shore=maxf(edges.x-x,x-edges.y)
	h=lerpf(-1.85,h,smoothstep(-.62,.38,shore))
	var edge:=minf(minf(x+54,181-x),minf(20-z,z+83))
	if x<26:edge=minf(edge,(z+56.)*3.)
	edge=minf(edge,20.-z-8.*smoothstep(38,50,x))
	return lerpf(original,h,smoothstep(0.,11.,edge))
