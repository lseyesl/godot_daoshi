@tool
extends RefCounted
const Kit=preload("sculpt.gd")
func build(h):
	var m=Kit.new()
	if h.species=="rat":
		m.blob(Vector3(0,.061,0),Vector3(.061,.059,.126),"64534a")
		m.rod(Vector3(0,.065,.065),Vector3(0,.04,.202),.057,.011,"796459")
		for s in [-1,1]:
			m.blob(Vector3(.038*s,.113,.101),Vector3(.026,.029,.014),"ac7765")
			m.blob(Vector3(.029*s,.078,.143),Vector3.ONE*.009,"131110",6)
			for k in [-1,1]:
				m.rod(Vector3(.037*s,.04,.07*k),Vector3(.049*s,.008,.07*k+.02),.02,.01,"916554")
		var tail=Kit.new()
		tail.rod(Vector3.ZERO,Vector3(.03,0,-.14),.012,.008,"9b7162")
		tail.rod(Vector3(.03,0,-.14),Vector3(-.04,-.008,-.29),.008,.001,"956052")
		h.part("tail",tail)
	elif h.species=="firefly":
		m.blob(Vector3.ZERO,Vector3(.012,.011,.017),"f2fd91",5)
		m.material.emission_enabled=true
		m.material.emission=Color("cde878")
		m.material.emission_energy_multiplier=2.
	else:
		m.blob(Vector3.ZERO,Vector3(.009,.01,.031),"91705a",6)
		for s in [-1,1]:
			var wing=Kit.new()
			wing.blob(Vector3(s*.032,0,.009),Vector3(.041,.003,.022),"e3c596",6,Basis(Vector3.UP,-s*.39))
			wing.blob(Vector3(s*.022,0,-.021),Vector3(.024,.003,.017),"c39569",6)
			wing.blob(Vector3(s*.042,.003,.014),Vector3(.008,.001,.007),"83593f",5)
			h.part(str(s),wing)
	h.part("body",m)

func animate(h,i,t,f):
	var base:Vector3=h.homes[i]
	if h.species=="rat":
		var a:float=h.fright-.067*i
		var u:=smoothstep(0.,1.,a)-smoothstep(4.,6.,a)
		var b:=atan2(h.route.x,h.route.z)
		var p:Vector3=base+h.route*u
		p.y+=absf(sin(t*24.))*.014*sin(PI*u)
		var tr=h.frame(p,b+PI*smoothstep(3.7,4.,a)-PI*smoothstep(6.,6.4,a)+.13*sin(t*7.+f))
		h.ground_shadow(i,p,b)
		h.put("body",i,tr)
		h.put("tail",i,tr,Vector3(0,.028,-.09),Basis(Vector3.UP,.21*sin(t*9.+f)))
	elif h.species=="moth":
		var a=t*(2.55+.4*sin(f))+f
		var pos=base*.38+Vector3(cos(a)*.18,sin(a*1.6)*.15,sin(a)*.15)
		var tr=h.frame(pos,-a)
		h.put("body",i,tr)
		for s in [-1,1]:h.put(str(s),i,tr,Vector3.ZERO,Basis(Vector3.BACK,s*(.3+.82*sin(45*t+f))))
	else:
		var pos=base+Vector3(sin(t+f),sin(t*1.27+2*f),cos(t*.7+f))*.26
		h.put("body",i,h.frame(pos,0,.09+.91*smoothstep(-.65,.86,sin(t*2.7+f))))
