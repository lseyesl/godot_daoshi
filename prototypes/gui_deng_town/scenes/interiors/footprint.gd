@tool
extends RefCounted
const PLAN=preload("res://terrain/plan.gd")

# Surveyed front offsets (world X, Z) and wall dimensions (width, depth).
# Constrained lots leave room for the adjacent eaves and crossing lanes.
const FIT={
	2:Vector4(1.24,-2.06,5.03,5.95),
	5:Vector4(-0.032,0.132,4.917,5.950),
	6:Vector4(-1.85,.32,4.22,4.45),
	8:Vector4(-0.067,0.213,4.836,4.620),
	9:Vector4(-0.006,0.000,4.810,5.950),
	10:Vector4(0.032,0.010,4.699,4.900),
	11:Vector4(-0.007,-0.025,4.299,5.040),
	12:Vector4(-0.190,0.017,3.740,5.450),
	13:Vector4(0,0,4.32,5.95),
	14:Vector4(0.110,0.029,4.217,4.900),
	18:Vector4(0.151,-0.776,6.180,4.900),
	19:Vector4(-0.150,0.000,6.970,5.040),
	20:Vector4(0.136,0.087,4.421,3.65),
	21:Vector4(0.075,-0.417,4.315,5.950),
	22:Vector4(-0.016,0.098,5.480,3.563),
	23:Vector4(-0.301,0.000,4.685,5.040),
	25:Vector4(0.150,-0.000,4.782,5.950),
	26:Vector4(-0.440,0.202,4.450,4.900),
	27:Vector4(-.122,-.332,4.90,3.52),
	28:Vector4(-0.151,0.776,4.631,4.620),
	29:Vector4(0.017,-0.361,4.707,5.950),
	33:Vector4(0.064,-0.040,4.440,5.950),
	34:Vector4(-0.462,0.465,4.760,4.066),
	35:Vector4(0.067,-0.213,6.310,5.040),
	36:Vector4(-0.082,1.12,4.738,4.620),
	38:Vector4(0.004,-0.091,4.889,4.900),
	40:Vector4(-0.129,0.400,4.922,4.620),
	41:Vector4(-3.6,-0.035,5.008,5.950),
	42:Vector4(0.106,-0.543,4.629,3.568),
	44:Vector4(-0.158,0.104,4.304,4.620),
	45:Vector4(-0.017,0.353,4.398,5.950),
	46:Vector4(0.078,-0.012,4.683,3.595),
	47:Vector4(0.392,0.010,5.062,4.161),
}

static func layout(b):
	var corners=[]
	for a in b.outline:corners.append(Vector2(a[0],a[1]))
	var c=(corners[0]+corners[2])*.5
	# Set the widened roof footprints back from the quay and adjoining eaves.
	var offsets={3:Vector2(-.96,0),17:Vector2(-.44,0),20:Vector2(.63,.91),
		24:Vector2(.64,0),32:Vector2(-.3,-.12),35:Vector2(0,-.31),36:Vector2(0,2.08),39:Vector2(1.35,0),
		43:Vector2(0,1.72)} # Clear the hand-built inn return wall.
	c+=offsets.get(b.id,Vector2.ZERO)
	var axis=corners[1]-corners[0]
	var w=axis.length()
	var l=corners[2].distance_to(corners[1])
	var yaw=-axis.angle()
	var near=Vector2(999,999)
	for route in PLAN.ROADS:
		for j in range(1,route[2].size()):
			var a=route[2][j-1]
			var z=route[2][j]
			var q=Geometry2D.get_closest_point_to_segment(c,Vector2(a[0],a[1]),Vector2(z[0],z[1]))
			if c.distance_to(q)<c.distance_to(near):near=q
	# Shuttered facades face local -Z. Choose the street-facing side first.
	var toward=(near-c).normalized()
	if absf(toward.dot(axis.normalized()))>.707:
		yaw+=PI*.5
		var swap=w
		w=l
		l=swap
	if Vector2(-sin(yaw),-cos(yaw)).dot(toward)<0:yaw+=PI
	# Small plots take a one-bay facade, never a squeezed multi-bay shop.
	var kind=1 if b.id==2 or b.id%4==1 else 0
	if w>=5.7 and l>=4.7:kind=2
	w=maxf(4.46,w*1.12)
	l=maxf(3.82,l*1.1)
	# Grow away from the street. The hidden passage and inn alley have
	# fixed thresholds, the two handcrafted buildings keep their own plans.
	if b.id not in [1,3,30,43]:
		var spec=FIT.get(b.id,Vector4(0,0,4.86+b.id%3*.13,5.95 if kind==1 else 4.62+b.id%4*.14))
		var extra=maxf(0.,spec.w+.72-l)
		c+=Vector2(spec.x,spec.y)+Vector2(sin(yaw),cos(yaw))*extra*.5
		w=maxf(w,spec.z+.72)
		l+=extra
	if b.id==13:
		# Face the turn instead of extending into the main approach.
		c=Vector2(-9.29,9.02)
		yaw=0.
		toward=Vector2.UP
	return {"center":c,"w":w,"l":l,"yaw":yaw,"toward":toward,"kind":kind}
