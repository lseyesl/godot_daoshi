extends "bake_leaf_atlas.gd"
## Four variations per species, painted from the twig (top) to its tips.
## Coverage and premultiplied pigment share the same mip chain.
func _initialize():
	atlas=Image.create_empty(4*S,4*S,false,Image.FORMAT_RGB8)
	rng.seed=19371
	for kind in 4:
		for variation in 4:
			offset=Vector2i(variation,kind)*S
			if kind==2:
				willow()
			else:
				bough(kind)
	quit(atlas.save_png("res://scripts/world/town_brush.png"))

func willow():
	var drift=rng.randf_range(-29,29)
	var last=Vector2(128,6)
	for i in 12:
		var t=(i+1.)/12.
		var p=Vector2(128+drift*t+sin(t*6)*14,6+t*188)
		stroke(last,p,2.6-1.6*t,.31,0.)
		var s=1. if i%2 else -1.
		var end=p+Vector2(s*rng.randf_range(51,95)*(1.-.57*t),rng.randf_range(58,86))
		stroke(p,end,12.-t*5.,rng.randf_range(.42,.79),.84,s*11.)
		last=p
	stroke(last,last+Vector2(-9,42),6.,.74,.7,4.)

func bough(kind:int):
	var root=Vector2(128,7)
	for i in 9:
		var side=(i%2*2-1)*(1.-i/9.)
		var base=root+Vector2(0,i*13.)
		var tip=Vector2(128+side*92+rng.randf_range(-9,9),202-absf(side)*94+rng.randf_range(-14,13))
		stroke(root,base+Vector2.DOWN,3.,.25,0.)
		stroke(base,tip,2.,.33,0.)
		var tint=rng.randf_range(.34,.61)+i*.018
		for j in 9:
			var t=(j+1.)/10.
			var p=base.lerp(tip,t)
			var s=1. if j%2 else -1.
			var d=Vector2(side*13+s*(33-19*t),22+t*13).rotated(rng.randf_range(-.28,.28))
			var value=tint+rng.randf_range(-.14,.14)+t*.09
			if kind==0:
				for k in 8:
					stroke(p,p+d.rotated(rng.randf_range(-.61,.61))*rng.randf_range(.7,1.41),rng.randf_range(1.3,3.2),value+rng.randf_range(-.1,.07),.52)
			elif kind==1:
				stroke(p,p+d,11.,value,.64,s*4.)
			else:
				stroke(p,p+d*.42,1.7,.38,0.)
				for k in 15:
					var angle=(k-7)*.1
					var length=.54+.1*absf(sin(angle*4.))-.1*float(k==7)
					stroke(p+d*.42,p+d*.42+d.rotated(angle)*length,2.,value+.09*sin(k*1.8),.16)
