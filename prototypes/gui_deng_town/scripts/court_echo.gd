extends RefCounted
## Trigger once a night just past the second gate. No dependency on the quest inventory.
const AUDIO=preload("res://scripts/town_audio.gd")
const ENTRY=AABB(Vector3(118.8,31.55,-29.6),Vector3(4.6,1.5,5.2))
const COURT=AABB(Vector3(115,30.6,-37),Vector3(18,3.8,20))
const BEATS=[.2,.93,1.71,3.05]
const STEPS=[preload("res://assets/foley/stone-step-1.ogg"),preload("res://assets/foley/stone-step-3.ogg"),preload("res://assets/foley/stone-step-4.ogg")]
const CAPTIONS=["身后传来脚步声。","脚步近了。","脚步停在背后。","西侧鼓亭响了一声，地上的积水泛起波纹。"]
var elapsed:=-1.
var next:=0
var spent:=false
var step:AudioStreamPlayer3D
var drum:AudioStreamPlayer3D
var west:OmniLight3D
var altar:OmniLight3D
var face:MeshInstance3D
var rest:Vector3
var caption:Label
var surfaces:Array=[]
var phase:=0.
var daylight:=0.

func setup(town,materials):
	caption=town.echo_caption
	face=town.anchors.at("temple.hide")
	rest=face.position
	step=AUDIO.emitter(town,"FootfallBehind",Vector3.ZERO,9.,2.)
	drum=AUDIO.emitter(town,"WestEcho",town.to_local(face.global_position),17.,4.)
	drum.stream=town.clock.evening_drum.stream
	drum.pitch_scale=.82
	drum.volume_db=-6.
	west=town.point_light(drum.position+Vector3(-.64,.16,.42),Color("e29653"),.32,4.6)
	altar=town.point_light(Vector3(137.36,34.1,-27),Color("ffa454"),2.5,6.8)
	for key in ["temple_ground","temple_paving_1"]:
		var m=materials[key]
		m.set_shader_parameter("puddle",true)
		surfaces.append(m)

func lighting(day:float):
	daylight=day
	var pulse=0.
	if elapsed>=0.:
		var since=elapsed-BEATS[3]
		if since>=0.:pulse=exp(-since*1.45)*(.85+.15*cos(since*16.))
	west.light_energy=lerpf(.43,.08,day)+pulse*3.5
	altar.light_energy=lerpf(1.82,.91,day)*(1.+.035*sin(phase*5.)+.05*sin(phase*2.7))*(1.-.82*pulse)

func clear():
	elapsed=-1.
	next=0
	step.stop()
	drum.stop()
	if caption.text in CAPTIONS:caption.text=""
	face.position=rest
	for m in surfaces:m.set_shader_parameter("beat",-1.)
	lighting(daylight)

func advance(delta:float,player,clock):
	phase=fmod(phase+delta,TAU*10.)
	if not clock.is_night():
		if elapsed>=0.:clear()
		spent=false
		return
	var pos=player.global_position
	var local_pos=Vector3(129,32,-27)+Basis(Vector3.UP,-PI/2.)*clock.to_local(pos)
	if elapsed<0.:
		if spent or not ENTRY.has_point(local_pos) or clock.evening_drum.playing:return
		spent=true
		elapsed=0.
	if not COURT.has_point(local_pos):
		clear()
		return
	elapsed+=delta
	while next<BEATS.size() and elapsed>=BEATS[next]:
		if next<3:
			var behind=player.camera.global_basis.z
			behind.y=0.
			step.global_position=pos+behind.normalized()*(3.6-next*1.26)+Vector3.UP*.12
			step.stream=STEPS[next]
			step.volume_db=-5.+next
			step.play()
		else:drum.play()
		if caption.text.is_empty() or caption.text in CAPTIONS:caption.text=CAPTIONS[next]
		next+=1
	var t=elapsed-BEATS[3]
	if t>=0.:
		face.position=rest+Vector3.BACK*.018*sin(t*38.)*exp(-5.*t)
		for m in surfaces:m.set_shader_parameter("beat",t)
	if t>4.6:clear()
