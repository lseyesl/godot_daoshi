extends SceneTree
func _initialize():
	var q=preload("res://story/prologue.tres").duplicate(true)
	var owned={"letter":true,"ledger":true,"optional":true}
	q.items.optional={"name":"可选","note":"可选","sound":"letter"}
	var ok:bool=q.issues().is_empty() and not q.ready(owned)
	owned.old_lantern=true
	ok=ok and q.ready(owned) and q.tally(owned)==3
	var facts={"arrived":true,"clues":true,"lamp":true,"release":true,"token":true}
	ok=ok and q.can_start("drum",facts) and "渡口" in q.objective(facts)
	q.optional_goals=PackedStringArray()
	ok=ok and not q.can_start("drum",facts)
	facts.ferry=true
	ok=ok and q.can_start("drum",facts) and "旧寺" in q.objective(facts)
	q.goals[0].needs=["rope"]
	ok=ok and not q.issues().is_empty()
	if not ok:push_error("Quest conditions")
	else:print("PASS optional clues, required and optional ferry, circular dependencies")
	quit(int(not ok))
