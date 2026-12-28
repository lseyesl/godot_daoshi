extends "grain.gd"
## Two calligraphic profiles in world metres. The pass opens to -X. The willow
## leans toward the river (+X), keeping long streamers off the quay behind it.
## The stem endpoints and branching knots remain fixed across levels.

func grow():
	grain.clear()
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
	var sides:int=[[13,9,6,5],[8,5,3,3],[5,3,3,3]][weight][tier]
	if species==Species.PINE:
		sides=[[11,8,5,4],[7,5,3,3],[4,3,3,3]][weight][tier]
		if tier==3 and weight==2 and path.size()>3:
			# Thin stems only. Their ends are retained and the bend nearest
			# the tip stays under each brush, no straight root-to-tip tubes.
			path.remove_at(1)
			radii.remove_at(1)

		_fluted(path,radii,weight==0,sides)
		return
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
		heel.y=.2
		var knee:=heel.lerp(toe,.68)-d.cross(Vector3.UP)*.09
		knee.y=.08
		bent_wood([first,heel,knee,toe],[.26,.155,.092,.024],bark,[7,4,3][tier],true,true)

# A fan low over the road, followed by a lighter leader which turns back
# uphill. The sweep has to follow the shelf between the road and the rocks.
# The heel flares extend down the exposed bank, not vertically into the air.
func _pass_pine():
	var collar:=Vector3(.13,.93,.03)
	if tier<3:
		for i in (6 if tier<2 else 3):
			var d:=radial([3.81,2.58,4.85,5.66,3.17,1.83][i])
			var toe:=d*float([1.45,1.3,1.43,1.12,1.27,1.02][i])
			toe.y=.29+.22*toe.z+.14*toe.x
			var heel:=collar.lerp(toe,.45)+d.cross(Vector3.UP)*.13
			var knee:=heel.lerp(toe,.61)-d.cross(Vector3.UP)*.08
			var radius:=.32-.018*i
			bent_wood([collar,heel,knee,toe],[radius,.58*radius,.32*radius,.018],bark,[7,4,3][tier],true,true)

	# The first sweep turns from the root flare through the shoulder.
	# Broaden the outer curve and taper slowly through the loaded fork.
	_stroke([[0,-.21,0,.64],[.03,.32,.02,.59],[.1,.76,.04,.49],
		[.24,1.12,.16,.414],[.48,1.46,.39,.363],[.8,1.77,.74,.346],
		[1.01,2.11,1.03,.329],[1.02,2.41,1.17,.304],[.85,2.66,1.21,.289],
		[.53,2.78,1.08,.259],[.12,2.81,.69,.23],[-.27,2.78,.3,.203],
		[-.61,2.91,-.13,.178],[-.92,3.07,-.35,.16],
		[-1.23,3.05,-.51,.135],[-1.56,3.14,-.69,.113],[-1.84,3.07,-.96,.087],
		[-2.28,2.99,-1.14,.081],[-2.64,3.12,-1.33,.073],[-2.8,3.44,-1.41,.046],
		[-3.29,3.62,-1.57,.014]],0)
	_stroke([[-1.84,3.07,-.96,.052],[-2.03,2.87,-1.19,.045],[-2.36,2.77,-1.48,.032],
		[-2.53,2.66,-1.94,.013]],2)
	_stroke([[-1.23,3.05,-.51,.103],[-1.61,3.35,-.42,.08],[-1.72,3.56,-.13,.056],
		[-2.08,3.7,.12,.022]],1)
	# An open fork instead of a vertical stem through every pad.
	_stroke([[.85,2.66,1.21,.227],[.95,2.92,1.66,.202],[1.19,3.15,1.93,.171],
		[1.32,3.52,1.97,.143],[1.15,3.77,1.82,.136],[.86,3.91,1.62,.119],
		[.8,4.19,1.43,.11],[.96,4.52,1.63,.098],[.93,4.8,1.88,.076],
		[.66,4.98,1.92,.048],[.33,5.13,2.12,.011]],1)
	_stroke([[.53,2.78,1.08,.171],[.33,3.13,.84,.151],[.11,3.34,.67,.127],
		[-.27,3.39,.42,.097],[-.55,3.57,.29,.069],[-.71,3.93,-.1,.043],
		[-.99,4.05,-.42,.014]],1)
	_stroke([[.11,3.34,.67,.087],[.03,3.67,.86,.058],[-.18,3.86,1.09,.034],
		[-.48,4.13,1.24,.016]],2)
	_stroke([[.12,2.81,.69,.106],[.03,3.13,.01,.086],[-.14,3.35,-.68,.057],
		[-.01,3.7,-1.53,.043],[-.2,3.87,-2.29,.018]],2)
	_stroke([[.8,4.19,1.43,.087],[.36,4.44,.98,.071],[.04,4.42,.36,.049],
		[-.27,4.74,-.12,.023],[-.38,4.82,-.47,.009]],2)
	_stroke([[.86,3.91,1.62,.061],[.89,4.07,2.04,.044],[.74,4.29,2.45,.03],
		[.75,4.37,2.81,.009]],2)
	_stroke([[-2.8,3.44,-1.41,.05],[-2.86,3.62,-1.06,.033],[-2.53,3.79,-.74,.01]],2)
	_stroke([[.93,4.8,1.88,.058],[.66,5.07,1.48,.041],[.7,5.32,1.23,.028],
		[.62,5.48,.74,.011]],2)
	if tier<2:
		# A dry twig breaks the outer silhouette of the long, windward arm.
		_stroke([[-3.29,3.62,-1.57,.033],[-3.97,3.5,-1.54,.026],[-4.38,3.58,-1.66,.019],
			[-4.72,3.49,-1.74,.014],[-4.96,3.57,-1.92,.004]],2)
		_stroke([[-4.38,3.58,-1.66,.012],[-4.65,3.68,-1.75,.01],[-4.72,3.84,-1.83,.003]],2)
		_stroke([[1.19,3.15,1.93,.052],[1.07,3.24,2.23,.034],[1.23,3.34,2.58,.019],[1.09,3.44,2.91,.006]],2)
		_stroke([[-.27,3.39,.42,.043],[-.73,3.52,.89,.027],[-1.04,3.77,.88,.011]],2)
		_stroke([[.03,3.13,.01,.056],[.31,3.42,-.24,.041],[.18,3.58,-.87,.026],[-.4,3.66,-1.29,.011]],2)
	for pad in [[-3.29,3.62,-1.57,1.26],[-2.53,3.79,-.74,.87],[-2.53,2.66,-1.94,.6],
		[-2.08,3.7,.12,.97],[-.99,4.05,-.42,1.25],[-.48,4.13,1.24,1.03],
		[-.2,3.87,-2.29,.87],[-.38,4.82,-.47,.96],[.75,4.37,2.81,.85],
		[.33,5.13,2.12,1.12],[.62,5.48,.74,1.03]]:
		_needles(Vector3(pad[0],pad[1],pad[2]),pad[3])

# Overlapping groups of low, slanted fans. The first strokes of each group
# carry the silhouette, so thinning the interior preserves its irregular edge.
func _needles(p:Vector3,r:float):
	_paint_rng.seed=hash([detail.seed,p,45])
	var sweep:=radial(_paint_rng.randf_range(.11,.87))
	var phase:=_paint_rng.randf()*TAU
	# Short spurs tie the outer sprays to the arm. The central fans
	# start exactly at the tip of the branch at every viewing distance.
	if tier<2 and r>.8:
		for flank in [-1,1]:
			var bud:Vector3=p+r*(sweep*(flank*.42)+Vector3.UP*(.06+flank*.05))
			limb(p,bud,.027,0.,4 if tier==0 else 3,bark)
	var count:int=[39,39,17,9][tier]
	if r<.9:count=[32,32,13,7][tier]
	var gain:float=[1.,1.,1.32,1.68][tier]
	for i in count:
		var side:int=[0,-1,1][i%3]
		var start:=p+sweep*(r*side*.42)
		var d:=radial(phase+i*GOLDEN_ANGLE)
		var up:=_paint_rng.randf_range(-.09,.21)+(.062 if side==0 else 0.)
		if side!=0:start.y+=r*(.06+side*.05)
		var reach_factor:=_paint_rng.randf_range(.55,.89)
		var tip:=start+r*(d*reach_factor+Vector3.UP*(up+d.dot(sweep)*.09))
		var wing:=d.cross(Vector3.UP).rotated(d,_paint_rng.randf_range(-.31,.31))
		wing*=(1. if i<4 else gain)*r*_paint_rng.randf_range(.52,.78)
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
	if tier<2:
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
	var count:int=[32,32,16,10][tier]
	# Keep the long outside strands unchanged so they render once in each pair.
	var width_scale:float=[1.,1.,1.19,1.41][tier]
	for i in count:
		var d:=radial(phase+i*GOLDEN_ANGLE+_paint_rng.randf_range(-.12,.12))
		var extent:=r*_paint_rng.randf_range(.49,1.1)
		var fall:=drop*_paint_rng.randf_range(.28,.8)
		if i<6:fall=drop*_paint_rng.randf_range(.81,1.)
		if i%3==2:fall*=.45
		var rise:=r*_paint_rng.randf_range(.19,.58)
		var width:=_paint_rng.randf_range(.73,1.01)*(1. if i<5 else width_scale)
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
