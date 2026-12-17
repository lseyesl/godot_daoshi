@tool
extends RefCounted
const Kit=preload("sculpt.gd")
func build(h):
	var m=Kit.new()
	match h.species:
		"frog":
			m.blob(Vector3(0,.048,0),Vector3(.072,.049,.087),"626538")
			m.blob(Vector3(0,.052,.052),Vector3(.078,.044,.06),"859354")
			for s in [-1,1]:
				m.blob(Vector3(.05*s,.091,.07),Vector3.ONE*.019,"dcb668",6)
				m.blob(Vector3(.05*s,.095,.085),Vector3(.013,.009,.008),"171617",6)
				m.rod(Vector3(.046*s,.047,.05),Vector3(.074*s,.007,.101),.018,.01,"888a45")
				var leg=Kit.new()
				leg.blob(Vector3(s*.022,0,0),Vector3(.034,.031,.058),"505f32")
				leg.rod(Vector3(.027*s,0,-.03),Vector3(.06*s,-.021,.049),.015,.006,"94a355")
				h.part(str(s),leg)
		"fish":
			m.blob(Vector3.ZERO,Vector3(.048,.063,.161),"60726a")
			m.blob(Vector3(0,-.022,.016),Vector3(.046,.041,.129),"c4ac72")
			m.tri(Vector3(0,.054,.04),Vector3(0,.101,-.067),Vector3(0,.04,-.1),"914832")
			for s in [-1,1]:
				m.blob(Vector3(.034*s,.012,.102),Vector3.ONE*.009,"16151b",5)
				m.tri(Vector3(.04*s,0,.04),Vector3(.086*s,-.01,-.052),Vector3(.03*s,0,-.046),"d58444")
			var tail=Kit.new()
			for s in [-1,1]:
				tail.tri(Vector3.ZERO,Vector3(0,.067*s,-.112),Vector3(0,0,-.075),"cb6838")
			h.part("tail",tail)
		"dragonfly","bat":
			var bat=h.species=="bat"
			m.blob(Vector3.ZERO,Vector3(.039,.036,.08) if bat else Vector3(.01,.012,.024),"382c32" if bat else "38998b")
			if not bat:m.rod(Vector3.ZERO,Vector3(0,0,-.113),.008,.002,"39667b")
			for s in [-1,1]:
				var wing=Kit.new()
				if bat:
					m.rod(Vector3(.019*s,.014,.046),Vector3(.033*s,.061,.069),.017,0.,"5e4147")
					var prev=Vector3(0,0,-.08)
					var joint=Vector3(.113*s,.027,.074)
					for pt in [Vector3(.047,-.01,-.045),Vector3(.086,0,-.082),Vector3(.129,0,-.027),Vector3(.16,0,-.052),Vector3(.195,0,0),Vector3(.26,0,-.018)]:
						pt.x*=s
						wing.tri(joint,prev,pt,"493342")
						wing.rod(joint,pt,.005,.001,"241f2c",4)
						prev=pt
					wing.tri(joint,Vector3(0,0,-.08),Vector3(0,0,.056),"382535")
				else:
					for j in [-1,1]:
						wing.blob(Vector3(s*.05,0,.017*j),Vector3(.048,.002,.011),"93c1bd",5,Basis(Vector3.UP,-s*j*.23))
				h.part(str(s),wing)
		"spider":
			m.blob(Vector3.ZERO,Vector3(.017,.018,.024),"422a26",6)
			for s in [-1,1]:
				for j in 4:
					var knee=Vector3(.032*s,.019,(j-1.5)*.019)
					m.rod(Vector3.ZERO,knee,.004,.002,"302022",4)
					m.rod(knee,Vector3(.048*s,-.018,(j-1.5)*.036),.003,.001,"372620",4)
			var silk=Kit.new()
			silk.rod(Vector3.ZERO,Vector3.UP,.001,.001,"bdb798",3)
			h.part("silk",silk)
		"snake":
			m.blob(Vector3.ZERO,Vector3(.035,.022,.052),"8b8050")
			for s in [-1,1]:m.blob(Vector3(s*.03,.008,.019),Vector3.ONE*.006,"231615",5)
			for j in 15:
				var ring=Kit.new()
				var r=.028*(1.-pow(j/15.,3.))
				ring.blob(Vector3.ZERO,Vector3(r,r,.052),"50442e" if j%3==0 else "716848",6)
				h.part(str(j),ring)
	h.part("body",m)

func animate(h,i,t,f):
	var p:Vector3=h.homes[i]
	var yaw:=atan2(h.route.x,h.route.z)
	var a:float=h.fright-.08*i
	var u:=smoothstep(.03,.61,a)-smoothstep(3.,4.,a)
	match h.species:
		"frog":
			p+=h.route*u+Vector3.UP*.37*sin(PI*u)
			yaw+=PI*(smoothstep(2.6,3.,a)-smoothstep(4.,4.3,a))
			for s in [-1,1]:h.put(str(s),i,h.frame(p,yaw),Vector3(.05*s,.033,-.031-.072*sin(PI*u)))
		"fish":
			var w:float=t+f*.24
			p+=h.route*.55*sin(w)+Vector3(.18*cos(w)+u*cos(f)*.38,0,u*sin(f)*.38)
			yaw=atan2(h.route.x*.55*cos(w)-.18*sin(w),h.route.z*.55*cos(w))
			h.put("tail",i,h.frame(p,yaw),Vector3(0,0,-.118),Basis(Vector3.UP,.57*sin(12*t+f)))
		"dragonfly","bat":
			var bat=h.species=="bat"
			var w:float=t*(1.9 if bat else .94)+f
			var r:=1.42 if bat else .28
			p+=Vector3(cos(w)*r,.23*sin(2*w),sin(w)*r)
			yaw=-w
			for s in [-1,1]:h.put(str(s),i,h.frame(p,yaw),Vector3.ZERO,Basis(Vector3.BACK,s*.84*sin((31 if bat else 61)*t+f)))
		"spider":
			var length=.43+.27*sin(t+f)
			p.y-=length
			h.put("silk",i,h.frame(p),Vector3.ZERO,Basis.from_scale(Vector3(1,length/h.size_factor,1)))
		"snake":
			var origin=h.frame(p+h.route*(.5+.5*sin(t*.52+f)),yaw)
			for j in 15:
				var w=t*5.-j*.61+f
				h.put(str(j),i,origin,Vector3(.061*sin(w),.028,-.061*(j+1)),Basis(Vector3.UP,.5*cos(w)))
			p=origin*Vector3(.061*sin(t*5.+f+.61),.033,0)
	h.put("body",i,h.frame(p,yaw))
