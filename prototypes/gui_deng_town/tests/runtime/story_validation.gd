extends SceneTree
const Check=preload("res://story/validate.gd")
const Q=preload("res://story/prologue.tres")
const C=preload("res://story/presentation.tres")
func _initialize():
	var ok:=Check.check(Q,C).is_empty()
	var q=Q.duplicate(true)
	q.goals[3].needs=["missing"]
	ok=ok and not Check.check(q,C).is_empty()
	q=Q.duplicate(true)
	q.goals[2].needs=["token"]
	q.goals[4].needs=["arrived"]
	ok=ok and not Check.check(q,C).is_empty()
	var c=C.duplicate(true)
	c.lines.erase("rub.words")
	ok=ok and not Check.check(Q,c).is_empty()
	c=C.duplicate(true)
	c.lines.erase("street/elder.predawn")
	ok=ok and not Check.check(Q,c).is_empty()
	c=C.duplicate(true)
	c.tracks.hill[1].at=8.
	ok=ok and not Check.check(Q,c).is_empty()
	c=C.duplicate(true)
	c.beats.court.pop_back()
	ok=ok and not Check.check(Q,c).is_empty()
	c=C.duplicate(true)
	c.sounds.clear()
	ok=ok and Check.check(Q,c).is_empty()
	if not ok:push_error("Preflight missed invalid content or rejected silent playback")
	else:print("PASS prologue references, blocked progression, missing lines, timing and silent mode")
	quit(int(not ok))
