extends RefCounted
## Spatial accents share one voice. Never consume a clue or change a quest.
const SOUNDS := {
	"shutter":preload("res://assets/foley/town/shutter.wav"),
	"bamboo":preload("res://assets/foley/town/bamboo.wav"),
	"pages":preload("res://assets/foley/town/pages.wav"),
	"drop":preload("res://assets/foley/town/drop.wav"),
	"drawer":preload("res://assets/foley/town/drawer.wav"),
	"hull":preload("res://assets/foley/town/hull.wav"),
	"eave":preload("res://assets/foley/town/eave.wav"),
	"leaffall":preload("res://assets/foley/town/leaffall.wav")
}
var anomalies:=preload("res://scripts/runtime/house_anomalies.gd").new()
var voice:AudioStreamPlayer3D
var heard:={}
var next:={}
var time:=0.
var wait:=.75
var line:=0.
var scan:=0.
var last:=""
var listener:Vector3
var rng:=RandomNumberGenerator.new()

func bind(town):
	voice=town.AUDIO.emitter(town.soundscape,"Discovery",Vector3.ZERO,16.,4.)
	town.soundscape.mixer.event_played.connect(_on_creak)

func _on_creak(_zone):
	wait=maxf(wait,4.)

func silence(town):
	if line>0.:town.captions.clear("discovery")
	line=0.
	if voice.playing:voice.stop()
	wait=maxf(wait,1.6)

func reset(town):
	anomalies.restore(town)
	silence(town)
	heard.clear()
	next.clear()
	last=""
	wait=.75
	scan=0.

func offer(town,id:String,sample:String,point:Vector3,radius:float,text:="",repeat:=0.,db:=-10.) -> bool:
	if wait>0. or time<next.get(id,0.) or listener.distance_to(point)>radius:return false
	if heard.has(id) and repeat<=0.:return false
	voice.global_position=point
	voice.max_distance=radius+6.
	voice.volume_db=db + 2.*town.sky.effective_rain
	voice.pitch_scale=rng.randf_range(.93,1.05)
	voice.stream=SOUNDS[sample]
	voice.play()
	last=id
	if not heard.has(id) and not text.is_empty():
		town.captions.show("discovery",text,2)
		line=3.2
	heard[id]=true
	next[id]=time+repeat*rng.randf_range(.92,1.25)
	wait=4.2 if not text.is_empty() else 7.
	return true

func advance(town,delta:float):
	time+=delta
	var mixer=town.soundscape.mixer
	var blocked:bool=not mixer.events_enabled or town.discovery_reserved() or town.soundscape.prop.playing \
		or town.exploration.bridge.elapsed>=0. or town.episodes.active_lot!=0
	if town.captions.entries.size()>int(town.captions.entries.has("discovery")):
		blocked=true
	if town.horror_audio and town.horror_audio.events.director.active!="":
		mixer.events_enabled=false
		return
	if town.allow_anomalies() and anomalies.advance(town,delta,blocked or line>0.):
		mixer.events_enabled=false
		return
	if blocked:
		mixer.events_enabled=false
		silence(town)
		return
	if line>0.:
		line=maxf(0.,line-delta)
		if line<=0.:town.captions.clear("discovery")
	wait=maxf(0.,wait-delta)
	scan-=delta
	if wait<=0. and scan<=0.:
		scan=.08
		listener=town.player.global_position+Vector3.UP
		town.discovery_offers(self)
		if wait<=0. and town.dwellings.inside==0 and mixer.shelter<.5:
			var ferry=town.soundscape.town.get_node("Terraces/FerryWaitingShelter")
			offer(town,"boat","hull",ferry.global_position,10.,"",24.,-12.)
			offer(town,"temple","eave",town.soundscape.temple.get_node("Markers/HallEntrance").global_position+Vector3.UP*2.,11.,"",34.,-16.)
			var tree=town.walk.to_global(town.walk.TREE_BASE)
			if town.sky.effective_rain<.45 and time>=next.get("arrival",0.)+14.:
				offer(town,"leaves","leaffall",tree,7.,"",27.,-14.)
			offer(town,"grove","bamboo",Vector3(48,10,-34),12.,"",20.,-12.)
		if wait<=0. and (town.clock.is_night() or town.sky.effective_rain>.35):
			for home in town.dwellings.near_homes:
				if not home.sash or home.vented or town.dwellings.inside not in [0,home.lot]:continue
				var sill:Vector3=home.to_global(Vector3(-home.width*.5,1.5,home.depth*.5))
				if offer(town,"shutter","shutter",sill,4.5,"",29.,-14.):break
	if wait>0.:mixer.events_enabled=false
