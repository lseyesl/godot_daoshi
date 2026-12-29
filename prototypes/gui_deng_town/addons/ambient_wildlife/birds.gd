@tool
extends RefCounted
const MeshKit=preload("sculpt.gd")
var small:bool
func build(h):
	small=h.species=="sparrow"
	var coat="96613b" if small else "202435"
	var dark="402c27" if small else "121420"
	var edge="dbb477" if small else "424c67"
	var m=MeshKit.new()
	m.loft([[-.19,-.026,0,0],[-.143,-.024,.048,.04],[-.091,-.014,.073,.07],[-.036,0,.088,.092],[.028,.004,.089,.104],[.083,.012,.078,.094],[.122,.035,.059,.071],[.147,.051,.035,.04],[.156,.058,0,0]],coat,"e4c698" if small else "343542",20)
	for j in range(-4,5):
		m.vane(Vector3(j*.008,0,-.087),Vector3(j*.017,-.049,-.326+abs(j)*.013),.016,dark,coat)
	for j in range(-3,4):
		m.vane(Vector3(.013*j,.069,.131),Vector3(j*.018,-.054,.116-.004*abs(j)),.018,dark if small else "252739",coat)
	h.part("body",m)
	m=MeshKit.new()
	m.loft([[-.089,.001,0,0],[-.065,.004,.049,.049],[-.027,.005,.073,.071],[.014,.004,.074,.073],[.057,-.003,.058,.056],[.084,-.01,.034,.036],[.093,-.01,0,0]],coat,dark,20)
	var tip=.132 if small else .184
	m.loft([[.06,0,0,0],[.069,.003,.035,.024],[.093,.003,.027,.019],[tip-.013,-.002,.009,.009],[tip,-.01,0,0]],"b78a57" if small else "3a3a46","191921",12)
	m.loft([[.067,-.02,0,0],[.079,-.02,.031,.013],[.099,-.02,.023,.009],[tip-.005,-.01,0,0]],"865c39" if small else "171824","2b2930",10)
	for s in [-1,1]:
		if small:m.blob(Vector3(.058*s,-.015,0),Vector3(.019,.035,.052),"edd1a2")
		m.vane(Vector3(.069*s,.027,-.031),Vector3(.058*s,.018,.059),.011,edge,coat,Vector3.RIGHT)
		m.blob(Vector3(.061*s,.009,.037),Vector3(.014,.016,.018),"100f15")
		m.blob(Vector3(.073*s,.014,.041),Vector3.ONE*.004,"ffeaba",5)
	h.part("head",m)
	m=MeshKit.new()
	for s in [-1,1]:
		var foot=Vector3(.036*s,.009,0)
		m.rod(foot,foot+Vector3(0,.13,-.024),.008,.014,dark)
		for k in [-1,0,1]:m.rod(foot,foot+Vector3(.021*k,0,.049-.01*abs(k)),.007,.001,dark)
		m.rod(foot,foot+Vector3(0,0,-.03),.007,0.,dark)
	h.part("feet",m)
	for s in [-1,1]:
		m=MeshKit.new()
		m.blob(Vector3(s*.113,0,-.029),Vector3(.136,.036,.087),coat,12)
		for j in 10:
			var a=Vector3(s*(.04+.017*j),0,-.074+.011*j)
			var b=Vector3(s*(.17+.034*j),-.021,-.233+.03*j)
			m.vane(a,b,.035,dark,coat)
			m.vane(a+Vector3.UP*.014,a.lerp(b,.69)+Vector3.UP*.017,.032,coat,edge)
			m.vane(a+Vector3.UP*.03,a.lerp(b,.38)+Vector3.UP*.035,.026,dark,coat)
		h.part(str(s),m)

const TAKEOFF=.16
const FLIGHT=1.74
const RETURN_AT=3.

func reverse_flight(time:float)->float:
	return TAKEOFF+FLIGHT-clampf(time-RETURN_AT,0.,FLIGHT)

# Shared by the detailed rig and distant silhouette. W is the lift
# envelope. A second landing allows a whole flock to wait off the road.
func refuge_flight(h,i:int,u:float,f:float)->Vector4:
	var back:=u>=RETURN_AT
	var a:=clampf((u-(RETURN_AT if back else TAKEOFF))/FLIGHT,0.,1.)
	var progress:=1.-a if back else a
	var lift:=sin(a*PI)
	var from:Vector3=h.homes[i] if back or h.refuge.origins.is_empty() else h.refuge.origins[i]
	var to:Vector3=h.refuge.cover(h,i)
	var offset:Vector3=from.lerp(to,progress)-h.homes[i]
	offset+=Vector3.UP*lift*(1.52+.22*sin(f))+h.away*(.32*lift)
	return Vector4(offset.x,offset.y,offset.z,lift)

func animate(h,i,t,f):
	var u:float=h.fright-i*.062-.049*(1.+cos(f))
	var fly:float=clampf((u-.16)/4.8,0.,1.)
	var lift:=sin(PI*fly)
	var spread:=smoothstep(.04,.23,u)*(1.-smoothstep(4.83,5.18,u))
	var p:Vector3=h.homes[i]+h.route*lift+Vector3(sin(fly*TAU)*1.6,lift*(2.6+.12*sin(t*10.+f)),0)
	var cautious:bool=h.cautious_now()
	if cautious:
		var flight:=refuge_flight(h,i,u,f)
		lift=flight.w
		spread=smoothstep(.0,.17,lift)
		p=h.homes[i]+Vector3(flight.x,flight.y,flight.z)
	if h.reaction=="reverse":
		p=h.homes[i]-h.route*lift+Vector3(-sin(fly*TAU)*1.6,lift*3.,0)
	var yaw:=sin(f)*1.74 if not h.showcase else -.32
	var travel=atan2(1.6*cos(fly*TAU)*2.+h.route.x*cos(fly*PI),h.route.z*cos(fly*PI))
	if cautious:
		var course:Vector3=h.refuge.cover(h,i)-h.homes[i]
		if u<RETURN_AT and not h.refuge.origins.is_empty():course=h.refuge.targets[i]-h.refuge.origins[i]
		travel=atan2(course.x,course.z)+(PI if u>=RETURN_AT else 0.)
	if h.reaction=="reverse":travel+=PI
	yaw=lerp_angle(yaw,travel,smoothstep(.0,.28,u)*(1.-smoothstep(4.77,5.26,u)))
	var scale_b:float=(.37 if small else 1.)*(.96+.05*sin(f))
	var crouch:=.041*(smoothstep(0.,.11,u)-smoothstep(.11,.23,u))
	p=h.motion.steer(h,i,p,yaw,u>5.4 or (cautious and spread<.01),5.)
	var agent=h.motion.agents[i]
	yaw=agent.yaw
	var pace=agent.travel/(.21*scale_b)
	var hop:float=minf(1.,agent.speed/.19)*(1.-spread)*absf(sin(PI*pace))
	var tr=h.frame(p+Vector3.UP*.027*hop*scale_b,yaw,scale_b)
	h.ground_shadow(i,p,yaw,1.-smoothstep(0.,.12,lift))
	var sole=0. if spread>.01 else h.motion.foot(h,tr,Vector3.ZERO)
	h.put("feet",i,tr,Vector3.UP*(.111*spread+clampf(sole,-.026,.043)))
	var body:Transform3D=tr.translated_local(Vector3.UP*(.179-crouch+.003*sin(4*t+f)))
	h.put("body",i,body)
	var peck:=pow(maxf(0.,sin(t*(3.1+.69*sin(f))+f)),10.)*(1.-spread)*smoothstep(-.61,.02,cos(.94*t+f))
	var turn:=.49*tanh(3.*sin(f+1.28*t))*(1.-.88*spread)*(1.-peck)
	if agent.eat>0.:peck=pow(absf(sin(agent.eat*7.)),4.)
	elif agent.speed>.04:peck=0.
	if h.reaction=="watch" or h.activity==h.Activity.WATCH:
		var d=tr.affine_inverse()*h.eye
		turn=clampf(atan2(d.x,d.z),-1.29,1.29)
		peck=0.
	h.put("head",i,body,Vector3(0,.103-.151*peck,.118+.055*peck),Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,peck*1.16))
	for s in [-1,1]:
		var extension=spread
		if spread>.01:
			var hinge=body*Vector3(.074*s,.01,.045)
			var tip=body*Vector3(.55*s,.01,.045)
			extension*=h.motion.reach(h,i,hinge,tip,.029*scale_b)
		var b=Basis(Vector3.UP,s*1.36*(1.-extension))*Basis(Vector3.BACK,s*extension*sin(t*((29. if small else 19.)+1.3*cos(f))+f)*(.91-.59*smoothstep(.3,.76,sin(u*2.8+f))*lift))
		b=b.scaled_local(Vector3(.51+.49*extension,1,.19+.81*extension))
		h.put(str(s),i,body,Vector3(.074*s,.01,.045),b)
