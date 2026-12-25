extends SceneTree
const Memory=preload("res://scripts/episodes/fourth_room/memory.gd")
func _initialize():
	var state=preload("res://addons/story_runtime/state.gd").new()
	assert(Memory.valid(state.memory))
	assert(not Memory.learn(state.memory,"book"))
	for source in ["keeper","pane","book","promise"]:
		assert(Memory.learn(state.memory,source))
		assert(not Memory.learn(state.memory,source))
		state.reset_cycle()
		assert(state.run.is_empty())
	assert(Memory.stage(state.memory)==Memory.PROMISE)
	for value in [true,1.2,-1,5,"1",null]:
		assert(not Memory.valid({Memory.KEY:value}))
	print("PASS four unique discoveries and memory validation")
	quit()
