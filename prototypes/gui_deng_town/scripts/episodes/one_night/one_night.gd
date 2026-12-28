extends "res://scripts/town.gd"
## Story pacing only. The exploration scene keeps its independent clock.
const Chapter=preload("res://story/one_night.gd")
@export var chapter:Chapter=preload("res://story/one_night.tres")
var umbrella:=preload("res://scripts/episodes/borrowed_umbrella/umbrella.gd").new()
var book:=preload("res://scripts/evidence_book.gd").new()
var exchange:=preload("res://addons/story_runtime/sequence.gd").new()
var last_page:="invitation"
var pending_exchange:=false
var hook_time:=0.
var previous_cycle:=0
var checkpoint:={}
var encounter:=preload("res://scripts/keeper_encounter.gd").new()
@onready var yard:=preload("res://scripts/yard_lamp.gd").new()
var tea

var book_key="story_book"
func _ready():
	if has_meta("campaign"):book_key="campaign_book"
	Interaction.bind(book_key,KEY_J,JOY_BUTTON_BACK if has_meta("campaign") else JOY_BUTTON_Y)
	book.action=book_key
	super._ready()
	item_nodes.old_lantern.get_parent().add_child(yard)
	yard.global_position=item_nodes.old_lantern.global_position
	yard.setup(self)
	umbrella.bind(self)
	if arrival_air:
		tea=arrival_air.tea
	else:
		tea=preload("res://scripts/inn_tea.gd").new()
		regions.inn.anchor.add_child(tea)
		tea.position=Vector3(-.25,1.045,-1.68)
	var layer:=CanvasLayer.new()
	layer.layer=15
	add_child(layer)
	layer.add_child(book)
	refresh_controls()

func book_button():
	return "View" if has_meta("campaign") else "Y"

func refresh_controls():
	super.refresh_controls()
	controls.text+=("    "+book_button() if using_gamepad else "    J")+" 翻阅信物"

func _input(event:InputEvent):
	if event.is_action_pressed(book_key) and inner.age<0.:
		set_using_gamepad(event is InputEventJoypadButton)
		if not get_tree().paused and umbrella.can_open_paper():umbrella.open_paper()
		book.open(self,last_page)
		get_viewport().set_input_as_handled()
		return
	super._input(event)
	if yard.nearby(self) and (event.is_action_pressed("turn_hill") or event.is_action_pressed("turn_bridge")):
		yard.turn(self,event.is_action_pressed("turn_hill"))

func can_wait() -> bool:
	if not quest.ready(found) or exploration.rite.released() or ritual_done and has_meta("campaign"):return false
	if clock.is_night() and ((not has_meta("campaign") and not state.run.get("umbrella_night",false)) or pending_exchange or encounter.active or state.run.get("greeted",false)):return false
	var at_door:Vector3=regions.inn.anchor.to_global(Vector3(2.33,1.,0.))
	return visible_from_player(at_door) or visible_from_player(anchors.point("bridge.hook")-Vector3.UP*1.1)

func candidate() -> Interaction:
	var choice:=super.candidate()
	var button:="X  " if using_gamepad else "E  "
	if encounter.can_seal(self):
		choice.offer("seal",button+"贴符定身",65)
	elif encounter.chasing:
		choice.hint="避到墙后，或转身近距离贴符"
	elif can_wait():
		choice.offer("dusk",button+("唤掌柜 · 续查桥灯" if clock.is_night() else "候暮 · 等候鼓声"),45)
	elif choice.selected=="hook" and not quest.ready(found):
		choice.hint=button+("再看桥钩" if state.run.get("scorch",false) else "察看钩下的焦痕")
	elif choice.selected in ["hook","ring"] and encounter.active:
		choice.selected=""
		choice.hint="闻名莫回头" if not encounter.chasing else "绕到墙后，避开掌柜"
	elif choice.selected=="ring" and (pending_exchange or exchange.active):
		choice.hint="灯下有人在等你。"
	elif choice.selected=="" and not arrived:
		choice.hint=(book_button() if using_gamepad else "J")+"  拆开两道折角的信"
	umbrella.offer(choice,button)
	if yard.nearby(self):
		var side:="山墙" if state.run.get("trial_hill",false) else "河岸"
		choice.hint+="   ← 山墙　→ 河岸　亮面朝"+side
	return choice

func request_interaction(id:String) -> bool:
	if book.visible or inner.age>=0.:return false
	if id.begins_with("umbrella/"):return choose_target()==id and umbrella.use(id)
	if id=="seal":return encounter.seal(self)
	if id=="dusk":
		if not can_wait():return false
		if clock.is_night():
			state.run.erase("umbrella_night")
			begin_greeting()
			refresh_journal()
			return true
		calling_keeper=true
		clock.hour=clock.DUSK-.001
		clock.advance(.002*clock.cycle_seconds/24.)
		calling_keeper=false
		return true
	if id=="hook" and not quest.ready(found) and choose_target()=="hook":
		if not state.run.get("scorch",false):
			soundscape.play_prop(anchors.point("bridge.hook"),AUDIO.LETTER,-8.)
		score.cue("inn_hook")
		state.run.scorch=true
		last_page="scorch"
		hook_time=4.5
		var detail:="纸角的断口，正合灯罩上那道缺。" if found.has("old_lantern") else "钩底粘着半枚朱印……客栈后院，补灯。"
		captions.show("hook_paper",detail+("　"+book_button()+" 翻阅" if using_gamepad else "　J 翻阅"),20)
		refresh_journal()
		return true
	if id in ["hook","ring"] and encounter.active:return false
	if id=="ring" and (pending_exchange or exchange.active):return false
	return super.request_interaction(id)

func refresh_journal():
	super.refresh_journal()
	if not quest.ready(found) and state.run.get("scorch",false):
		if not found.has("old_lantern"):
			journal.text+="\n纸角 · 客栈后院有人补过灯。"
		elif not found.has("letter"):
			journal.text+="\n补灯的棚里，纸片还压在杂物下。"
		elif not found.has("ledger"):
			journal.text+="\n谁付的灯油钱？回柜台翻翻账簿。"
	if quest.ready(found) and not clock.is_night() and not exploration.rite.released():
		journal.text="住一宿\n在客栈门槛或桥灯下候暮"
	elif quest.ready(found) and state.run.get("umbrella_night",false) and not exploration.rite.released():
		journal.text="住一宿\n去桥头或客栈门槛唤掌柜"

func interact(key:String):
	var new_page:=ITEMS.has(key) and not found.has(key)
	super.interact(key)
	if new_page:
		last_page=key
		if key=="ledger" and not clock.is_night():
			echo_time=-1.
			captions.clear("ledger")
			soundscape.play_prop(item_nodes.ledger.global_position,AUDIO.CREAK,-8.)

var calling_keeper=false
func on_phase_changed(night:bool):
	super.on_phase_changed(night)
	if night and (umbrella.waiting or (has_meta("campaign") and not calling_keeper)):
		state.run.umbrella_night=true
	else:
		state.run.erase("umbrella_night")
		if night and quest.ready(found) and not exploration.rite.released() and not state.run.get("greeted",false):
			begin_greeting()
	refresh_journal()

func begin_greeting():
	pending_exchange=true
	var safe_position=player.global_position
	if dwellings.hall:
		# The detached gallery may no longer exist on retry.
		var shop=dwellings.homes[dwellings.SHOP]
		safe_position=shop.to_global(Vector3(shop.entry,.2,1.25))-dwellings.OFFSET
	checkpoint={"position":safe_position,"yaw":player.orbit_yaw,"pitch":player.orbit_pitch,
		"facing":player.model.rotation.y,"hour":clock.hour,"hill":exploration.rite.hill}
	encounter.begin(self)

func greeting_lines() -> Array[Dictionary]:
	if not passage.previous(self).is_empty():
		if cycle>=2 and not chapter.familiar_dialogue.is_empty():return chapter.familiar_dialogue
		if not chapter.return_dialogue.is_empty():return chapter.return_dialogue
	return chapter.dusk_dialogue

func advance_time(delta:float):
	umbrella.advance(delta)
	if hook_time>0.:
		hook_time-=delta
		if hook_time<=0. or choose_target()!="hook":
			hook_time=0.
			captions.clear("hook_paper")
	yard.refresh(self)
	yard.advance(self,delta)
	tea.update_heat(self)
	if encounter.active:exploration.cooldown=maxf(exploration.cooldown,.25)
	encounter.advance(self,delta)
	if encounter.chasing:
		exchange.cancel()
		player.follow_dialogue(exchange)
		captions.clear("greeting")
	if inner.age>=0.:return
	if cycle!=previous_cycle:
		reset_reading()
	if has_meta("campaign") and not (encounter.active or exchange.active or pending_exchange):
		clock.advance(delta*arrival_air.pace(self)*(.36 if not clock.is_night() and clock.hour>=16. else 1.))
		return
	if exploration.rite.released() or state.run.get("umbrella_night",false):
		clock.advance(delta)
		return
	if not clock.is_night():
		clock.advance(minf(delta,maxf(0.,chapter.daylight_limit-clock.hour)*clock.cycle_seconds/24.))
		return
	if pending_exchange and clock.cue_remaining<=0.:
		pending_exchange=false
		captions.clear("retry")
		state.run.greeted=true
		echo_time=0.
		echoes=0
		if exchange.start(greeting_lines()):
			exchange.paused=true
	if exchange.active:
		exchange.paused=echo_time>=0.
		for line in exchange.advance(delta):
			if line=="":captions.clear("greeting")
			else:captions.show("greeting",line,35)
	player.follow_dialogue(exchange)

func reset_reading():
	hook_time=0.
	captions.clear("hook_paper")
	yard.silence(self)
	umbrella.reset()
	encounter.finish(self)
	previous_cycle=cycle
	last_page="invitation"
	pending_exchange=false
	exchange.cancel()
	player.follow_dialogue(exchange)
	captions.clear("greeting")

func save_game(path:String) -> Error:
	if encounter.active or pending_exchange or exchange.active:return ERR_BUSY
	return super.save_game(path)

func load_game(path:String) -> bool:
	if encounter.active or book.visible or not super.load_game(path):return false
	reset_reading()
	return true

func retry_dusk():
	score.silence()
	score.cue("inn_retry")
	encounter.finish(self)
	dwellings.leave(self)
	player.reset_at(checkpoint.position)
	player.orbit_yaw=checkpoint.yaw
	player.orbit_pitch=checkpoint.pitch
	player.model.rotation.y=checkpoint.facing
	player.update_camera()
	clock.hour=checkpoint.hour
	clock.cue_remaining=1.5
	exploration.rite.turn(checkpoint.hill)
	captions.clear("greeting")
	exchange.cancel()
	player.follow_dialogue(exchange)
	state.run.erase("greeted")
	pending_exchange=true
	encounter.begin(self)
	captions.show("retry","他抓住了你的手。再听见名字，别回头。",60)

func mount_lamp():
	super.mount_lamp()
	exploration.rite.turn(state.run.get("trial_hill",false))

func discovery_reserved() -> bool:
	return encounter.active or pending_exchange or exchange.active or yard.elapsed>=0. \
		or umbrella.beat!=umbrella.Beat.IDLE or umbrella.shadow_time>0. or umbrella.steps>0 \
		or umbrella.moving or (umbrella.held() and clock.is_night() and umbrella.near_door())

func opening_whisper() -> String:
	if cycle>0:return super.opening_whisper()
	return ("喘口气……师父都走了十七年，谁寄的信？　" if arrival_air and player.breath_left>0. else "师父死了十七年。谁寄来的信？　") + (book_button() if using_gamepad else "J") + " 翻阅"

func ledger_whisper() -> String:
	return "水声停了。客栈里又翻过一页。" if umbrella.done() else super.ledger_whisper()

func discovery_offers(audio):
	if dwellings.inside==0 and not umbrella.done() and not umbrella.held():
		var rack:Vector3=umbrella.props.rack.to_global(Vector3(.25,.1,.15))
		# Let the actual falling drop land. Listen again on returning from the inn.
		if fmod(umbrella.props.age,1.)<.12:
			var hint:="檐下那把伞，还在滴水。" if sky.effective_rain>.1 else "没下雨。檐下怎么有水声？"
			if exploration.rite.released():hint="桥灯已经挂好了。客栈檐下，还有一把伞没人认领。"
			if umbrella.read_page():hint="伞沿缺了一角，和纸上画的一样。"
			if audio.offer(self,"rack","drop",rack,5.8,hint,11.,-6.):return
		if not audio.heard.has("rack") and audio.listener.distance_to(rack)<=5.8:return
	super.discovery_offers(audio)
