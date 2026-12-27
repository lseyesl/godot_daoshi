extends RefCounted
## The front end owns one request at a time, including during paused menus.
const MAIN = "res://scenes/main.tscn"
const CAMPAIGN = "res://scenes/systems/campaign.tscn"
const STUDIO = "res://scenes/systems/director.tscn"
# First-use initializers can retain RefCounteds if run on a loader thread
# in Godot 4.7. Keep them alive on the main thread through scene loading.
const COMMON = [
	"res://scripts/player.gd",
	"res://scripts/old_streets.gd",
	"res://scripts/town.gd",
	"res://scripts/valley.gd",
	"res://scripts/temple_hillside.gd",
	"res://scripts/apparition.gd",
]
var pending := ""
var stopped := false

func stop():
	stopped = true
	if not pending.is_empty():
		ResourceLoader.load_threaded_get(pending)
		pending = ""

func read(tree: SceneTree, path: String, label: Label) -> PackedScene:
	var scripts := []
	var paths := COMMON.duplicate()
	if path == CAMPAIGN:
		paths.append("res://scripts/runtime/campaign.gd")
	elif path == STUDIO:
		paths.append("res://scripts/runtime/director_studio.gd")
	var started := Time.get_ticks_usec()
	for item in paths:
		if stopped: return null
		var script := load(item)
		if not script: return null
		scripts.append(script)
		# Cached scripts on a retry do not need a frame of their own.
		if Time.get_ticks_usec() - started > 4000:
			label.text = "正在准备行程… %d/%d" % [scripts.size(), paths.size()]
			await tree.process_frame
			started = Time.get_ticks_usec()
	if stopped: return null
	if ResourceLoader.load_threaded_request(path, "PackedScene", false) != OK:
		return null
	pending = path
	var progress := []
	var percent := -1
	while not stopped:
		var state := ResourceLoader.load_threaded_get_status(path, progress)
		if state != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			# Failed requests also need a matching get.
			var result := ResourceLoader.load_threaded_get(path) as PackedScene
			pending = ""
			if not result: return null
			label.text = "正在布置街巷…"
			await tree.process_frame
			return null if stopped else result
		if progress and percent != int(progress[0] * 100.):
			percent = int(progress[0] * 100.)
			label.text = "正在载入小镇… %d%%" % percent
		await tree.process_frame
	return null
