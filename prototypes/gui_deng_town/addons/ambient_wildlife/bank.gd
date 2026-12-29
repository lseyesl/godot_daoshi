@tool
extends RefCounted
const Kit=preload("sculpt.gd")
func build(h):
	var m=Kit.new()
	match h.species:
		"frog":
			m.loft([[-.096,.043,0,0],[-.072,.048,.043,.034],[-.027,.051,.062,.048],[.025,.052,.066,.046],[.064,.054,.078,.042],[.089,.049,.066,.031],[.113,.044,.037,.017],[.119,.043,0,0]],"566039","c7b681")
			m.blob(Vector3(0,.033,.071),Vector3(.054,.029,.043),"c1ae73",12)
			for s in [-1,1]:
				m.blob(Vector3(.047*s,.083,.067),Vector3(.029,.028,.03),"758047",12)
				m.blob(Vector3(.053*s,.092,.082),Vector3.ONE*.017,"bc9149",12)
				m.blob(Vector3(.056*s,.094,.095),Vector3(.014,.006,.005),"171617")
				m.blob(Vector3(.059*s,.098,.098),Vector3.ONE*.003,"fff8cb",6)
				m.arc([Vector3(.072*s,.046,.061),Vector3(.061*s,.041,.092),Vector3(.033*s,.042,.115),Vector3(0,.042,.119)],[.002,.002,.002,.001],"312e20")
				m.arc([Vector3(.031*s,.075,-.063),Vector3(.043*s,.088,-.01),Vector3(.046*s,.083,.053)],[.001,.005,.004],"a18b48")
				for k in 4:
					m.blob(Vector3(s*(.014+.006*(k%2)),.093-.004*abs(k-2),-.05+.025*k),Vector3(.009,.005,.012),"353d27")
				m.arc([Vector3(.049*s,.05,.045),Vector3(.078*s,.027,.018),Vector3(.071*s,.008,.076)],[.016,.013,.007],"828245")
				for k in [-1,0,1]:
					m.rod(Vector3(.071*s,.008,.076),Vector3(.071*s+.012*k,.004,.1),.004,.002,"b2a05b")
				var leg=Kit.new()
				leg.blob(Vector3(.018*s,0,0),Vector3(.035,.032,.059),"505f32",12)
				h.part(str(s),leg)
				var foot=Kit.new()
				foot.arc([Vector3.ZERO,Vector3(.025*s,-.01,-.058),Vector3(.033*s,-.02,-.087),Vector3(.044*s,-.026,-.017)],[.017,.014,.009,.006],"888a45",9)
				for k in [-1,0,1]:
					foot.rod(Vector3(.044*s,-.026,-.017),Vector3(.044*s+.014*k,-.03,.016),.005,.001,"aea65d")
				h.part("foot"+str(s),foot)
		"fish":
			m.loft([[-.159,0,0,0],[-.136,0,.012,.022],[-.096,.003,.025,.038],[-.04,.004,.042,.059],[.026,.001,.049,.065],[.082,-.003,.042,.056],[.123,-.006,.029,.036],[.156,-.009,.013,.014],[.16,-.009,0,0]],"476059","d2b782",20)
			m.vane(Vector3(0,.05,.052),Vector3(0,.079,-.105),.026,"ac6238","784630",Vector3.RIGHT)
			for s in [-1,1]:
				m.blob(Vector3(.033*s,.01,.111),Vector3.ONE*.01,"bf975a",10)
				m.blob(Vector3(.039*s,.011,.114),Vector3.ONE*.007,"18181c")
				m.arc([Vector3(.029*s,.037,.074),Vector3(.045*s,0,.073),Vector3(.029*s,-.037,.074)],[.001,.003,.001],"323e38")
				m.vane(Vector3(.037*s,-.01,.057),Vector3(.088*s,-.028,-.036),.021,"d58444","a75430")
				for j in 6:
					m.vane(Vector3(s*.008,.047,.058-.017*j),Vector3(.037*s,.041-.002*j,.034-.017*j),.008,"788260","677454")
			var tail=Kit.new()
			for s in [-1,1]:
				for j in 5:
					tail.vane(Vector3(0,.008*s,-.006),Vector3(0,(j+1)*.014*s,-.07-.01*j),.014,"b75830","e18d44",Vector3.RIGHT)
			h.part("tail",tail)
		"dragonfly","bat":
			var bat=h.species=="bat"
			m.blob(Vector3.ZERO,Vector3(.039,.036,.08) if bat else Vector3(.01,.012,.024),"382c32" if bat else "38998b")
			if not bat:m.rod(Vector3.ZERO,Vector3(0,0,-.113),.008,.002,"39667b")
			for s in [-1,1]:
				var wing=Kit.new()
				if bat:
					m.rod(Vector3(.019*s,.014,.046),Vector3(.033*s,.061,.069),.017,0.,"5e4147")
					if s==1:m.blob(Vector3(0,.009,.053),Vector3(.034,.035,.037),"49343a",12)
					m.blob(Vector3(.017*s,.016,.08),Vector3.ONE*.006,"100e14")
					m.blob(Vector3(.007*s,.002,.088),Vector3(.009,.006,.005),"885151")
					m.arc([Vector3(0,0,.04),Vector3(.064*s,.018,.012),Vector3(.113*s,.027,.074),Vector3(.26*s,0,-.018)],[.012,.009,.007,0.],"211b27")
					var prev=Vector3(0,0,-.08)
					var joint=Vector3(.113*s,.027,.074)
					for pt in [Vector3(.047,-.01,-.045),Vector3(.086,0,-.082),Vector3(.129,0,-.027),Vector3(.16,0,-.052),Vector3(.195,0,0),Vector3(.26,0,-.018)]:
						pt.x*=s
						wing.tri(joint,prev,pt,"493342")
						wing.rod(joint,pt,.005,.001,"241f2c",4)
						prev=pt
					wing.tri(joint,Vector3(0,0,-.08),Vector3(0,0,.056),"382535")
				else:
					m.blob(Vector3(.009*s,.003,.022),Vector3.ONE*.009,"346262")
					for k in 8:
						m.rod(Vector3(0,0,-.011*k-.018),Vector3(0,0,-.011*k-.022),.008-.00056*k,.008-.00056*k,"234042")
					for j in [-1,1]:
						var tip=Vector3(.107*s,0,.037*j)
						wing.vane(Vector3(0,0,.007*j),tip,.014,"82aea9","a8c7ba")
						wing.rod(Vector3(0,.003,.007*j),tip,.0016,.0004,"355451",5)
						for k in 6:
							var a=tip*(.25+k*.1)+Vector3(0,.003,.004*j)
							wing.rod(a,a+Vector3(.006*s,0,.008*j),.0005,.0002,"476760",3)
				h.part(str(s),wing)
		"spider":
			m.loft([[-.034,0,0,0],[-.026,0,.014,.014],[-.013,.003,.019,.018],[0,0,.014,.013],[.008,0,.009,.008],[.017,0,.013,.011],[.027,0,0,0]],"392425","261921",12)
			for s in [-1,1]:
				m.blob(Vector3(s*.005,.008,.02),Vector3.ONE*.003,"100d11")
				m.vane(Vector3(0,.017,-.024),Vector3(.009*s,.018,-.007),.004,"b7804a","93613e")
				var legs=Kit.new()
				for j in 4:
					var knee=Vector3(.032*s,.019,(j-1.5)*.019)
					legs.arc([Vector3(0,0,.009),knee*.66,knee,Vector3(.044*s,-.01,(j-1.5)*.033),Vector3(.051*s,-.018,(j-1.5)*.036)],[.003,.003,.0025,.0015,0.],"3d2928")
					legs.blob(knee,Vector3.ONE*.003,"93613e",6)
				h.part(str(s),legs)
			var silk=Kit.new()
			silk.rod(Vector3.ZERO,Vector3.UP,.001,.001,"bdb798",3)
			h.part("silk",silk)
		"snake":
			m.loft([[-.053,0,0,0],[-.034,0,.026,.021],[-.011,0,.04,.024],[.02,.001,.034,.021],[.048,0,.021,.014],[.054,0,0,0]],"847449","c3ac78")
			for s in [-1,1]:
				m.blob(Vector3(s*.03,.008,.019),Vector3.ONE*.007,"bc8042")
				m.blob(Vector3(s*.034,.008,.021),Vector3(.004,.006,.003),"211610")
				m.rod(Vector3(.037*s,0,-.014),Vector3(.025*s,0,.033),.004,.001,"292115")
			for j in 15:
				var ring=Kit.new()
				var r=.028*(1.-pow(j/15.,3.))
				ring.loft([[-.043,0,0,0],[-.031,0,r*.89,r*.81],[0,0,r,r*.9],[.032,0,r,r*.86],[.043,0,0,0]],"50442e" if j%3==0 else "716848","b19b6a",12)
				ring.vane(Vector3(0,r*.82,-.03),Vector3(0,r*.86,.03),r*.7,"463626","503e29")
				h.part(str(j),ring)
	h.part("body",m)

func animate(h,i,t,f):
	var p:Vector3=h.homes[i]
	var yaw:=atan2(h.route.x,h.route.z)
	var a:float=h.fright-.065*i-.05*(1.+sin(f))
	var u:=smoothstep(.03,.61,a)-smoothstep(3.,4.,a)
	var alarm:float=smoothstep(0.,1.,h.alarm)
	var roll:=0.
	var pitch:=0.
	var scale_by:=1.+.088*sin(3.*f)
	match h.species:
		"frog":
			var takeoff:=smoothstep(.0,.12,a)-smoothstep(.12,.2,a)
			var jump:=clampf((a-.12)/.45,0.,1.)
			var back:=clampf((a-3.-.27*sin(f))/.57,0.,1.)
			var height:=4.*(jump*(1.-jump)+back*(1.-back))
			var face:=1.11*cos(f*2.+i*1.4)+.12*sin(t*1.5+f)
			yaw+=face*(1.-smoothstep(0.,.15,a)+smoothstep(4.,4.6,a))
			yaw+=PI*(smoothstep(2.1,2.69,a)-smoothstep(4.,4.51,a))
			var rise:=maxf(.37,-h.route.y*.54)
			var leap:Vector3=h.route
			if h.cautious_now():leap.x+=.21*sin(f*1.4)
			p+=leap*(jump-back)+Vector3.UP*(rise*height-.009*takeoff)
			if h.cautious_now():p.y-=h.homes[i].y*(jump-back)
			pitch=.44*height*(2.*(jump+back-floor(jump+back))-1.)
			p=h.motion.steer(h,i,p,yaw,false,5.)
			yaw=h.motion.agents[i].yaw
			var torso=h.frame(p,yaw,scale_by)*Transform3D(Basis(Vector3.RIGHT,pitch),Vector3.ZERO)
			var reach=height*(1.-smoothstep(.68,.99,maxf(jump if jump<1. else 0.,back)))
			for s in [-1,1]:
				var hinge=torso*Vector3(.045*s,.033,-.033)
				var room=h.motion.reach(h,i,hinge,torso*Vector3(.12*s,.028,-.095-.1*reach),.017)
				var hip=Vector3(.045*s,.033,-.033-.032*reach*room)
				h.put(str(s),i,torso,hip,Basis(Vector3.RIGHT,-.45*reach))
				var knee=hip+Vector3(.03*s*room,.005*reach,.03-.069*reach*room)
				h.put("foot"+str(s),i,torso,knee,Basis(Vector3.RIGHT,-.27*reach))
		"fish":
			var w:float=t*(.89+.075*sin(f))+f*.38+.12*sin(t+f)+i*.17
			# Break the school away from the disturbance and dive below the surface.
			if h.cautious_now():
				u=alarm
				p+=(h.away*.64+Vector3.DOWN*(.23+.06*sin(f)))*alarm
			p+=h.route*.55*sin(w)+Vector3(.22*cos(w)+u*cos(f)*.38,.009*sin(t*2.+f),u*sin(f)*.38)
			yaw=atan2(h.route.x*.55*cos(w)-.22*sin(w),h.route.z*.55*cos(w))
			yaw+=.13*sin(9.*t+f)
			p=h.motion.steer(h,i,p,yaw,a>4.5,2.6)
			yaw=h.motion.agents[i].yaw
			if h.cautious_now():
				# Occasionally break the opaque river surface with the dorsal fin.
				p.y+=.044*(1.-alarm)*smoothstep(-.3,.94,sin(2.7*t+f))
			pitch=-.29*sin(h.motion.agents[i].eat*6.)+.31*sin(PI*alarm)*(1. if h.activity==h.Activity.FLEE else -1.)
			roll=.23*sin(w)
			h.put("tail",i,h.frame(p,yaw,scale_by),Vector3(0,0,-.118),Basis(Vector3.UP,.57*sin(9.*t+f-.9)))
		"dragonfly","bat":
			var bat=h.species=="bat"
			var w:float=t*(1.9+.18*sin(f) if bat else .94)+f
			if not bat:w+=.48*sin(1.9*t+f)
			var r:float=1.42+.23*sin(t*1.2+f) if bat else .28
			p+=Vector3(cos(w)*r,.23*sin(2*w)+.065*sin(3*t+f),sin(w)*r)
			yaw=-w
			if h.cautious_now():
				if bat:
					# Bank up out of the hunting pass, then resume circling.
					var dive:=smoothstep(.45,1.,sin(t*1.43+f))
					p.y-=dive*.67*(1.-alarm)
					p+=(h.away*.84+Vector3.UP*1.1)*alarm
				else:
					# Pause over water, dart to hunt, climb when approached.
					var dart:=smoothstep(.44,.91,sin(t*1.72+f))
					p+=Vector3(.34*cos(f),-.14,.36*sin(f))*dart
					p+=(h.away*.66+Vector3.UP*(.48+.16*sin(f)))*alarm
					yaw=lerp_angle(yaw,atan2(h.away.x,h.away.z),alarm)
			p=h.motion.steer(h,i,p,yaw,false,5.)
			yaw=h.motion.agents[i].yaw
			roll=.48+.24*sin(w) if bat else .15*sin(w)
			pitch=-.16*cos(2*w)
			var flap:float=sin(((31 if bat else 61)+2.*sin(f))*t+f)
			if bat:flap*=.26+.74*smoothstep(-.9,-.4,sin(t*2.4+f))
			for s in [-1,1]:
				var trunk=h.frame(p,yaw,scale_by)
				var span=.26 if bat else .107
				var free=h.motion.reach(h,i,p,trunk*Vector3(span*s,0,0),.012)
				h.put(str(s),i,trunk,Vector3.ZERO,Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll+s*lerpf(1.38,.84*flap,free)))
		"spider":
			var length=.19+.45*smoothstep(-.86,.74,sin(.84*t+f))
			if h.cautious_now():
				length=lerpf(length,.048,alarm)
			p.y-=length
			h.motion.centers[i]=p
			yaw+=.65*sin(t*.72+f)
			h.put("silk",i,h.frame(p),Vector3.ZERO,Basis.from_scale(Vector3(1,length/h.size_factor,1)))
			for s in [-1,1]:h.put(str(s),i,h.frame(p,yaw,scale_by),Vector3.ZERO,Basis(Vector3.RIGHT,s*.17*sin(t*8.+f)*cos(.84*t+f)))
		"snake":
			# Follow a closed path with lateral waves. Chain links stay one length apart.
			var w:float=t*.53+f
			var side:=Vector3(cos(yaw),0,-sin(yaw))
			if h.cautious_now():
				# Sun on the verge, lift the head, then slide along the escape route.
				var patrol:=.15+.14*sin(w)
				var cover:Vector3=h.refuge.cover(h,i)
				var patrol_pos:Vector3=p+h.route*patrol+side*.13*cos(w)
				p=patrol_pos.lerp(cover,alarm)
				if not h.refuge.origins.is_empty() and h.activity!=h.Activity.RETURN:
					var from:Vector3=h.refuge.origins[i]-Vector3.UP*.033
					p=from.lerp(cover,smoothstep(0.,1.45,h.fright))
					yaw=atan2(cover.x-from.x,cover.z-from.z)
				if h.activity==h.Activity.WATCH:
					yaw+=clampf(wrapf(atan2(h.eye.x,h.eye.z)-yaw,-PI,PI),-.76,.76)
				elif h.activity==h.Activity.RETURN:yaw+=PI
			else:
				p+=h.route*(.5+.5*sin(w))+side*.29*cos(w)
				yaw+=atan2(-.29*sin(w),.5*h.route.length()*cos(w))
			p.y+=.033
			p=h.motion.steer(h,i,p,yaw,false,1.)
			yaw=h.motion.agents[i].yaw
			var lift:=.0
			if h.cautious_now():
				if h.activity==h.Activity.WATCH:lift=.062
				elif h.activity==h.Activity.FLEE:lift=.062*(1.-smoothstep(.0,.24,h.fright))
			p.y+=lift
			var anchor=p
			for j in 15:
				var angle:float=yaw+.61*sin(t*4.-j*.69+f)+j*.081
				var direction=Vector3(sin(angle),0,cos(angle))
				anchor-=direction*.031*h.size_factor*scale_by
				anchor.y=p.y-.005-.021*pow(j/15.,3.)-lift*smoothstep(0.,4.,float(j))
				if h.cautious_now() and h.motion.space:
					var floor_pos=h.motion.agents[i].terrain.floor_at(h,anchor,.2,.23)
					if floor_pos!=null:anchor.y=floor_pos.y+.028-.021*pow(j/15.,3.)+lift*(1.-smoothstep(0.,4.,float(j)))
				h.put(str(j),i,h.frame(anchor,angle,scale_by))
				anchor-=direction*.031*h.size_factor*scale_by
			yaw+=.61*sin(t*4.+f+.69)
	h.put("body",i,h.frame(p,yaw,scale_by),Vector3.ZERO,Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll))
