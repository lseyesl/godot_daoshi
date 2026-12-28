extends "../specimen.gd"
## Two calligraphic profiles in world metres. The pass opens to -X. The willow
## leans toward the river (+X), keeping long streamers off the quay behind it.
## A stem's final point supports the brush cluster. Never resample joints by LOD.

func grow():
	bark=Color("614f42" if species==Species.PINE else "584d40")
	if species==Species.PINE:
		_pass_pine()
	else:
		_bank_willow()

# Control points carry a radius in metres. Both near levels use exactly the
# same curved paths and foliage. Reduce the number of sides before cutting
# secondary twigs. Stem endpoints are preserved even at skyline distances.
func _stroke(knots:Array,weight:int):
	var path:Array[Vector3]=[]
	var radii:Array[float]=[]
	for knot in knots:
		path.append(Vector3(knot[0],knot[1],knot[2]))
		radii.append(knot[3])
	var sides:int=[[13,9,6,5],[8,5,4,3],[5,3,3,3]][weight][tier]
	if (weight==0 and tier<2) or (weight==1 and tier==0):
		sweep_wood(path,radii,sides,weight==0)
	else:
		bent_wood(path,radii,bark,sides,weight==0,weight==0)

func _feet(first:Vector3):
	if tier==3:return
	for i in (6 if tier<2 else 4):
		var d:=radial([.1,2.54,4.74,1.31,3.48,5.32][i])
		var length:float=[1.09,1.39,1.03,.87,.96,1.2][i]
		var toe:=d*length
		toe.y=-.22
		var heel:=first.lerp(toe,.47)+d.cross(Vector3.UP)*.14
		heel.y=.51+d.z*.11 if species==Species.PINE else .2
		var knee:=heel.lerp(toe,.68)-d.cross(Vector3.UP)*.09
		knee.y=.32+d.z*.13 if species==Species.PINE else .08
		bent_wood([first,heel,knee,toe],[.26,.155,.092,.024],bark,[7,4,3][tier],true,true)

func _pass_pine():
	_feet(Vector3(.125,.81,-.09))
	_stroke([[0,-.33,0,.61],[.08,.22,-.02,.48],[.14,.66,-.09,.43],
		[.29,1.19,-.23,.37],[.75,1.58,-.49,.35],[.96,1.99,-.84,.33],
		[.81,2.43,-1.03,.33],[.46,2.68,-1.18,.26],[-.03,2.83,-1.33,.229],
		[-.15,3.1,-1.52,.156],[-.72,3.2,-1.68,.123],[-1.2,3.49,-1.62,.092],
		[-2.33,3.57,-1.38,.064],[-3.07,3.86,-1.51,.015]],0)
	# The long arm bows back over the road. Above it a second leader
	# catches wind in the other direction, leaving the fork open to sky.
	_stroke([[.81,2.43,-1.03,.216],[1.06,2.89,-1.35,.19],[.93,3.26,-1.85,.177],
		[1.25,3.81,-2.53,.15],[.98,4.36,-2.64,.119],[.31,4.66,-2.48,.085],
		[.21,5.12,-2.54,.056],[-.14,5.56,-2.72,.027],[-.75,6.08,-2.84,.012]],1)
	_stroke([[-.03,2.83,-1.33,.131],[-.16,3.44,-.9,.106],[-.73,3.86,-.58,.087],
		[-.65,4.19,-.18,.055],[-1.21,4.54,.05,.014]],1)
	_stroke([[-.03,2.83,-1.33,.09],[-.56,2.67,-1.93,.072],[-.89,2.84,-2.37,.038],[-1.7,2.72,-2.61,.014]],1)
	_stroke([[.93,3.26,-1.85,.132],[1.08,3.67,-1.28,.105],[1.04,4.16,-.36,.066],[.78,4.22,.35,.019]],1)
	_stroke([[.31,4.66,-2.48,.065],[.02,4.61,-2.92,.051],[-.63,4.65,-3.35,.029],[-.85,4.81,-3.9,.01]],1)
	_stroke([[.21,5.12,-2.54,.048],[.58,5.61,-2.16,.034],[.87,5.72,-1.76,.015]],1)
	_stroke([[.46,2.68,-1.18,.073],[.36,2.9,-.43,.054],[-.11,3.41,.24,.036],[-.56,3.54,.77,.017]],1)
	_stroke([[-1.2,3.49,-1.62,.066],[-1.82,3.28,-1.03,.052],[-2.49,3.28,-.95,.035],[-2.9,3.4,-.46,.01]],1)
	if tier<3:
		_stroke([[-2.33,3.57,-1.38,.035],[-2.91,3.51,-1.64,.024],[-3.46,3.67,-1.55,.012],[-4.16,3.68,-1.26,.005]],2)
		_stroke([[-3.46,3.67,-1.55,.014],[-3.95,3.87,-1.65,.01],[-4.25,3.97,-1.42,.003]],2)
		_stroke([[.81,2.43,-1.03,.077],[.95,2.53,-.56,.046],[.86,2.79,-.24,.018],[.92,2.91,-.11,.004]],2)
		_stroke([[.95,2.53,-.56,.03],[.79,2.55,-.49,.012],[.62,2.74,-.52,.004]],2)
	_stroke([[-.65,4.19,-.18,.044],[-.44,4.5,.12,.022],[-.17,4.6,.38,.011]],2)
	for pad in [[-3.07,3.86,-1.51,1.32],[-1.2,3.49,-1.62,1.03],[-.75,6.08,-2.84,1.57],
		[-1.21,4.54,.05,1.08],[-1.7,2.72,-2.61,.77],[.78,4.22,.35,.72],
		[-.85,4.81,-3.9,1.1],[.87,5.72,-1.76,.85],[-.56,3.54,.77,.72],
		[-2.9,3.4,-.46,.82],[-.17,4.6,.38,.76],[1.25,3.81,-2.53,.72]]:
		_needles(Vector3(pad[0],pad[1],pad[2]),pad[3])

# Overlapping groups of low, slanted fans. The first strokes of each group
# carry the silhouette, so thinning the interior preserves its irregular edge.
func _needles(p:Vector3,r:float):
	_paint_rng.seed=hash([detail.seed,p,45])
	var sweep:=radial(_paint_rng.randf_range(-.45,.45))
	var phase:=_paint_rng.randf()*TAU
	var count:int=[46,46,23,12][tier]
	var gain:float=[1.,1.,1.25,1.59][tier]
	for i in count:
		var side:int=[0,-1,1][i%3]
		var start:=p+sweep*(r*side*.39)
		var d:=radial(phase+i*GOLDEN_ANGLE)
		var up:=_paint_rng.randf_range(-.13,.29)+(.076 if side==0 else 0.)
		start.y+=r*(.09-side*.024)
		var reach_factor:=_paint_rng.randf_range(.55,.89)
		var tip:=start+r*(d*reach_factor+Vector3.UP*up)
		var wing:=d.cross(Vector3.UP).rotated(d,_paint_rng.randf_range(-.4,.4))
		wing*=gain*r*_paint_rng.randf_range(.52,.78)
		var tile:=Vector2(_paint_rng.randi_range(0,3),species)
		var tone:=shade(Color("486249"),.73+up*1.14)
		_leaf_strip(start,tip,wing,wing*.85,tile,tone,0.,1.,0.,.8)

func _bank_willow():
	_feet(Vector3(.15,.38,-.06))
	_stroke([[0,-.35,0,.66],[.11,.24,-.05,.53],[.4,.74,-.2,.42],
		[.71,1.45,-.28,.383],[1.21,2.04,-.41,.313],[1.76,2.46,-.55,.266],
		[2.48,2.88,-.62,.221],[3.02,3.08,-.54,.173],[3.58,2.94,-.31,.131],
		[4.19,3.05,-.1,.097],[4.69,3.28,.22,.069],[5.24,3.14,.59,.014]],0)
	_stroke([[1.76,2.46,-.55,.231],[1.54,3.03,-.68,.203],[1.08,3.46,-.51,.164],
		[.74,3.83,-.4,.142],[.77,4.27,-.36,.128],[.99,4.93,-.39,.098],
		[1.48,5.57,-.63,.078],[1.75,6.33,-.7,.046],[2.04,7.07,-1.19,.011]],1)
	_stroke([[.74,3.83,-.4,.116],[.2,4.19,.23,.076],[-.52,4.36,.68,.057],[-1.33,4.15,.91,.016]],1)
	_stroke([[.99,4.93,-.39,.077],[.36,5.66,-.18,.064],[.14,6.26,.17,.032],[-.49,6.36,.71,.011]],1)
	_stroke([[1.75,6.33,-.7,.043],[2.09,6.16,-.49,.032],[2.55,6.48,.45,.014]],1)
	_stroke([[3.02,3.08,-.54,.12],[3.29,3.53,-.89,.102],[3.58,4.01,-1.33,.093],
		[3.94,4.98,-1.52,.068],[4.3,5.28,-1.66,.015]],1)
	_stroke([[3.58,4.01,-1.33,.067],[3.98,4.31,-.45,.051],[3.98,4.79,.62,.019]],1)
	_stroke([[2.48,2.88,-.62,.085],[2.26,3.28,-1.23,.064],[2.44,3.54,-1.67,.013]],1)
	_stroke([[1.21,2.04,-.41,.093],[1.38,2.26,.13,.069],[1.29,2.84,.89,.041],[1.04,3.59,1.45,.015]],1)
	if tier<3:
		_stroke([[3.94,4.98,-1.52,.042],[4.63,5.16,-1.69,.036],[5.27,5.31,-1.83,.023],[5.76,5.2,-1.52,.012],[6.12,4.81,-1.41,.004]],2)
		_stroke([[5.27,5.31,-1.83,.022],[5.52,5.01,-2.04,.011],[5.84,4.83,-2.3,.004]],2)
		_stroke([[1.75,6.33,-.7,.04],[2.45,6.34,-1.16,.031],[3.21,6.27,-1.25,.014],[3.68,5.93,-1.45,.004]],2)
	for pad in [[5.24,3.14,.59,1.23,2.65],[-1.33,4.15,.91,1.24,1.79],[-.49,6.36,.71,1.32,2.12],
		[2.04,7.07,-1.19,1.16,1.72],[2.55,6.48,.45,.94,1.85],[4.3,5.28,-1.66,1.02,2.24],
		[3.98,4.79,.62,1.03,2.06],[2.44,3.54,-1.67,.8,1.29],[1.04,3.59,1.45,.9,1.28]]:
		_drape(Vector3(pad[0],pad[1],pad[2]),pad[3],pad[4])

# Arching shoots fan outward from the end of a bough then turn down under
# gravity. Every repeated brush joins the stem of its predecessor. Wind
# weights increase along the whole drooping shoot rather than each tile.
func _drape(p:Vector3,r:float,drop:float):
	_paint_rng.seed=hash([detail.seed,p,82])
	var phase:=_paint_rng.randf()*TAU
	var count:int=[32,32,19,12][tier]
	var width_scale:float=[1.,1.,1.08,1.22][tier]
	for i in count:
		var d:=radial(phase+i*GOLDEN_ANGLE+_paint_rng.randf_range(-.12,.12))
		var extent:=r*_paint_rng.randf_range(.49,1.1)
		var fall:=drop*_paint_rng.randf_range(.28,.8)
		if i<6:fall=drop*_paint_rng.randf_range(.81,1.)
		if i%3==2:fall*=.45
		var rise:=r*_paint_rng.randf_range(.19,.58)
		var width:=_paint_rng.randf_range(.73,1.01)*width_scale
		var tilt:=_paint_rng.randf_range(-.75,.75)
		var side:=d.cross(Vector3.UP)
		if i%3==0:side=radial(-.72+tilt*.5)
		var tile:=Vector2(_paint_rng.randi_range(0,3),species)
		var column:=int(tile.x)
		var shift:float=(128.-WILLOW_STEM_X[column])/256.
		var steps:=clampi(ceili(fall/.67)+1,3,5)
		# Keep the same knots and atlas repeats for every surviving strand.
		var start:=p
		var wing:=side.rotated(d,tilt*.49)*width
		var color:=shade(Color("859655"),.73+.4*rise)
		for j in steps:
			var t:=(j+1.)/steps
			var u:=float(j)/steps
			var end:=p+d*extent*(1.-exp(-3.6*t))+Vector3.UP*(rise*4.*t*(1.-t)-fall*t*sqrt(t))
			end+=side*.14*sin(t*3.+phase)+Vector3.RIGHT*.09*t*t
			var edge:=side.rotated(Vector3.UP,tilt*.6+.42*t)*width*(1.-.48*t)
			var tip:=end+edge*shift
			_leaf_strip(start,tip,wing,edge,tile,color,8./256.,1. if j==steps-1 else 228./256.,u*u,t*t)
			wing=edge
			start=end
