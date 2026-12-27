extends SceneTree
## Headless desktop stress case: ten NPCs first seen in close range.
const Resident = preload("res://scripts/characters/resident.gd")
const Visual = preload("res://addons/character_system/visual.gd")
const OUT = "res://assets/actors_runtime/"
var details := []

func _initialize():
	run.call_deferred()

func settle():
	while details.any(func(d): return not d.pending.is_empty()):
		await process_frame
	await process_frame

func run():
	var actors := []
	for id in ["keeper", "ferry-worker", "paper-artisan", "temple-keeper"] + Resident.IDS:
		var actor
		var visual
		if id in Resident.IDS:
			actor = Resident.new()
			root.add_child(actor)
			assert(actor.setup(id, null, true))
			visual = actor.visual
			actor.driver.set_process(false)
		else:
			actor = Visual.new()
			var profile = "innkeeper" if id == "keeper" else id.replace("-", "_")
			actor.profile = load("res://characters/" + profile + ".tres")
			root.add_child(actor)
			visual = actor
		visual.set_grounding(false)
		var detail = visual.skin.get_node("Detail")
		detail.set_process(false)
		actors.append(actor)
		details.append(detail)
	await process_frame
	var start := OS.get_static_memory_usage()
	var requested := 0
	var bytes := 0
	for d in details:
		d.prefetch(3.)
		requested += d.pending.size() + d.near.size()
	await settle()
	for d in details:
		d.select_level(3.)
		assert(d.level == 0)
		for tier in d.near:
			bytes += FileAccess.get_size(d.near[tier].resource_path)
	print("Cold NPC bundles ", requested, ", file bytes ", str(bytes) if bytes > 0 else "unavailable",
		", extra static bytes ", OS.get_static_memory_usage() - start)
	assert(requested == actors.size())
	for d in details:
		var id = d.get_parent().get_meta("detail_id")
		assert(not ResourceLoader.has_cached(OUT + id + "-1.res"))
		# Keep LOD0 on a quick outward crossing until the middle tier arrives.
		d.prefetch(4.6)
		d.select_level(6.)
		assert(d.level == 0 or (d.level == 1 and d.near.has(1)))
	await settle()
	for d in details:
		d.select_level(6.)
		assert(d.level == 1)
		d.prefetch(3.)
		d.select_level(3.)
		assert(d.level == 0 and d.near.size() == 2 and d.pending.is_empty())
		d.get_parent().hide()
		assert(d.near.is_empty() and d.level == 2)
	# A missing close tier must still allow a mid-detail fallback.
	var fallback = details.front()
	fallback.get_parent().show()
	fallback.failed[0] = true
	fallback.prefetch(3.)
	await settle()
	fallback.select_level(3.)
	assert(fallback.level == 1 and fallback.near.keys() == [1])
	# Departure before collection must not pin the late result.
	var leaving = details.back()
	leaving.get_parent().show()
	leaving.prefetch(3.)
	leaving.prefetch(26.)
	await settle()
	assert(leaving.near.is_empty())
	for actor in actors:
		actor.free()
	print("PASS close stream")
	quit()
