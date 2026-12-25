extends Node3D
## One spatial voice per listener. Host advances in physics, no automatic timers.
signal sounded(id:String, point:Vector3)
const BANK={
	"giggle":preload("sounds/giggle.wav"),
	"shriek":preload("sounds/shriek.wav"),
	"feast":preload("sounds/feast.wav"),
	"above":preload("res://addons/audio_horror/sounds/above.wav"),
	"ash":preload("res://addons/audio_horror/sounds/ash.wav"),
	"bare":preload("res://addons/audio_horror/sounds/bare.wav"),
	"block":preload("res://addons/audio_horror/sounds/block.wav"),
	"breath":preload("res://addons/audio_horror/sounds/breath.wav"),
	"cat":preload("res://addons/audio_horror/sounds/cat.wav"),
	"chant":preload("res://addons/audio_horror/sounds/chant.wav"),
	"cloth":preload("res://addons/audio_horror/sounds/cloth.wav"),
	"coin":preload("res://addons/audio_horror/sounds/coin.wav"),
	"dog":preload("res://addons/audio_horror/sounds/dog.wav"),
	"drag":preload("res://addons/audio_horror/sounds/drag.wav"),
	"drone":preload("res://addons/audio_horror/sounds/drone.wav"),
	"gong":preload("res://addons/audio_horror/sounds/gong.wav"),
	"latch":preload("res://addons/audio_horror/sounds/latch.wav"),
	"opera":preload("res://addons/audio_horror/sounds/opera.wav"),
	"owl":preload("res://addons/audio_horror/sounds/owl.wav"),
	"rain_tile":preload("res://addons/audio_horror/sounds/rain_tile.wav"),
	"rat":preload("res://addons/audio_horror/sounds/rat.wav"),
	"reed":preload("res://addons/audio_horror/sounds/reed.wav"),
	"rhyme":preload("res://addons/audio_horror/sounds/rhyme.wav"),
	"scratch":preload("res://addons/audio_horror/sounds/scratch.wav"),
	"slam":preload("res://addons/audio_horror/sounds/slam.wav"),
	"snap":preload("res://addons/audio_horror/sounds/snap.wav"),
	"sob":preload("res://addons/audio_horror/sounds/sob.wav"),
	"thunder":preload("res://addons/audio_horror/sounds/thunder.wav"),
	"tiles":preload("res://addons/audio_horror/sounds/tiles.wav"),
	"under":preload("res://addons/audio_horror/sounds/under.wav"),
	"wall":preload("res://addons/audio_horror/sounds/wall.wav"),
	"wedding":preload("res://addons/audio_horror/sounds/wedding.wav"),
	"well":preload("res://addons/audio_horror/sounds/well.wav"),
	"whisper":preload("res://addons/audio_horror/sounds/whisper.wav"),
	"wick":preload("res://addons/audio_horror/sounds/wick.wav"),
	"wind":preload("res://addons/audio_horror/sounds/wind.wav"),
}
const ROOMS={"street":[.37,.07],"house":[.52,.19],"hall":[.91,.35],"bank":[.62,.13]}
var voice:=AudioStreamPlayer3D.new()
var filter:=AudioEffectLowPassFilter.new()
var reverb:=AudioEffectReverb.new()
var bus_name:String
var hush:=0.
var elapsed:=0.
var cooldown:=0.
var time:=0.
var blocked:=false
var active:=""
var history:={}
var look_back:=false
var fade:=0.
var trace:=0.
var origin:Vector3
var destination:Vector3
var direction:Vector3
var level:float
var length:float
var lead:float
var pitch:float
var started:=false
var silence:float
var follow:=""

func _ready():
	bus_name="Horror_"+str(get_instance_id())
	var index=AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index,bus_name)
	AudioServer.set_bus_send(index,"Master")
	filter.cutoff_hz=19000.
	reverb.dry=1.
	reverb.wet=.07
	AudioServer.add_bus_effect(index,filter)
	AudioServer.add_bus_effect(index,reverb)
	voice.bus=bus_name
	voice.unit_size=4.
	voice.max_distance=32.
	voice.max_db=0.
	voice.panning_strength=1.18
	add_child(voice)

func _exit_tree():
	voice.stop()
	var index=AudioServer.get_bus_index(bus_name)
	if index>0:AudioServer.remove_bus(index)

func reset():
	voice.stop()
	active=""
	cooldown=0.
	history.clear()
	hush=0.
	time=0.
	blocked=false
	# Clear the previous room's tail on a load or cycle change.
	var index=AudioServer.get_bus_index(bus_name)
	if index>0:
		AudioServer.remove_bus_effect(index,1)
		AudioServer.add_bus_effect(index,reverb)

func available(id:String)->bool:
	return active=="" and cooldown<=0. and time>=history.get(id,0.) and BANK.has(id)

# A reserved sequence owns the single voice until released by its host.
# Keep normal ambience history intact, including cooldowns for unrelated clips.
func perform(id:String,at:Vector3,to:Vector3,db:float,rate:=1.):
	if not BANK.has(id):return
	if active!="":finish()
	_begin(id,at,to,Vector3.FORWARD,db,0.,false,rate,"")

func offer(id:String,at:Vector3,to:Vector3,forward:Vector3,db:float,pre:=1.35,turn:=true,rate:=1.,second:="")->bool:
	if not available(id) or (second!="" and not BANK.has(second)):return false
	return _begin(id,at,to,forward,db,pre,turn,rate,second)

func _begin(id,at,to,forward,db,pre,turn,rate,second)->bool:
	active=id
	origin=at
	destination=to
	direction=forward.normalized()
	level=clampf(db,-50.,-3.)
	lead=maxf(0.,pre)
	silence=1. if pre>.8 else .16
	pitch=clampf(rate,.6,1.5)
	look_back=turn
	follow=second
	length=BANK[id].get_length()/pitch
	elapsed=0.
	started=false
	trace=0.
	fade=0.
	blocked=false
	return true

func finish():
	voice.stop()
	active=""
	cooldown=12. if started else 2.

func advance(dt:float,ear:Vector3,forward:Vector3,room:String,priority:bool,exclude:Array[RID]=[]):
	time+=dt
	cooldown=maxf(0.,cooldown-dt)
	var space=ROOMS.get(room,ROOMS.street)
	reverb.room_size=move_toward(reverb.room_size,space[0],dt)
	reverb.wet=move_toward(reverb.wet,space[1],dt*.7)
	if priority and active!="":finish()
	hush=move_toward(hush,silence if active!="" else 0.,dt*(1.3 if active!="" else .65))
	if active=="":return
	elapsed+=dt
	var age=elapsed-lead
	if age>=length:
		if follow=="":
			finish()
			return
		active=follow
		follow=""
		lead=.32
		elapsed=0.
		started=false
		origin=destination
		length=BANK[active].get_length()/pitch
		age=-lead
	voice.global_position=origin.lerp(destination,smoothstep(0.,length,age))
	trace-=dt
	if trace<=0.:
		trace=.1
		var query=PhysicsRayQueryParameters3D.create(ear,voice.global_position,1,exclude)
		blocked=not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	filter.cutoff_hz=lerpf(filter.cutoff_hz,1150. if blocked else 19000.,1.-exp(-dt*23.))
	if look_back and not blocked and direction.dot(forward)<.45 and forward.dot(ear.direction_to(voice.global_position))>.62:
		fade=maxf(fade,.01)
	if fade>0.:
		fade+=dt*5.
		if fade>=1.:
			finish()
			return
	if age<0.:return
	voice.volume_db=level-(9. if blocked else 0.)-fade*45.
	if not started:
		voice.stream=BANK[active]
		voice.pitch_scale=pitch
		voice.play()
		started=true
		history[active]=time+64.
		sounded.emit(active,voice.global_position)
