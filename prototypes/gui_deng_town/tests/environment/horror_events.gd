extends SceneTree
const Director=preload("res://addons/horror_event_system/director.gd")
func _initialize():
	var d=Director.new()
	assert(not Director.valid([]) and not Director.valid([[0,"cue","missing_timeout"]]))
	assert(not Director.valid([[2.,"cue","bad",1.]]))
	d.rng.seed=501
	var track={"one":[[.3,"first","safe",1.],[.4,"last"]]}
	for row in [[false,false,.04],[true,false,.20],[true,true,.25],[false,true,.09]]:
		var hits=0
		for i in 50000:
			d.reset()
			if d.offer(i,row[0],row[1],track):hits+=1
		print("probability ",row," ",hits/50000.)
		assert(absf(hits/50000.-row[2])<.006)
	d.reset()
	d.day_chance=1.
	var cues=[]
	d.cue.connect(func(key):cues.append(key))
	assert(d.offer(1,false,false,track))
	d.advance(.5,false)
	assert(cues.is_empty())
	d.advance(.1,false,{"safe":true})
	d.advance(.5,true)
	assert(cues==["first"] and d.cooldown>=90 and d.cooldown<=180)
	assert(not d.offer(2,false,false,track))
	d.advance(181,false)
	assert(not d.offer(1,false,false,track))
	assert(d.offer(2,false,false,track))
	d.advance(1.1,false)
	assert(d.active=="" and cues==["first"])
	print("PASS history, gates, interruption, cooldown")
	quit()
