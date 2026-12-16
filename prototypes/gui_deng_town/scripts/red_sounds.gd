extends RefCounted
## Original damped wood, shuttle scrape and bell partials. No external recordings.
const RATE=22050
static func cue(kind:String)->AudioStreamWAV:
	var duration=3.6 if kind=="loom" else 2.35
	var data=PackedByteArray()
	data.resize(int(duration*RATE)*2)
	var rng=RandomNumberGenerator.new()
	rng.seed=427
	var taps=[0.,.76,1.03,1.86,2.62,2.89] if kind=="loom" else [0.,.76,1.03]
	if kind=="bell":taps=[0.,.82]
	for beat in taps:
		var tone=1. if beat in [0.,1.86] else 1.27
		for j in mini(int(RATE*1.46),data.size()/2-int(beat*RATE)):
			var t=j/float(RATE)
			var a=TAU*t
			var noise=rng.randf_range(-1.,1.)
			var value=(sin(a*178.*tone)+.44*sin(a*307.*tone)+.3*sin(a*691.))*exp(-t*23.)+.56*noise*exp(-t*96.)
			if kind=="loom" and tone==1.:
				value+=.27*(noise+.43*sin(a*(490.-t*210.)))*sin(PI*minf(1.,t*1.6))
			if kind=="bell":value=(sin(a*852.)+.37*sin(a*1421.)+.18*sin(a*1961.))*exp(-t*3.8)
			var pos=(int(beat*RATE)+j)*2
			data.encode_s16(pos,clampi(data.decode_s16(pos)+int(value*minf(1.,t*900.)*14600),-32768,32767))
	var sound=AudioStreamWAV.new()
	sound.mix_rate=RATE
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.data=data
	if kind=="loom":
		sound.loop_end=data.size()/2
		sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
	return sound
