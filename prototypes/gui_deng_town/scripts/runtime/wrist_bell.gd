extends RefCounted
## Sample the controller in tracking space. Snap turns and player motion must
## never count as a stroke. Require a quiet lead-in and two opposing arcs.
var last:=Vector3.ZERO
var pivot:=Vector3.ZERO
var axis:=Vector3.ZERO
var peak:=0.
var quiet:=0.
var elapsed:=0.

func reset():
	last=Vector3.ZERO
	axis=Vector3.ZERO
	quiet=0.
	elapsed=0.

func sample(forward:Vector3,dt:float)->bool:
	if dt<=0. or dt>.07 or last==Vector3.ZERO or last.angle_to(forward)>minf(.45,dt*19.):
		reset()
		last=forward
		return false
	var speed=last.angle_to(forward)/dt
	last=forward
	if quiet<.16:
		quiet=quiet+dt if speed<1.25 else 0.
		pivot=forward
		return false
	var delta=forward-pivot
	if elapsed==0. and delta.length()<.095:return false
	elapsed+=dt
	if elapsed>.38:
		reset()
		return false
	if axis==Vector3.ZERO:
		if delta.length()>=.35:
			if elapsed>.2 or speed<1.5:
				reset()
				return false
			axis=delta.normalized()
			peak=delta.length()
		return false
	var arc=delta.dot(axis)
	peak=maxf(arc,peak)
	if (delta-axis*arc).length()>.23:
		reset()
	elif peak-arc>=.29 and speed>1.8:
		reset()
		return true
	return false
