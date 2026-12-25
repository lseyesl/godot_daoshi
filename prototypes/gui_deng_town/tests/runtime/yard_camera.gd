extends "res://tests/runtime/story_walk.gd"
## Sample the real turn between the letter and lantern on both branches.
var minimum:=INF
var samples:=0

func _initialize():
	physics_frame.connect(sample)
	super()

func sample():
	if not is_instance_valid(p) or not is_instance_valid(p.camera):return
	if p.global_position.distance_to(Vector3(-9.27,-.08,-10.4))>.38:return
	if absf(p.orbit_yaw+1.05)>.15:return
	var pivot=p.global_position+Vector3.UP*p.model.settings.camera_height
	minimum=minf(minimum,pivot.distance_to(p.camera.global_position))
	samples+=1

func cycle(choice:String):
	minimum=INF
	samples=0
	await super(choice)
	print("Yard camera ",choice," samples ",samples," minimum ",minimum)
	if not failed and (samples==0 or minimum<1.):fail("Camera too close or yard turn missed")
