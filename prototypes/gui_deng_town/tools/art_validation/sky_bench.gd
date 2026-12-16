extends SceneTree
const SkyNode=preload("res://addons/day_night/sky.gd")
var args=OS.get_cmdline_user_args()
var folder=args[0]
var mode=int(args[1])
var sky
var camera
var peak=0
func _initialize():call_deferred("run")

func memory():
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var start=Time.get_ticks_usec()
	sky=SkyNode.new()
	sky.autonomous=false
	sky.hour=12.
	if mode>0:
		sky.set("quality",mini(2,mode))
		if mode==3:load("res://examples/environment/day_night/sky_maps/setup.gd").install(sky)
	root.add_child(sky)
	camera=Camera3D.new()
	root.add_child(camera)
	camera.rotation_degrees=Vector3(26,156,0)
	await RenderingServer.frame_post_draw
	var load_ms=(Time.get_ticks_usec()-start)*.001
	var samples=[]
	var previous=Time.get_ticks_usec()
	var begin=previous
	while previous-begin<70000000:
		sky.apply_at(12.)
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		if previous-begin>=10000000:samples.append((now-previous)*.001)
		previous=now
	samples.sort()
	var data={"mode":mode,"size":str(root.size),"adapter":RenderingServer.get_video_adapter_name(),"count":samples.size(),"median":samples[samples.size()/2],"p95":samples[int(samples.size()*.95)],"first_ms":load_ms,"texture":memory()}
	root.get_texture().get_image().save_png(folder+"/bench%d.png"%mode)
	var longest=0.
	for h in [17.5,0.,5.,12.]:
		var tick=Time.get_ticks_usec()
		sky.apply_at(h)
		await RenderingServer.frame_post_draw
		longest=maxf(longest,(Time.get_ticks_usec()-tick)*.001)
		peak=maxi(peak,memory())
	data.switch_ms=longest
	data.peak_bytes=peak
	print(data)
	FileAccess.open(folder+"/bench%d.json"%mode,FileAccess.WRITE).store_string(JSON.stringify(data,"  "))
	quit()
