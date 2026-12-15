@tool
class_name CharacterMotionProfile
extends Resource
## Shared motion set. Clip times are normalized; gait distances are metres per cycle.
@export var library: AnimationLibrary
@export var source_scene: PackedScene
@export var source_map: BoneMap
@export var clips: Dictionary[String,String] = {}
@export var fallback: Dictionary[String,String] = {"run":"walk"}
@export var rates: Dictionary[String,float] = {}
@export var blends: Dictionary[String,float] = {}
@export var loops: Dictionary[String,bool] = {}
@export var freeze_idle := false
@export_group("Locomotion")
@export var speed: Dictionary[String,float] = {"walk":1.05,"run":2.85}
## Non-zero cycle distances override speed. A root curve takes precedence over both.
@export var stride: Dictionary[String,float] = {}
@export var contacts: Dictionary[String,Vector2] = {"walk":Vector2(.30,.80),"run":Vector2(.35,.85)}
## Fraction of each gait cycle in which ground IK may plant the contact foot.
@export var stance: Dictionary[String,float] = {"walk":.34,"run":.18}
@export var root_motion := false
@export var scale_by_legs := false
@export var reference_leg := .82
@export_group("Jump")
@export var takeoff := 11./44.
@export var landing := 31./44.
@export var impulse := 3.27
@export var windup_speed := .38

func issues() -> PackedStringArray:
	var errors := PackedStringArray()
	for number in [takeoff,landing,impulse,windup_speed,reference_leg]:
		if not is_finite(number):errors.append("Nonfinite locomotion parameter")
	for seconds in blends.values():
		if seconds<0. or not is_finite(seconds):errors.append("Invalid transition time")
	if windup_speed<0 or takeoff<0 or takeoff>=landing or landing>=1. or impulse<=0. or reference_leg<=0.:
		errors.append("Invalid jump phases, impulse or reference leg")
	for table in [rates,stride,speed]:
		for value in table.values():
			if value<=0. or not is_finite(value):errors.append("Motion rates and distances must be positive")
	for fraction in stance.values():
		if not is_finite(fraction) or fraction<=0. or fraction>1.:errors.append("Invalid stance length")
	for pair in contacts.values():
		if not pair.is_finite() or pair.x<0 or pair.x>=1 or pair.y<0 or pair.y>=1 or pair.x==pair.y:
			errors.append("Use two distinct foot phases in [0,1)")
	for key in fallback:
		var visited := {}
		var cursor := key
		while fallback.has(cursor):
			if visited.has(cursor):
				errors.append("Cyclic fallback "+key)
				break
			visited[cursor] = true
			cursor = fallback[cursor]
	return errors

func resolve(action:String, available:Dictionary) -> String:
	var chosen := action
	for i in fallback.size()+1:
		if available.has(chosen):return chosen
		if not fallback.has(chosen):return action
		chosen = fallback[chosen]
	return action

func speed_for(action:String,seconds:float,leg:float) -> float:
	var pace: float = stride[action]/seconds if stride.has(action) else speed.get(action,0.)
	return pace*(leg/reference_leg if scale_by_legs else 1.)

## Extract forward displacement into a private curve; leave vertical bob on the rig.
func extract(clip:Animation,root_name:StringName,scale:float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in clip.get_track_count():
		var path := clip.track_get_path(i)
		if clip.track_get_type(i)!=Animation.TYPE_POSITION_3D or path.get_subname_count()!=1 or path.get_subname(0)!=root_name:continue
		var last := clip.track_get_key_count(i)-1
		if last<1 or not is_zero_approx(clip.track_get_key_time(i,0)) or not is_equal_approx(clip.track_get_key_time(i,last),clip.length):return points
		var start: Vector3 = clip.track_get_key_value(i,0)
		var delta: Vector3 = clip.track_get_key_value(i,clip.track_get_key_count(i)-1)-start
		delta.y = 0.
		if delta.length()<.0001:return points
		for j in clip.track_get_key_count(i):
			var pos: Vector3 = clip.track_get_key_value(i,j)
			points.append(Vector2(clip.track_get_key_time(i,j)/clip.length,(pos-start).dot(delta.normalized())*scale))
			clip.track_set_key_value(i,j,Vector3(start.x,pos.y,start.z))
		return points
	return points

static func travelled(curve:PackedVector2Array,phase:float) -> float:
	var loops_done := floorf(phase)
	var u := phase-loops_done
	var base := loops_done*curve[-1].y
	for i in range(1,curve.size()):
		if u<=curve[i].x:
			return base+remap(u,curve[i-1].x,curve[i].x,curve[i-1].y,curve[i].y)
	return base+curve[-1].y
