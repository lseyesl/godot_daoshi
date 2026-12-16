extends SceneTree
const Report := preload("res://addons/art_validation/report.gd")
const Geometry := preload("res://addons/art_validation/geometry.gd")
var errors := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		errors += 1
		push_error(label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene = preload("res://examples/validation/art_review.tscn").instantiate()
	root.add_child(scene)
	var good := Geometry.new()
	scene.validation_geometry(good)
	check(good.issues.is_empty() and good.counts["接地"]==2,"valid sample geometry")
	scene.get_node("East").position = Vector3(-1.8,1.2,0)
	var packed := PackedScene.new()
	check(packed.pack(scene)==OK and ResourceSaver.save(packed,"user://review-test.tscn")==OK,"save sample")
	scene.free()
	scene = ResourceLoader.load("user://review-test.tscn","",ResourceLoader.CACHE_MODE_IGNORE).instantiate()
	root.add_child(scene)
	var bad := Geometry.new()
	scene.validation_geometry(bad)
	bad.seam("exposed",Vector3.ZERO,0.)
	bad.seam("covered",Vector3.DOWN*.2,0.)
	bad.grounded("no terrain",Vector3.ZERO,NAN)
	check(bad.issues.size()==4 and bad.issues[1].type=="投影穿插","floating prop, penetration, seam and invalid terrain")
	scene.free()
	var base := "user://art-review-test/before"
	var current := "user://art-review-test/after"
	var row := {"camera":"front","hour":15.,"fov":60.,"size":[32,32],"renderer":"test","adapter":"test","engine":"4","debug":0,"draw_calls":100,"primitives":500}
	var image := Image.create(32,32,false,Image.FORMAT_RGB8)
	image.fill_rect(Rect2i(0,0,8,8),Color.WHITE)
	for path in [base,current]:
		DirAccess.make_dir_recursive_absolute(path)
		Report.write(path+"/views.json",JSON.stringify({"front-day":row}))
		image.save_png(path+"/front-day.png")
	var report := Report.new()
	check(report.finish(base,"",good,1),"baseline")
	check(report.finish(current,base,good,1) and report.metrics["front-day"].gray_change==0.,"matched rerun")
	check(not report.finish(current,base,bad,1),"geometry blocked")
	check(not report.finish(current,base,good,2),"partial run")
	row.camera = "back"
	Report.write(current+"/views.json",JSON.stringify({"front-day":row}))
	check(not report.finish(current,base,good,1) and "camera" in report.issues[0].detail,"camera mismatch")
	row.camera = "front"
	row.draw_calls = 140
	row.primitives = 700
	Report.write(current+"/views.json",JSON.stringify({"front-day":row}))
	image.fill(Color.BLACK)
	image.save_png(current+"/front-day.png")
	check(not report.finish(current,base,good,1) and report.metrics.is_empty(),"blank image")
	image.fill_rect(Rect2i(8,8,24,24),Color.WHITE)
	image.save_png(current+"/front-day.png")
	check(not report.finish(current,base,good,1) and report.issues.size()==3,"visual, draws and primitive regression")
	if errors==0:
		print("PASS saved scene, ground/seam/overlap, repeat, partial, camera, blank, image and budget checks")
	quit(int(errors>0))
