extends SceneTree
## Offline botanical silhouettes. R is coverage, G is dry-brush pigment.
const S := 256
var atlas := Image.create_empty(4*S,3*S,false,Image.FORMAT_RGB8)
var offset:Vector2i
var rng := RandomNumberGenerator.new()

func stroke(a:Vector2,b:Vector2,width:float,tone:float,power:float,curve:=0.):
	var dir := b-a
	var across := dir.orthogonal().normalized()
	var length := dir.length()
	for j in ceili(length*2.)+1:
		var t := minf(j*.5/length,1.)
		var c := a+dir*t+across*curve*sin(PI*t)
		var w := width*pow(maxf(.0001,sin(t*PI)),power)
		for k in range(-ceili(w*2.),ceili(w*2.)+1):
			var point := Vector2i(c+across*k*.5)
			if point.x<5 or point.y<5 or point.x>S-6 or point.y>S-6: continue
			var pigment := tone+(.09 if k>0 else -.06)+.1*t
			if k==0 and width>5: pigment += .1
			atlas.set_pixelv(offset+point,Color(1.,pigment,0.))

func spray(kind:int):
	var a := Vector2(128,13)
	var drift := rng.randf_range(-34,34)
	var count := [8,7,8][kind] as int
	for i in count:
		var t := (i+1.)/count
		var b := Vector2(128+drift*t+sin(t*4.)*9.,13+t*159.)
		stroke(a,b,3.5-t*2.,.36,0.)
		for side in [-1.,1.]:
			var base := a.lerp(b,rng.randf_range(.04,.87))
			var dx:float = side*lerpf(82,33,t)*rng.randf_range(.8,1.13)
			var tint := rng.randf_range(.39,.81)
			if kind==0:
				var joint := base+Vector2(dx*.65,14)
				stroke(base,joint,1.8,.4,0.)
				for j in 12:
					var needle := base.lerp(joint,j/12.)
					stroke(needle,needle+Vector2(side*rng.randf_range(13,43),rng.randf_range(-11,54)),rng.randf_range(1.25,3.2),tint,.48)
			elif kind==1:
				stroke(base,base+Vector2(dx,19+t*23.),rng.randf_range(11,19),tint,.62,side*5.)
			else:
				stroke(base,base+Vector2(dx,89-t*28.),rng.randf_range(5,10),tint,.86,side*13.)
		a=b
	stroke(a,a+Vector2(drift*.4,64),[4.,14.,7.][kind],.73,.7,4.)

func _initialize():
	rng.seed = 4814
	for row in 3:
		for col in 4:
			offset=Vector2i(col,row)*S
			spray(row)
	quit(atlas.save_png("res://addons/procedural_trees/sprays.png"))
