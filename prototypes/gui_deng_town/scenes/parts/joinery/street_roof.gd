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
	var step=half*2/cols
	for s in [-1,1]:
		var wall_x=s*(width*.5-OVERHANG)
		for j in rows:
			var t=float(j)/rows
			var u=float(j+1)/rows
			# Gable follows the same profile, clipped at the outer wall.
			var limit=(depth*.5-OVERHANG)/run
			if t<limit:
				for side in [-1,1]:
					var v=point.call(wall_x,t*side)
					var w=point.call(wall_x,minf(u,limit)*side)
					m.quad(v,w,Vector3(wall_x,-.07,w.z),Vector3(wall_x,-.07,v.z),"503729")
			for i in cols:
				var x=-half+step*i
				var a=point.call(x,s*t)
				var b=point.call(x+step,s*t)
				var c=point.call(x+step,s*u)
				var d=point.call(x,s*u)
				var chip=rng.randf()<grade*.045
				var h=Vector3.UP*(.008 if chip else .042)
				var lip=h+Vector3.UP*.024
				var tint=Color("474e51").darkened(rng.randf_range(.02,.19)+(.28 if chip else 0.))
				m.quad(a+h,b+h,c+lip,d+lip,tint)
				m.quad(a,b,c,d,"312622")
				m.quad(d,c,c+lip,d+lip,"292d30")
				if not chip:
					var rib=Vector3.UP*.045
					var shift=Vector3.RIGHT*.036
					m.quad(a+h-shift,a+h+rib,d+lip+rib,d+lip-shift,"626666")
					m.quad(a+h+rib,a+h+shift,d+lip+shift,d+lip+rib,"383e40")
				if j==rows-1:
					m.box((d+c)*.5-Vector3.UP*.073,Vector3(step+.006,.163,.104),"472f23")
			for side in [-1,1]:
				var p=point.call(s*half,t*side)
				var q=point.call(s*half,u*side)
				m.beam(p+Vector3.UP*.052,q+Vector3.UP*.052,.158,.19,"373b3d")
		m.box(Vector3(s*(half-.165),rise+.225,0),Vector3(.342,.143,.215),"36383b",s*.56)
	m.box(Vector3(0,rise+.103,0),Vector3(width-.14,.251,.25),"33373a")
	var mesh=m.finish()
	mesh.surface_get_material(0).cull_mode=BaseMaterial3D.CULL_DISABLED
	return mesh
