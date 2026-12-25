extends "res://scripts/world/brush_tree.gd"
## One large wash, two unequal lobes and small strokes on the outside.
## Every tier reuses the same gesture. Detail draws never steer the skeleton.
var tier := 0
var _paint_rng := RandomNumberGenerator.new()

func _pad(p:Vector3, size:float, tone:Color):
	_paint_rng.seed = hash([detail.seed,p,1])
	if species==Species.WILLOW:
		_willow_sprigs(p,size,Color(PALETTE[species]).lerp(tone,.16))
		return
	var pine := species==Species.PINE
	var phase := _paint_rng.randf()*TAU
	var lead := radial(phase)
	var crosswise := lead.cross(Vector3.UP)
	var depth := float([.38,.67,.58,.81][species])
	var span := size*(1.19 if pine else 1.)
	var tint := Color(PALETTE[species]).lerp(tone,.16)
	# Offset satellites along a shared sweep. Avoid radial rosettes.
	var centers := [p,p+span*(lead*.45+crosswise*.23+Vector3.UP*depth*.38),
			p+span*(-lead*.46+crosswise*.13-Vector3.UP*depth*.19)]
	var radii := [.65,.51,.43]
	if tier>=2:
		_far_ink(p,span,depth,phase,tint)
		return
	var groups := 3
	var sides := 6 if pine else 10
	# Preserve all endpoints at LOD1. Only remove the fold in each stroke.
	var strokes := 55
	for i in groups:
		var radius := span*float(radii[i])
		_ink_lobe(centers[i], radius, depth, phase+.81*i, tint, sides)
	# Broad, low pine fans, rising ginkgo fans and broad locust sprays.
	# Each stroke starts within the wash, keeping the underside quiet.
	for i in strokes:
		var group := i%groups
		var r := span*float(radii[group])
		var center:Vector3 = centers[group]
		var out := radial(phase+GOLDEN_ANGLE*i+_paint_rng.randf_range(-.16,.16))
		var top := _paint_rng.randf_range(-.83,-.45) if i%5<2 else _paint_rng.randf_range(.01,1.)
		var root := center+r*(out*.44+Vector3.UP*(.035+top*depth*.42))
		var up := top*depth
		var axis := r*(out*(1.03-.23*absf(top))+Vector3.UP*up)*_paint_rng.randf_range(.89,1.16)
		var width := r*_paint_rng.randf_range(.76,1.15)
		var tangent := out.cross(Vector3.UP).rotated(axis.normalized(),_paint_rng.randf_range(-.86,.86))
		var bow := Vector3.UP*r*.115
		var tile := Vector2(_paint_rng.randi_range(0,3),species)
		var color := shade(tint,.86+.4*top)
		var mid := root+axis*.5+bow
		var wing := tangent*width
		# Keep the folded main fan. Satellite strokes share the straight LOD1
		# strip, with identical anchors, tips, brush tiles and wind weights.
		if tier==0 and (not pine or group==0):
			_leaf_strip(root,mid,wing,wing,tile,color,0.,.5,0.,.31)
			_leaf_strip(mid,root+axis,wing,wing,tile,color,.5,1.,.31,.78)
		else:
			_leaf_strip(root,root+axis,wing,wing,tile,color,0.,1.,0.,.78)

# Willow shoots rise obliquely then spill over the tiny solid heart. Two
# unequal, offset knots support loose fingers rather than a circular fan.
func _willow_sprigs(p:Vector3,size:float,tint:Color):
	var phase := _paint_rng.randf()*TAU
	var lead := radial(phase)
	var height := _paint_rng.randf_range(.11,.34)
	var knot := p+size*(lead*.38+Vector3.UP*height)
	_ink_lobe(p,.41*size,.55,phase,tint,6 if tier<2 else 4)
	if tier<2:
		_ink_lobe(knot,.27*size,.62,phase+1.3,tint,5)
	var count := int([40,40,17,9][tier])
	for i in count:
		var upper := i%3==0
		var center := knot if upper else p
		var outward := radial(phase+GOLDEN_ANGLE*i+_paint_rng.randf_range(-.31,.31))
		var rise := _paint_rng.randf_range(-.13,.26)
		var start := center+size*(outward*.11+Vector3.UP*rise*.54)
		var span := size*_paint_rng.randf_range(.49,.91)
		var drop := _paint_rng.randf_range(.21,1.03)*(.64 if upper else 1.)
		var mid := start+span*(outward*.65+Vector3.UP*rise)
		var end := start+span*(outward+Vector3.UP*(rise-drop))
		var tilt := _paint_rng.randf_range(-1.27,1.27)
		var side := outward.cross(Vector3.UP)
		var width := size*_paint_rng.randf_range(.41,.71)*float([1.,1.,1.67,2.08][tier])
		var wing := side.rotated((mid-start).normalized(),tilt)*width
		var tail := side.rotated((end-mid).normalized(),tilt*.74)*width
		var tile := Vector2(_paint_rng.randi_range(0,3),Species.WILLOW)
		var tone := shade(tint,.88+.44*rise+.12*float(upper))
		if tier==0 or (tier==1 and i<8):
			_leaf_strip(start,mid,wing,wing,tile,tone,0.,.5,0.,.14)
			_leaf_strip(mid,end,wing,tail,tile,tone,.5,1.,.14,.67)
		else:
			# Straight distant strokes run through the central mass. The
			# upper strokes rise into the profile, with no detached tips.
			if tier>=2:
				start = p-size*outward*.32
				end += (Vector3.UP*size*.32 if upper else Vector3.ZERO)
				wing = side.rotated((end-start).normalized(),tilt)*width*1.26
				tail = wing
			_leaf_strip(start,end,wing,tail,tile,tone,0.,1.,0.,.67)

# Cross overlapping brushes through a small core. The ink-cut outer edge
# hides the planar underside at treeline distance, including in silhouette.
func _far_ink(p:Vector3,span:float,depth:float,phase:float,tint:Color):
	_ink_lobe(p,.64*span,depth,phase,tint,4 if species==Species.PINE else 6)
	var count := 14 if tier==2 else 6
	for i in count:
		var d := radial(phase+GOLDEN_ANGLE*i)
		var h := (.46 if i%2 else -.38)*depth
		var axis := span*(d*1.4+Vector3.UP*h*1.77)
		var start := p-span*(d*.32+Vector3.UP*h*.5)
		var wing := d.cross(Vector3.UP).rotated(axis.normalized(),.67 if i%3 else -.61)*span*1.45
		var tile := Vector2(i%4,species)
		_leaf_strip(start,start+axis,wing,wing,tile,shade(tint,.65+h*.37),0.,1.,0.,.52)

func _wash_vertex(point:Vector3, level:float, shift:float):
	surface.set_uv(Vector2(level,shift))
	surface.set_uv2(Vector2(5.,.32+.54*level))
	surface.add_vertex(point)

func _ink_lobe(center:Vector3,r:float,depth:float,phase:float,tint:Color,sides:int):
	var rounded := tier==0 and species!=Species.PINE
	var lead := radial(phase)
	var side := lead.cross(Vector3.UP)
	var top := center+r*(Vector3.UP*depth+lead*.09)
	var bottom := center-r*(Vector3.UP*depth*.53+lead*.06)
	var rim:Array[Vector3] = []
	var shoulder:Array[Vector3] = []
	var shift := phase/TAU
	surface.set_color(tint)
	for i in sides:
		var a := TAU*i/sides
		var edge := lead*cos(a)+side*sin(a)*.84
		var width := 1.+.103*sin(3.*a+phase)+.058*cos(5.*a-phase)
		rim.append(center+r*(edge*width+Vector3.UP*depth*(.09+.22*cos(a)+.11*sin(a*3.))))
		if rounded:
			shoulder.append(center+r*(edge*width*.69+Vector3.UP*depth*(.69+.13*cos(a))))
	for i in sides:
		var j := (i+1)%sides
		_wash_vertex(bottom,0.,shift)
		_wash_vertex(rim[j],.36,shift)
		_wash_vertex(rim[i],.36,shift)
		if rounded:
			_wash_vertex(rim[i],.36,shift)
			_wash_vertex(rim[j],.36,shift)
			_wash_vertex(shoulder[i],.74,shift)
			_wash_vertex(shoulder[i],.74,shift)
			_wash_vertex(rim[j],.36,shift)
			_wash_vertex(shoulder[j],.74,shift)
			_wash_vertex(top,1.,shift)
			_wash_vertex(shoulder[i],.74,shift)
			_wash_vertex(shoulder[j],.74,shift)
		else:
			_wash_vertex(top,1.,shift)
			_wash_vertex(rim[i],.36,shift)
			_wash_vertex(rim[j],.36,shift)

# COLOR.a is attachment, not opacity. Use the entire curtain's arc parameter
# for motion, independent of the atlas cell repeated along that arc.
func _leaf_strip(a:Vector3,b:Vector3,left:Vector3,right:Vector3,tile:Vector2,tint:Color,
		v0:float,v1:float,w0:float,w1:float):
	for uv in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
		var flex := lerpf(w0,w1,uv.y)
		surface.set_color(Color(tint,1.-flex))
		surface.set_uv((tile+Vector2(uv.x,lerpf(v0,v1,uv.y)))*.25)
		surface.set_uv2(Vector2(4.,.52+.24*flex))
		surface.add_vertex(a.lerp(b,uv.y)+left.lerp(right,uv.y)*(uv.x-.5))

# The stem in each willow cell runs from (128,8) to (x,228).
# Place the next stroke on the stem, not in the blank gutter of the cell.
const WILLOW_STEM_X := [102.,147.,125.,92.]

func _curtain(p:Vector3,size:float,dir:Vector3):
	_paint_rng.seed = hash([detail.seed,p,2])
	var count := int([12,12,6,3][tier])
	var steps := int([8,4,2,2][tier])
	var tint := Color(PALETTE[Species.WILLOW])
	var sweep := _paint_rng.randf_range(-.35,.35)
	var length := minf(p.y-.32,_paint_rng.randf_range(3.1,4.65))
	# Three loose bunches follow the bough, with gaps between their tips.
	for i in count:
		var bunch := i%3
		var angle := float([.12,-1.04,1.46][bunch])+_paint_rng.randf_range(-.27,.27)
		var out := dir.rotated(Vector3.UP,angle)
		var drift := out.cross(Vector3.UP)
		var drop := length*float([1.,.7,.83][bunch])*_paint_rng.randf_range(.73,1.)
		var reach := size*_paint_rng.randf_range(.66,1.01)
		var thickness := _paint_rng.randf_range(.39,.56)*float([1.,1.,1.39,1.9][tier])
		var curl := _paint_rng.randf_range(-.18,.18)
		var column := _paint_rng.randi_range(0,3)
		var tile := Vector2(column,Species.WILLOW)
		var shift := (128.-float(WILLOW_STEM_X[column]))/256.
		var tilt := _paint_rng.randf_range(-1.14,1.14)
		var start := p+out*(reach*.35)+drift*(size*curl)
		var prev := drift.rotated(Vector3.UP,tilt)*thickness
		for j in steps:
			var t := (j+1.)/steps
			var end := p+out*reach*(1.-.65*exp(-t*6.))+Vector3.DOWN*drop*t
			end += drift*(size*curl+sweep*t*t+.085*sin(t*5.+i))
			var wing := drift.rotated(Vector3.UP,tilt+.78*t)*thickness*(1.-.46*t)
			var second_half := tier==0 and j%2==1
			var v0 := .5 if second_half else 8./256.
			var v1 := .5 if tier==0 and not second_half else 228./256.
			var mapped_end := end+wing*(shift*(.5 if v1==.5 else 1.))
			if j==steps-1:
				v1 = 1.
			var w0 := float(j)/steps
			_leaf_strip(start,mapped_end,prev,wing,tile,tint,v0,v1,w0*w0,t*t)
			start = mapped_end if v1==.5 else end
			prev = wing
