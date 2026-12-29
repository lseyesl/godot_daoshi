@tool
extends RefCounted
const Kit=preload("sculpt.gd")

func build(h):
	var m=Kit.new()
	if h.species=="rat":
		m.loft([[-.132,.046,0,0],[-.112,.057,.044,.044],[-.072,.07,.063,.063],[-.034,.071,.066,.063],[.021,.067,.057,.052],[.063,.063,.047,.048],[.105,.064,.034,.029],[.115,.06,0,0]],"57483f","b59a7a")
		for s in [-1,1]:
			m.blob(Vector3(s*.041,.052,-.067),Vector3(.029,.044,.053),"685349",12)
		var head=Kit.new()
		head.loft([[-.043,0,0,0],[-.017,.003,.042,.041],[.013,.003,.049,.046],[.045,-.005,.043,.036],[.077,-.015,.029,.023],[.099,-.019,.015,.013],[.107,-.018,0,0]],"776054","c7aa87")
		head.blob(Vector3(0,-.018,.102),Vector3(.013,.01,.008),"573738",10)
		for s in [-1,1]:
			var tilt=Basis(Vector3.UP,s*.43)
			head.blob(Vector3(s*.04,.034,.004),Vector3(.027,.03,.01),"986e60",12,tilt)
			head.blob(Vector3(s*.043,.035,.011),Vector3(.019,.022,.005),"bd8673",10,tilt)
			head.blob(Vector3(s*.039,.009,.049),Vector3.ONE*.01,"130f10",10)
			head.blob(Vector3(s*.045,.013,.055),Vector3.ONE*.0028,"ffefc8",6)
			for j in [-1,0,1]:
				head.rod(Vector3(.018*s,-.017,.085),Vector3(.084*s,-.02+.014*j,.065+.015*j),.0009,0.,"d5bd98",4)
		h.part("head",head)
		for j in 4:
			var leg=Kit.new()
			leg.arc([Vector3.ZERO,Vector3(0,-.022,-.011),Vector3(0,-.039,.002)],[.016,.011,.007],"906a57")
			leg.blob(Vector3(0,-.04,.011),Vector3(.012,.006,.02),"b3836c")
			for k in [-1,0,1]:leg.rod(Vector3(0,-.04,.019),Vector3(k*.009,-.044,.034),.003,.001,"d4a582")
			h.part(str(j),leg)
		var tail=Kit.new()
		tail.arc([Vector3.ZERO,Vector3(.004,-.017,-.047),Vector3(.021,-.023,-.098),Vector3(.028,-.025,-.15),Vector3(.012,-.026,-.2),Vector3(-.032,-.027,-.254),Vector3(-.047,-.027,-.286)],[.012,.01,.009,.007,.006,.004,0.],"946758",10)
		h.part("tail",tail)
	else:
		var glow=h.species=="firefly"
		m.loft([[-.03,0,0,0],[-.02,0,.009,.008],[0,0,.01,.01],[.013,0,.009,.009],[.025,0,.007,.006],[.03,0,0,0]],"3c3425" if glow else "896750","c39762",10)
		if glow:
			var light=Kit.new()
			light.blob(Vector3.ZERO,Vector3(.01,.009,.015),"f2fd91",10)
			light.material.emission_enabled=true
			light.material.emission=Color("cde878")
			light.material.emission_energy_multiplier=1.25
			h.part("light",light)
		for s in [-1,1]:
			m.blob(Vector3(.006*s,.003,.022),Vector3.ONE*.004,"191817",6)
			m.arc([Vector3(.004*s,.004,.022),Vector3(.012*s,.013,.034),Vector3(.024*s,.013,.045)],[.0016,.001,0.],"704e38",4)
			var wing=Kit.new()
			if glow:
				wing.vane(Vector3.ZERO,Vector3(.032*s,0,-.023),.009,"807754","a29460")
			else:
				for k in 2:
					var tip=Vector3(s*(.075-.026*k),0,.035-.074*k)
					wing.vane(Vector3(0,0,.009-.018*k),tip,.026,"dcb985" if k==0 else "b98654","d3a573")
					for j in [-1,0,1]:
						wing.rod(Vector3(0,.004,0),tip*.85+Vector3(0,.003,.012*j),.0008,.0003,"916038",4)
				wing.blob(Vector3(s*.046,.006,.018),Vector3(.008,.001,.007),"83593f")
				wing.blob(Vector3(s*.046,.007,.018),Vector3(.004,.001,.004),"ffe2a1",6)
			h.part(str(s),wing)
	h.part("body",m)

# Luminous footprint only. The body and contact radius keep their true scale.
func glow_scale(h,t:float,f:float)->float:
	var pulse:=.15+.98*smoothstep(-.35,.86,sin(t*(2.7+.33*cos(f))+f))
	return pulse*(1.-.94*smoothstep(0.,1.,h.alarm))*(4.8 if h.cautious_now() else 1.)

func animate(h,i,t,f):
	var base:Vector3=h.homes[i]
	if h.species=="rat":
		var a:float=h.fright-.052*i-.087*(1.+sin(f))
		var u:=smoothstep(0.,.83,a)-smoothstep(4.,6.,a)
		var b:=atan2(h.route.x,h.route.z)
		var origin:Vector3=base if a>=4. or h.refuge.origins.is_empty() else h.refuge.origins[i]
		var p:Vector3=origin.lerp(h.refuge.cover(h,i),u)
		var move:=sin(PI*u)
		var pace:float=TAU*u*h.route.length()/(.24*h.size_factor)+f
		var sniff:=smoothstep(-.3,.8,sin(t*1.8+f))
		var heading:=b+PI*(smoothstep(3.6,4.,a)-smoothstep(6.,6.4,a))+.64*sin(f*2.)*(1.-move)
		p=h.motion.steer(h,i,p,heading,a>6.5,3.7)
		var agent=h.motion.agents[i]
		heading=agent.yaw
		if not h.showcase:
			pace=TAU*agent.travel/(.24*h.size_factor)+f
			move=clampf(agent.speed/.35,0.,1.)
			if h.activity==h.Activity.WATCH:sniff=1.
			if agent.eat>0.:sniff=1.+.23*sin(t*14.)
		var tr=h.frame(p,heading,.96+.09*sin(f))
		h.ground_shadow(i,p,heading)
		var body=tr.translated_local(Vector3.UP*(.003*sin(t*6.+f)+.009*move*absf(sin(pace))))
		h.put("body",i,body)
		h.put("head",i,body,Vector3(0,.074,.094),Basis(Vector3.UP,.44*sin(t*2.+f)*sniff)*Basis(Vector3.RIGHT,.32*sniff+.045*sin(t*22.+f)))
		for j in 4:
			var phase=pace+([0.,PI,PI,0.][j])
			var paw=Vector3(.044 if j%2 else -.044,0,(.064 if j<2 else -.07)+.033*cos(phase)*move)
			paw.y=.046+.025*maxf(0.,sin(phase))*move+clampf(h.motion.foot(h,tr,paw),-.023,.031)
			h.put(str(j),i,tr,paw)
		var base_tail=Vector3(0,.034,-.106)
		var swing=Basis(Vector3.UP,(.09+.26*move)*sin(t*5.+f))
		var free=h.motion.reach(h,i,tr*base_tail,tr*(base_tail+swing*Vector3.FORWARD*.29),.009)
		h.put("tail",i,tr,base_tail,swing*Basis(Vector3.RIGHT,acos(clampf(free,0.,1.))))
	else:
		var glow=h.species=="firefly"
		var a=t*(2.55+.4*sin(f))+f+.42*sin(t*2.+f)
		var pos=base*.38+Vector3(cos(a)*(.18+.045*sin(3*t+f)),sin(a*1.6)*.15,sin(a)*.15)
		if glow:pos=base+Vector3(sin(t+f),sin(t*1.27+2*f),cos(t*.7+f))*.26
		var alarm:float=smoothstep(0.,1.,h.alarm)
		if h.cautious_now():
			if glow:
				# Sink into vegetation, with a little lateral scatter.
				pos+=Vector3(.3*cos(f),-.34,.3*sin(f))*alarm
			else:
				# Scatter from the lantern, then home back to the flame.
				pos+=(h.away*.22+Vector3(.36*cos(f),.24+.18*sin(f),.36*sin(f)))*alarm
		pos=h.motion.steer(h,i,pos,-a if not glow else sin(t+f),false,1.55)
		var tr=h.frame(pos,h.motion.agents[i].yaw)
		h.put("body",i,tr)
		for s in [-1,1]:h.put(str(s),i,tr,Vector3.ZERO,Basis(Vector3.BACK,s*(.3+.82*sin((45+4*cos(f))*t+f))))
		if glow:
			h.put("light",i,tr,Vector3(0,0,-.026),Basis.from_scale(Vector3.ONE*glow_scale(h,t,f)))
