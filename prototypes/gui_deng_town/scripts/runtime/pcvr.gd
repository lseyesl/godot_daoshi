extends "res://addons/xr_system/rig.gd"
var town

func attach(host,simulation:bool):
	town=host
	var p=town.player
	name="PCVR"
	p.add_child(self)
	height=minf(p.capsule.height-.065,p.model.settings.camera_height+.08)
	if not start(simulation,ProjectSettings.get_setting("guideng/xr/render_scale",.9)):
		p.set_first_person(true)
		town.captions.show("xr","OpenXR 不可用，已进入桌面第一人称。",60)
		get_tree().create_timer(5.).timeout.connect(func():if is_instance_valid(host):host.captions.clear("xr"))
		queue_free()
		return
	p.xr=self
	p.allow_views=false
	p.model.hide()
	p.camera=head
	var valley=town.get_node("Valley")
	if valley.terrain:valley.terrain.clipmap_target=head
	process_physics_priority=-40
	process_mode=Node.PROCESS_MODE_ALWAYS

func _physics_process(_dt):
	if not head or not refresh_focus():return
	if simulated:
		head.rotation=Vector3(town.player.orbit_pitch,town.player.orbit_yaw,0.)
		for i in 2:
			hands[i].transform=head.transform*Transform3D(Basis.IDENTITY,Vector3((i*2-1)*.2,-.22,-.36))
