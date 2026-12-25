extends RefCounted
var burner:Node3D
var rest:=0.

func bind(town):
	burner=preload("res://scenes/parts/props/prop_incense_burner.tscn").instantiate()
	burner.name="GuestIncense"
	town.regions.inn.anchor.add_child(burner)
	burner.position=Vector3(.12,1.045,-1.83)

func near(town)->bool:
	return town.regions.inn.contains(town.player.global_position) and town.visible_from_player(burner.global_position+Vector3.UP*.25)

func recover(fires,inside:bool,offer:bool,ward:bool,delta:float)->String:
	rest=rest+delta if inside and fires.missing()>0 else 0.
	if inside and offer and (fires.missing()>0 or not fires.charm):
		fires.rekindle(true)
		rest=0.
		return "香烟归正，熄火重明，补得一符。"
	if rest>=5.:
		rest=0.
		fires.rekindle()
		return "客栈灯下，熄火重明。"
	if ward and fires.ward():
		return "符纸燃尽，阴气已散。"
	return ""
