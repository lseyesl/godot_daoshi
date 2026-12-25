extends RefCounted
## Passive, single-track scheduler. The host supplies eligible tracks and gate values.
signal started(id:String,room:int)
signal cue(action:String)
signal ended(id:String,completed:bool)

var rng:=RandomNumberGenerator.new()
var day_chance:=.04
var night_chance:=.20
var danger_bonus:=.05
var cooldown_range:=Vector2(90.,180.)
var cooldown:=0.
var active:=""
var room:=0
var visited:={}
var track:Array=[]
var index:=0
var elapsed:=0.

func reset(history:Dictionary={}):
	stop()
	visited=history.duplicate()
	cooldown=0.

static func valid(sequence)->bool:
	if not sequence is Array or sequence.is_empty():return false
	for beat in sequence:
		if not beat is Array or beat.size() not in [2,4]:return false
		if typeof(beat[0]) not in [TYPE_INT,TYPE_FLOAT] or beat[0]<0. or not is_finite(beat[0]):return false
		if not beat[1] is String or beat[1].is_empty():return false
		if beat.size()==4:
			if not beat[2] is String or beat[2].is_empty():return false
			if typeof(beat[3]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(beat[3]) or beat[3]<beat[0]:return false
	return true

func offer(lot:int,night:bool,danger:bool,choices:Dictionary)->bool:
	if active!="" or cooldown>0. or visited.has(lot) or choices.is_empty():return false
	var chance=night_chance if night else day_chance
	if danger:chance+=danger_bonus
	if rng.randf()>=clampf(chance,0.,1.):return false
	var id:String=choices.keys()[rng.randi_range(0,choices.size()-1)]
	if id.is_empty() or not valid(choices[id]):return false
	room=lot
	active=id
	track=choices[id]
	index=0
	elapsed=0.
	visited[lot]=true
	started.emit(active,lot)
	return true

func stop(completed:=false):
	if active=="":return
	var id=active
	active=""
	room=0
	track=[]
	cooldown=rng.randf_range(cooldown_range.x,cooldown_range.y)
	ended.emit(id,completed)

func advance(dt:float,blocked:bool,gates:Dictionary={}):
	cooldown=maxf(0.,cooldown-dt)
	if active=="":return
	if blocked:
		stop()
		return
	elapsed+=dt
	var step=track[index]
	if elapsed<step[0]:return
	# [minimum wait, cue, optional required gate, timeout]. Never force an unsafe cue.
	if step.size()>2 and not gates.get(step[2],false):
		if elapsed>=step[3]:stop()
		return
	elapsed=0.
	index+=1
	cue.emit(step[1])
	if index>=track.size():stop(true)
