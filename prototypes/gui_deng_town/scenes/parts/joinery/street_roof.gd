extends RefCounted
## Input dimensions are the reserved plot, including both bargeboards.
const OVERHANG=.36
static func build(width,depth,grade,seed_id):
	var m=preload("timber.gd").new()
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_id
	var half=width*.5-.09
	var run=depth*.5-.055
	var rise=clampf(run*.59,1.06,2.1)
	var point=func(x,t):
		var u=absf(t)
		var curl=.24*pow(absf(x)/half,5)*pow(u,3)
		return Vector3(x,rise*(1.-u)*(1.-.33*u)+curl,t*run)
	var cols=ceili(half*2/.24)
	var rows=ceili(run/.33)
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
				if not chip:
					m.quad(a+h-shift,a+h+rib,d+lip+rib,d+lip-shift,"626666")
					m.quad(a+h+rib,a+h+shift,d+lip+shift,d+lip+rib,"383e40")
				if j==rows-1:
					# Follow the swept edge rather than stepping horizontal boxes.
					m.beam(d-Vector3.UP*.065,c-Vector3.UP*.065,.096,.146,"483126")
					if not chip:
						m.quad(d+lip-shift,d+lip+rib,d+lip+shift,d+h,"41464a")
					if i>0 and i<cols-1:
						m.quad(a,b,Vector3(b.x,-.012,b.z),Vector3(a.x,-.012,a.z),"39271e")
						if i%2==1:
							m.beam(a-Vector3.UP*.069,d-Vector3.UP*.069,.098,.112,"694633")
			for side in [-1,1]:
				var p=point.call(s*half,t*side)
				var q=point.call(s*half,u*side)
				m.beam(p+Vector3.UP*.052,q+Vector3.UP*.052,.158,.19,"373b3d")
		m.box(Vector3(s*(half-.165),rise+.225,0),Vector3(.342,.143,.215),"36383b",s*.56)
	m.box(Vector3(0,rise+.103,0),Vector3(width-.14,.251,.25),"33373a")
	var mesh=m.finish()
	mesh.surface_get_material(0).cull_mode=BaseMaterial3D.CULL_DISABLED
	return mesh
