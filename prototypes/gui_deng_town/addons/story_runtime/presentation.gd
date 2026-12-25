extends Resource
@export var lines:Dictionary={}
@export var sounds:Dictionary={}
@export var tracks:Dictionary={}
@export var beats:Dictionary={}
@export var phase_lock:=3.62
@export var dawn_lock:=10.8

func line(id:String,variant:="") -> String:
	return lines.get(id+"."+variant,lines.get(id,""))

func stream(id:String,step:=0) -> AudioStream:
	var pool=sounds.get(id)
	if pool is Array:
		if pool.is_empty():return null
		pool=pool[posmod(step,pool.size())]
	return pool as AudioStream

func play(player:Node,id:String,index:=0) -> bool:
	var clip=stream(id,index)
	if not clip:return false
	player.stream=clip
	player.play()
	return true
