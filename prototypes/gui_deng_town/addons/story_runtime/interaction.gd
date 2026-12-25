extends RefCounted
## Collect only eligible actions. Re-evaluate before dispatching user input.
var selected := ""
var priority := -1
var distance := INF
var hint := ""

func offer(id:String,label:String,rank:int,metres:=0.):
	if id.is_empty() or rank<priority:return
	if rank==priority and (metres>distance or (metres==distance and selected<id)):return
	selected=id
	priority=rank
	distance=metres
	hint=label

static func bind(action:StringName,key:Key,button:JoyButton):
	if InputMap.has_action(action):return
	InputMap.add_action(action)
	var keyboard:=InputEventKey.new()
	keyboard.keycode=key
	InputMap.action_add_event(action,keyboard)
	var pad:=InputEventJoypadButton.new()
	pad.button_index=button
	InputMap.action_add_event(action,pad)
