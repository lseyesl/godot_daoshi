extends RefCounted
## Metres, world XZ. Keep the centreline and plateau aligned with authored paths.
var terraces := preload("terraces.gd").new()
var folds := FastNoiseLite.new()
var rock := FastNoiseLite.new()
var warp := FastNoiseLite.new()

func _init() -> void:
	folds.seed = 17917
	folds.frequency = .023
	folds.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	folds.fractal_octaves = 4
	folds.fractal_gain = .375
	folds.domain_warp_enabled = true
	folds.domain_warp_amplitude = 11
	folds.domain_warp_frequency = .018
	rock.seed = 743
	rock.frequency = .098
	rock.fractal_octaves = 3
	warp.seed = 1513
	warp.frequency = .017
	warp.fractal_octaves = 3

static func lane(z: float) -> float:
	return 2.25 - 12.0*smoothstep(43,66,z) + 7.5*smoothstep(69,94,z)

static func grade(z: float) -> float:
	return 3.8*smoothstep(43,82,z) + 1.2*smoothstep(86,105,z)

static func river(z: float) -> float:
	return 8.0 + 10.0*smoothstep(15,32,z) + 14.0*smoothstep(43,76,z) \
		- 16.0*smoothstep(51,81,-z) + 10.0*smoothstep(82,105,-z)

static func margin(x: float,z: float) -> float:
	var town := maxf(absf(x+2)-40,absf(z+18)-38)
	var temple := maxf(absf(x-92)-72,absf(z+28)-39)
	var road := maxf(absf(x-lane(z))-7.5,absf(z-62)-52)
	return minf(town,minf(temple,road))

func height(x: float,z: float) -> float:
	var d := margin(x,z)
	var n := warp.get_noise_2d(x,z)
	var f := folds.get_noise_2d(x*.85,z*1.2)
	var r := rock.get_noise_2d(x,z)
	var trail := absf(x-lane(z))
	var base := -.14
	if x>35:
		base += 31.78*smoothstep(35,108,x)*(1.-smoothstep(9,43,z))
	if z > 18:
		base += grade(z) + .11 + smoothstep(2.25,8.,trail)*(.67+r*.88)
	# Offset the foot of each spur. Several peaks are separated by low saddles.
	var foot := d+clampf(d*.20,0.,1.)*(12.*n+1.5*r) - 2.
	var hills := smoothstep(.15,15.,foot)*(4.2+3.6*f+1.5*r)
	hills += smoothstep(5.,60.,foot)*(11.+9.*f+9.*n)
	hills += smoothstep(24.,109.,foot)*(26.+17.*f+12.*n)
	var spurs := 0.
	for peak: Vector4 in [Vector4(-54,-18,34,47),Vector4(-32,82,23,26),
			Vector4(54,62,32,39),Vector4(32,-94,34,48),Vector4(128,-97,49,58),
			Vector4(181,-24,42,34),Vector4(1,152,32,43),Vector4(-111,62,47,42)]:
		var q := Vector2(x-peak.x+n*9,z-peak.y+f*4)*Vector2(1.,.77)
		spurs = maxf(spurs,peak.w*(1.-smoothstep(.13,1.23,q.length()/peak.z)))
	hills += smoothstep(3.,27.,d)*spurs*.68
	var h := base + maxf(0,hills)
	var flow := absf(x-river(z))
	if z < -51 or z > 15:
		var bank := smoothstep(3.5,6.6,flow)
		h = lerpf(-1.65,base+minf(2.,hills),bank)+maxf(0,hills-2.)*smoothstep(5.,37.,flow)
	elif flow < 3.5:
		h = -1.65
	if z >= 32 and z <= 39 and x <= river(z):
		h = lerpf(-1.7,h,smoothstep(0,6,-x-11))
	return terraces.surface(x,z,h)
