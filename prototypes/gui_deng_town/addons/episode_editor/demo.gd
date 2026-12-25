extends "res://addons/resident_catalog/visit.gd"
var item:Dictionary
func _ready():
	super._ready()
	var cfg=ConfigFile.new()
	if item.is_empty() and cfg.load("user://episode-demo.cfg")==OK:item=cfg.get_value("demo","story",{})
	if item.is_empty():item=town.episodes.Ledger.stories[0].duplicate(true)
	item.enabled=true
	var issue=town.episodes.configure([item])
	if issue:
		status.text=issue
		set_process_input(false)
		return
	town.dwellings.story_entered.disconnect(show_entry)
	town.episodes.advanced.connect(func(_id,_count,_done):hint())
	next()

func hint():
	var count=town.episodes.progress(item.id)
	status.text="《%s》  %d / %d    "%[item.title,count,item.steps.size()]
	status.text+=("F3 前往当前线索" if count<item.steps.size() else "已结局")+"    F2 昼夜    F4 重试"

func next():
	var count=town.episodes.progress(item.id)
	if count>=item.steps.size():return
	var s=item.steps[count]
	lot=s.lot
	night=s.phase==2
	town.episodes.clear()
	locate()
	hint()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F2:
				set_time(not town.clock.is_night())
				hint()
			KEY_F3:next()
			KEY_F4:
				town.state.run.erase("episodes")
				for s in item.steps:
					lot=s.lot
					reset_reading()
				next()
			_:return
		get_viewport().set_input_as_handled()
