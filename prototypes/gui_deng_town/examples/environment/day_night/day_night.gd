extends "res://addons/day_night/demo/study.gd"
const ROCK := preload("res://addons/procedural_rocks/rock.gd")

func _ready() -> void:
	super()
	preload("res://examples/environment/day_night/sky_maps/setup.gd").install($Sky)
	$Sky.hdri_enabled=false
	$River.curve = Curve3D.new()
	$River.curve.add_point(Vector3(0,0,110))
	$River.curve.add_point(Vector3(0,0,-6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	for i in 66:
		var rock := ROCK.new()
		rock.rock_seed = rng.randi()
		var side := -1 if i%2 else 1
		var z := 3.+i*.93
		rock.form = 3 if i>=10 else 1
		var height := rng.randf_range(3.,15.) if i>=10 else rng.randf_range(.45,1.8)
		rock.dimensions = Vector3(12.,height,10.)
		rock.position = Vector3(side*(minf(z*.86,18.)+rng.randf_range(1.,5.)),0.,z)
		add_child(rock)

func _process(_delta: float) -> void:
	super(_delta)
	$River.daylight = $Sky.daylight($Sky.hour)
