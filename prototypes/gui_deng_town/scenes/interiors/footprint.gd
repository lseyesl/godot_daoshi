@tool
extends RefCounted
const PLAN=preload("res://terrain/plan.gd")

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
	return {"center":c,"w":w,"l":l,"yaw":yaw,"toward":toward,"kind":kind}
