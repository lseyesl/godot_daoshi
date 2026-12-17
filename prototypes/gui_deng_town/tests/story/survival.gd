extends SceneTree
func _initialize():call_deferred("run")
func run():
	var body=Node3D.new()
	root.add_child(body)
	var fx=preload("res://scripts/runtime/fire_feedback.gd").new()
	fx.bind(body,body)
	fx.lost(2,1.4)
	assert(fx.ember.visible and fx.breath.playing)
	fx.advance(.9,2,false)
	assert(not fx.ember.visible and fx.pulse.playing)
	fx.advance(.1,2,true)
	assert(not fx.pulse.playing and not fx.breath.playing)
	body.free()
	await process_frame
	OS.delay_msec(180)
	var town=preload("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	for i in 8:await physics_frame
	var shade=preload("res://scripts/runtime/fire_shadow.gd").new()
	shade.advance(town,false,.1)
	assert(shade.actor and shade.actor.visible)
	var caught=false
	for i in 50:caught=shade.advance(town,true,.1)
	assert(caught)
	shade.clear()
	assert(not shade.actor.visible)
	town.queue_free()
	await process_frame
	OS.delay_msec(320)
	print("PASS survival feedback")
	quit()
