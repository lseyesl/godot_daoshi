extends RefCounted
## Ordered cues. A large delta can cross multiple beats, each delivered once.
var events:Array=[]
var cursor:=0
var elapsed:=0.
var active:=false
var paused:=false

func start(track:Array) -> bool:
	var previous:=0.
	for entry in track:
		if not entry is Dictionary or not entry.has_all(["at","event"]):return false
		if typeof(entry.at) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(entry.at) or entry.at<previous:return false
		previous=entry.at
	events=track.duplicate(true)
	cursor=0
	elapsed=0.
	paused=false
	active=not events.is_empty()
	return active

func advance(delta:float) -> Array:
	var due:=[]
	if not active or paused:return due
	elapsed+=maxf(delta,0.)
	while cursor<events.size() and events[cursor].at<=elapsed:
		due.append(events[cursor].event)
		cursor+=1
	active=cursor<events.size()
	return due

func cancel():
	events.clear()
	active=false
	elapsed=0.
	cursor=0
	paused=false
