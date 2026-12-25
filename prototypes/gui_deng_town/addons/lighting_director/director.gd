extends RefCounted
## Ordered, feathered local grades. Camera settings are rebuilt from the clock
## each frame, so standing still never accumulates a tint.
var zones:Array=[]
var wind_sources:Array=[]
var wind_level:=-1.

func apply(env:Environment,p:Vector3,hour:float,day:float,cycle:int,tension:float):
	var mist=1.-smoothstep(.15,1.7,absf(hour-6.2))
	var gust=(.68+.32*sin(hour*.93))*(1.-.58*mist)
	if absf(gust-wind_level)>.01:
		wind_level=gust
		for source in wind_sources:source.strength(gust)
	for zone in zones:
		var offset=(p-zone[0]).abs()-zone[1]
		var d=offset.max(Vector3.ZERO).length()
		if d>=zone[2]:continue
		var w=(1.-smoothstep(0.,zone[2],d))*(1.-.47*day)
		env.fog_light_color=env.fog_light_color.lerp(zone[3],w*.47)
		env.ambient_light_color=env.ambient_light_color.lerp(zone[3].lightened(.32),w*.29)
		env.fog_density*=lerpf(1.,zone[4],w)
		env.tonemap_exposure*=lerpf(1.,zone[5],w)
	env.adjustment_enabled=true
	env.adjustment_saturation=1.-minf(.22,cycle*.065)-.10*tension
	env.adjustment_contrast=1.+.033*tension
