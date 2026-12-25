extends "res://scripts/town.gd"
func _ready():
	super._ready()
	var h=dwellings.homes[9]
	player.spawn=h.to_global(Vector3(h.entry,.28,1.64))
	player.reset_at(player.spawn)
	player.orbit_yaw=h.global_rotation.y+PI
	player.orbit_pitch=-.23
	player.model.rotation.y=player.orbit_yaw-PI
	player.update_camera()
	episodes.configure([])
	field_guide.show_lantern_controls=false
	player.model.settings=player.model.settings.duplicate()
	player.orbit_yaw+=.16
	clock.hour=17.62
	clock.cycle_seconds=1800.
	journal.hide()
	clock_label.hide()
	add_child(thread)
	thread.bind(self,true)
	refresh_journal()

var thread=preload("strand.gd").new()
var stage:
	get:return thread.stage
	set(value):thread.stage=value
var bits:
	get:return thread.bits
	set(value):thread.bits=value
var touched:
	get:return thread.touched
	set(value):thread.touched=value
var saw:
	get:return thread.saw
	set(value):thread.saw=value
var echo:
	get:return thread.echo
	set(value):thread.echo=value
var cord:
	get:return thread.cord
	set(value):thread.cord=value
var knock:
	get:return thread.knock
	set(value):thread.knock=value
var loom:
	get:return thread.loom
	set(value):thread.loom=value
var bell:
	get:return thread.bell
	set(value):thread.bell=value
var beat:
	get:return thread.beat
	set(value):thread.beat=value
var reveal:
	get:return thread.reveal
	set(value):thread.reveal=value
var line_time:
	get:return thread.line_time
	set(value):thread.line_time=value
var dwell:
	get:return thread.dwell
	set(value):thread.dwell=value
var reveal_delay:
	get:return thread.reveal_delay
	set(value):thread.reveal_delay=value
func set_apparitions_night(_night:bool):
	# This telling of the night has just one apparition.
	exploration.phase(self,false)

func advance_time(delta:float):
	if stage<1:return
	if clock.hour<23.85:clock.advance(delta*(.33 if clock.is_night() else 1.))

func refresh_journal():
	journal.text=thread.notes()

func candidate()->Interaction:
	var choice=Interaction.new()
	var key="X  " if using_gamepad else "E  "
	if $Valley/NorthLake.boat_node.offer(self,choice,key):return choice
	dwellings.offer(self,choice,key)
	thread.offer(choice,key)
	return choice

func request_interaction(id:String)->bool:
	if id=="" or id!=choose_target():return false
	if id.begins_with("boat/"):return super.request_interaction(id)
	if not dwellings.use(self,id):return false
	return thread.used(id)

func _physics_process(delta:float):
	super._physics_process(delta)
	if is_inside_tree():thread.advance(delta)

func save_game(path:String)->Error:
	state.run.thread=[stage,bits,touched,saw]
	return super.save_game(path)

func load_game(path:String)->bool:
	if has_meta("director_session"):return false
	var snapshot=preload("res://addons/story_runtime/state.gd").new()
	if not snapshot.load_game(path):return false
	var data=snapshot.run.get("thread")
	if not thread.valid(data) or not super.load_game(path):return false
	return thread.restore(data)

func discovery_reserved()->bool:
	return thread.discovery_reserved()

func discovery_offers(audio):
	thread.discovery_offers(audio)

func allow_anomalies()->bool:
	return false
