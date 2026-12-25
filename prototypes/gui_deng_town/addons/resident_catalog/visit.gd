extends Node
## Editor-only entry. Does not change the town's regular boot path or save files.
var town
var lot:=9
var night:=false
var status:=Label.new()

func _ready():
	var cfg=ConfigFile.new()
	if cfg.load("user://resident-preview.cfg")==OK:
		lot=int(cfg.get_value("preview","lot",9))
		night=bool(cfg.get_value("preview","night",false))
	town=preload("res://scenes/main.tscn").instantiate()
	town.capture_mouse=DisplayServer.get_name()!="headless"
	add_child(town)
	if lot not in [1,30] and not town.dwellings.homes.has(lot):lot=9
	town.dwellings.story_entered.connect(show_entry)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.layer=12
	layer.add_child(status)
	status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	status.grow_horizontal=Control.GROW_DIRECTION_BOTH
	status.position.y=8
	status.add_theme_color_override("font_outline_color",Color.BLACK)
	status.add_theme_constant_override("outline_size",5)
	locate()

func locate():
	town.dwellings.leave(town)
	var p=town.player
	if lot in [1,30]:
		var region=town.regions.inn if lot==1 else town.regions.shop
		var center=region.bounds.get_center()
		center.y=.26
		p.reset_at(region.anchor.to_global(center))
		p.orbit_yaw=region.anchor.global_rotation.y
	else:
		var h=town.dwellings.homes[lot]
		p.reset_at(h.to_global(Vector3(0. if lot==3 else h.width*.5-1.38,.24,h.depth-1.56)))
		p.orbit_yaw=h.global_rotation.y+PI+(.72 if lot!=3 else 0.)
	p.orbit_pitch=-.13
	p.model.rotation.y=p.orbit_yaw-PI
	town.dwellings.advance(town)
	if lot not in [1,3,30]:
		var h=town.dwellings.homes[lot]
		if h.content and h.content.trace.z<h.depth-.82:
			p.reset_at(h.to_global(h.content.trace+Vector3(-.86,.06,-.42)))
	p.update_camera()
	p.reset_physics_interpolation()
	set_time(night)

func set_time(value:bool):
	night=value
	town.clock.hour=22. if night else 14.
	town.set_apparitions_night(night)
	town.update_hillside_lighting()
	status.text="试玩  %02d 号    F2 昼夜    F3 定位    F4 清空本户查阅记录"%lot

func reset_reading():
	var houses=town.state.run.get("houses",{})
	if houses.has(lot):houses[lot].erase("seen")
	town.captions.clear("resident")
	town.dwellings.reading=0

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F2:set_time(not town.clock.is_night())
			KEY_F3:locate()
			KEY_F4:reset_reading()
			_:return
		get_viewport().set_input_as_handled()

func show_entry(story_id:String,id:int,asset:String,dark:bool):
	status.text="剧情入口  %s    ·    %02d 号    %s    %s    F4 重试"%[story_id,id,asset,"夜" if dark else "昼"]
