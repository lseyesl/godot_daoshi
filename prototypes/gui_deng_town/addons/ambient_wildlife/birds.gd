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
	m.blob(Vector3.ZERO,Vector3(.086,.105,.169),coat,9,Basis(Vector3.RIGHT,-.34))
	m.blob(Vector3(0,-.025,.054),Vector3(.076,.089,.105),"e1c49a" if small else "272b3b")
	for j in range(-2,3):
		m.rod(Vector3(j*.011,.015,-.076),Vector3(j*.022,-.043,-.31+abs(j)*.017),.025,.011,dark,5)
	h.part("body",m)
	m=MeshKit.new()
	m.blob(Vector3.ZERO,Vector3(.073,.076,.086),coat)
	m.blob(Vector3(0,-.016,.048),Vector3(.064,.054,.052),dark)
	m.rod(Vector3(0,-.006,.062),Vector3(0,-.016,.128 if small else .184),.035,.002,"cc9b56" if small else "45434a")
	for s in [-1,1]:
		if small:m.blob(Vector3(.058*s,-.015,0),Vector3(.019,.035,.052),"edd1a2")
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
		m.blob(Vector3(s*.11,0,-.035),Vector3(.143,.034,.085),coat)
		for j in 7:
			var a=Vector3(s*(.04+.022*j),0,-.074+.013*j)
			var b=Vector3(s*(.17+.045*j),-.019,-.23+.033*j)
			m.rod(a,b,.044,.004,dark if j%2 else edge,5)
		h.part(str(s),m)

func animate(h,i,t,f):
	var u:float=h.fright-i*.062
	var fly:float=clampf((u-.16)/4.8,0.,1.)
	var lift:=sin(PI*fly)
	var spread:=smoothstep(.04,.23,u)*(1.-smoothstep(4.83,5.18,u))
	var p:Vector3=h.homes[i]+h.route*lift+Vector3(sin(fly*TAU)*1.6,lift*(2.6+.12*sin(t*10.+f)),0)
	if h.reaction=="reverse":
		p=h.homes[i]-h.route*lift+Vector3(-sin(fly*TAU)*1.6,lift*3.,0)
	var yaw:=sin(f)*.87
	if lift>.01:yaw=atan2(1.6*cos(fly*TAU)*2.+h.route.x*cos(fly*PI),h.route.z*cos(fly*PI))
	if h.reaction=="reverse" and lift>.01:yaw+=PI
	var scale_b:float=(.37 if small else 1.)*(.96+.05*sin(f))
	var crouch:=.041*(smoothstep(0.,.11,u)-smoothstep(.11,.23,u))
	var tr=h.frame(p,yaw,scale_b)
	h.ground_shadow(i,h.homes[i],yaw,1.-smoothstep(0.,.12,lift))
	h.put("feet",i,tr,Vector3.UP*.111*spread)
	var body:Transform3D=tr.translated_local(Vector3.UP*(.179-crouch+.003*sin(4*t+f)))
	h.put("body",i,body)
	var peck:=pow(maxf(0.,sin(t*2.7+f)),10.)*(1.-spread)
	var turn:=.47*sin(f+1.9*t)
	if h.reaction=="watch":
		var d=tr.affine_inverse()*h.eye
		turn=atan2(d.x,d.z)
		peck=0.
	h.put("head",i,body,Vector3(0,.103-.151*peck,.118+.055*peck),Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,peck*1.16))
	for s in [-1,1]:
		var b=Basis(Vector3.UP,s*1.43*(1.-spread))*Basis(Vector3.BACK,s*spread*sin(t*(29. if small else 19.)+f)*.91)
		b=b.scaled_local(Vector3(.51+.49*spread,1,.37+.63*spread))
		h.put(str(s),i,body,Vector3(.066*s,.01,.045),b)
