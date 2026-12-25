@tool
extends RefCounted
const PLAN = preload("res://terrain/plan.gd")
const Roof = preload("res://scenes/parts/joinery/street_roof.gd")

# Author wall dimensions at the front threshold, never resize by ID or nearest road.
static func layout(b):
	var yaw := deg_to_rad(b.yaw)
	var inside := Vector2(sin(yaw),cos(yaw))
	var c: Vector2 = Vector2(b.front[0],b.front[1])+inside*b.depth*.5
	return {"center":c,"w":b.width+2.*Roof.OVERHANG,"l":b.depth+2.*Roof.OVERHANG,
		"yaw":yaw,"toward":-inside,"kind":1 if b.floors==2 else (2 if b.id in [7,16] else 0)}

const SIGNS={15:"旧戏台",7:"沈氏祠",31:"义庄",5:"水磨坊"}
# Local offsets are shared by the live facade and the resident editor.
static func entrance(lot:int, width:float, tall:bool)->float:
	if lot in SIGNS:return 0.
	if tall:return .36
	# The dye workshop keeps the aisle beside the counter.
	if width>=5.15 and lot!=4:return 0.
	return width*(-.211 if lot==20 else .211)
