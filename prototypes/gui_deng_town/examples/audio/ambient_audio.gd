extends Node2D

var elapsed := 0.
var closing := false
var event_age := 10.
var manual := false
var night := false
var x := -9.
var font := SystemFont.new()
const INK := Color("ede7d2")
const MINT := Color("85cbb7")
const GOLD := Color("edb976")

func _ready() -> void:
	font.font_names = PackedStringArray(["Noto Serif CJK SC","Microsoft YaHei","PingFang SC"])
	$Mix.event_played.connect(func(_zone): event_age = 0.)
	get_tree().auto_accept_quit = false

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		finish()

func finish() -> void:
	if closing:
		return
	closing = true
	set_process(false)
	$Mix.stop_all()
	var release_at := Time.get_ticks_msec()+350
	await get_tree().create_timer(.5).timeout
	# Accelerated headless playback can run much faster than the audio driver.
	if DisplayServer.get_name()=="headless":
		OS.delay_msec(maxi(0,release_at-Time.get_ticks_msec()))
	get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.is_action_pressed("ui_accept"):
			manual = true
			night = not night
		elif event.is_action_pressed("ui_cancel"):
			manual = false
			elapsed = 0.

func _process(delta: float) -> void:
	if OS.get_cmdline_user_args().has("--record-walk") and elapsed+delta>=23.999:
		finish()
		return
	var axis := Input.get_axis("ui_left","ui_right")
	event_age += delta
	if axis!=0.:
		manual = true
		x = clampf(x+axis*delta*4.,-9.,17.)
	if not manual:
		elapsed = fmod(elapsed+delta,24.)
		night = elapsed>=7.5 and elapsed<21.
		x = -9.+9.*smoothstep(2.,6.,elapsed)+17.*smoothstep(11.,19.,elapsed)-26.*smoothstep(20.,24.,elapsed)
	$Listener.position.x = x
	$Mix.advance($Listener.global_position,float(not night),delta)
	queue_redraw()

func label(at: Vector2, text: String, size: int, color: Color) -> void:
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,size),Color("101e26"))
	var ratio := minf(size.x/960.,size.y/540.)
	draw_set_transform((size-Vector2(960,540)*ratio)*.5,0.,Vector2.ONE*ratio)
	label(Vector2(58,60),"归 灯 镇    /    环 境 声 漫 游",21,MINT)
	label(Vector2(780,60),"手动" if manual else "自动试听",19,INK)
	var site := "客栈" if $Mix.shelter>.5 else ("河岸" if x>6. else "街巷")
	label(Vector2(58,122),("夜间" if night else "白天")+"  ·  "+site,38,INK)
	if event_age<1.7:
		label(Vector2(600,120),"木梁异响",25,GOLD)
	draw_rect(Rect2(268,162,196,60),Color("483d35"))
	draw_rect(Rect2(646,162,179,60),Color("1c424d"))
	draw_line(Vector2(90,192),Vector2(818,192),MINT,2.)
	for pair in [[93,"街巷"],[341,"客栈"],[678,"河岸"]]:
		label(Vector2(pair[0],251),pair[1],18,INK)
	var p := Vector2(366.+28.*x,192)
	draw_circle(p,14.,GOLD)
	draw_circle(p,6.,Color("192932"))
	var levels := [$Mix/Wildlife.voices[0],$Mix/Wildlife.voices[1],$Mix/Room.voices[0],$Mix/River.voices[0]]
	for i in 4:
		var y := 310.+i*39.
		label(Vector2(58,y),["鸟鸣","夜虫","室内","流水"][i],20,INK)
		draw_rect(Rect2(170,y-12,650,6),Color("293f46"))
		draw_rect(Rect2(170,y-12,650*clampf(levels[i].volume_linear*3.5,0.,1.),6),MINT)
	label(Vector2(58,503),"左右移动     /     确认键切换昼夜     /     取消键恢复自动试听",17,INK)
