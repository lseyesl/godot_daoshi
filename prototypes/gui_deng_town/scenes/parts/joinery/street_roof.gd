extends RefCounted
## Input dimensions are the reserved plot, including both bargeboards.
const OVERHANG=.36
enum Form { GABLE, FIREWALL, MONITOR, SWEPT }

static func form_for(id:int,tall:bool)->Form:
	if id in [2,5,9,33,41]:return Form.MONITOR
	if id in [3,7,14,31] or id%6==0:return Form.FIREWALL
	if tall or id%4==0 or id==15:return Form.SWEPT
	return Form.GABLE

static func ridge_height(run,form):
	return clampf(run*[.59,.65,.49,.72][form],1.06,2.24)

static func build(width,depth,grade,seed_id,form=Form.GABLE,distant=false,compact=false):
	var m=preload("timber.gd").new()
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_id
	var half=width*.5-.09
	var run=depth*.5-.055
	var rise=ridge_height(run,form)
	var turn=[.24,.09,.19,.4][form]
	var point=func(x,t):
		var u=absf(t)
		var curl=turn*pow(absf(x)/half,5)*pow(u,3)
		return Vector3(x,rise*(1.-u)*(1.-.33*u)+curl,t*run)
	var cols=ceili(half*2/.24)
	var rows=ceili(run/.33)
	if compact:
		cols=maxi(9,ceili(half*2/.43))
		rows=maxi(5,ceili(run/.53))
	if distant:
		cols=maxi(7,ceili(half*2/.86))
		rows=maxi(4,ceili(run))
	# Add explicit cuts at both wall planes. Tile edges, gables and the
	# curved tympanum now share vertices, even on the smallest lots.
	var wall=width*.5-OVERHANG
	var limit=(depth*.5-OVERHANG)/run
	var xs=[-half]
	for i in cols-1:xs.append(lerpf(-wall,wall,float(i)/(cols-2)))
	xs.append(half)
	var cuts=[]
	for i in rows:cuts.append(limit*i/(rows-1))
	cuts.append(1.)
	for s in [-1,1]:
		var wall_x=s*wall
		for j in rows:
			var t=cuts[j]
			var u=cuts[j+1]
			# Gable follows the same profile, clipped at the outer wall.
			if t<limit:
				for side in [-1,1]:
					var v=point.call(wall_x,t*side)
					var w=point.call(wall_x,minf(u,limit)*side)
					m.quad(v,w,Vector3(wall_x,-.012,w.z),Vector3(wall_x,-.012,v.z),"503729")
			for i in cols:
				var x=xs[i]
				var a=point.call(x,s*t)
				var b=point.call(xs[i+1],s*t)
				var c=point.call(xs[i+1],s*u)
				var d=point.call(x,s*u)
				var chip=rng.randf()<grade*.045
				var h=Vector3.UP*(.008 if chip else .042)
				var lip=h+Vector3.UP*.024
				var tint=Color("474e51").darkened(.025*grade+rng.randf_range(.02,.19)+(.28 if chip else 0.))
				m.quad(a+h,b+h,c+lip,d+lip,tint)
				m.quad(a,b,c,d,"312622")
				m.quad(d,c,c+lip,d+lip,"292d30")
				var shift=Vector3.RIGHT*.036
				var rib=Vector3.UP*.045
				if not chip and not distant:
					m.quad(a+h-shift,a+h+rib,d+lip+rib,d+lip-shift,"626666")
					m.quad(a+h+rib,a+h+shift,d+lip+shift,d+lip+rib,"383e40")
				if j==rows-1:
					# Follow the swept edge rather than stepping horizontal boxes.
					m.beam(d-Vector3.UP*.065,c-Vector3.UP*.065,.096,.146,"483126")
					if not chip and not distant:
						m.quad(d+lip-shift,d+lip+rib,d+lip+shift,d+h,"41464a")
					if i>0 and i<cols-1:
						m.quad(a,b,Vector3(b.x,-.012,b.z),Vector3(a.x,-.012,a.z),"39271e")
						if i%2==1:
							m.beam(a-Vector3.UP*.069,d-Vector3.UP*.069,.098,.112,"694633")
			for side in [-1,1]:
				var p=point.call(s*half,t*side)
				var q=point.call(s*half,u*side)
				m.beam(p+Vector3.UP*.052,q+Vector3.UP*.052,.158,.19,"373b3d")
		if form==Form.FIREWALL:
			# Stepped masonry follows the rake. Each course has a stone coping.
			for band in 5:
				var z=(band-2)*run*.36
				var t=maxf(0.,absf(z)/run-.18)
				var h=rise*(1.-t)*(1.-.33*t)+.35
				var at=Vector3(s*(wall+.034),0,z)
				m.box(at+Vector3.UP*(h*.5-.04),Vector3(.19,h+.08,run*.36+.001),"918674")
				m.box(at+Vector3.UP*(h-.086),Vector3(.22,.092,run*.36+.013),"605954")
				m.box(at+Vector3.UP*h,Vector3(.27,.105,run*.36+.071),"343739")
				for j in 5:
					m.box(at+Vector3(0,h+.059,(j-2)*run*.072),Vector3(.29,.052,run*.067),"48494a")
		else:
			m.box(Vector3(s*(half-.165),rise+.225,0),Vector3(.342,.143,.215),"36383b",s*.56)
	m.box(Vector3(0,rise+.103,0),Vector3(width-.14,.251,.25),"33373a")
	if form==Form.MONITOR:
		# Raised timber ridge vent, embedded in both slopes.
		var span=width*.48
		m.box(Vector3(0,rise+.12,0),Vector3(span,1.07,.95),"302521")
		for side in [-1,1]:
			var x_end=side*span*.5
			m.quad(Vector3(x_end,rise+.62,-.59),Vector3(x_end,rise+.96,-.022),Vector3(x_end,rise+.96,.022),Vector3(x_end,rise+.62,.59),"493324")
			for j in 3:
				m.box(Vector3(0,rise+.28+j*.126,.49*side),Vector3(span,.043,.076),"795238")
			for j in 5:
				m.box(Vector3((j-2)*span*.24,rise+.38,.51*side),Vector3(.081,.54,.087),"4a3025")
			var count=ceili((span+.55)/.195)
			var pitch=(span+.55)/count
			for j in count:
				var x=(j-(count-1)*.5)*pitch
				var a=Vector3(x,rise+.96,0)
				var b=Vector3(x,rise+.58,side*.83)
				m.beam(a,b,pitch+.004,.093,"343a3b")
				m.beam(a+Vector3.UP*.062,b+Vector3.UP*.062,.047,.056,"505555")
		m.box(Vector3(0,rise+1.,0),Vector3(span+.72,.171,.172),"313536")
	if not distant and not compact:
		# Capped ridge, with raised seams over the spine.
		var count_caps=maxi(3,ceili(width/.46))
		var pitch_cap=width/count_caps
		for cap in count_caps:
			var cx=(cap+.5)*pitch_cap-width*.5
			m.box(Vector3(cx,rise+.234,0),Vector3(pitch_cap-.006,.094,.222),"505451" if cap%3 else "484d4d")
			m.box(Vector3(cx-pitch_cap*.43,rise+.241,0),Vector3(.04,.105,.236),"626460")
	var mesh=m.finish()
	mesh.surface_get_material(0).cull_mode=BaseMaterial3D.CULL_DISABLED
	return mesh
