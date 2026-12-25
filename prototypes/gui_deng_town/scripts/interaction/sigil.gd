extends Control
## Points use the same paper space for mouse, stick, recognition and rendering.
const NAMES=["避影符","镇魂符","封门符"]
const PURPOSE=["随身避影 24 秒","驱散近影，止回响 36 秒","住宅门前五米避影 90 秒"]
const GLYPHS=[
	[Vector2(0,-157),Vector2(-66,-94),Vector2(66,-94),Vector2(-49,14),Vector2(50,14),Vector2(0,153)],
	[Vector2(-61,-149),Vector2(61,-149),Vector2(-55,-42),Vector2(59,-42),Vector2(-59,67),Vector2(58,67),Vector2(0,161)],
	[Vector2(-66,142),Vector2(-66,-138),Vector2(66,-138),Vector2(66,142),Vector2(0,76),Vector2(0,-59)]]
const INK=Color("49291e")
const RED=Color("9a2d1c")
const GOLD=Color("f1d9a5")
var host
var kind:=0
var trail:=PackedVector2Array()
var pen:=Vector2.ZERO
var next:=1
var writing:=false
var complete:=false
var note:=""
var mouse_mode
var stick:=false
var confirming:=false
var cursor:=Vector2.INF

func setup(t):
	host=t
	name="Vermilion"
	process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()

func open(pad:bool):
	if visible or get_tree().paused:return
	stick=pad
	kind=1 if host.player.vessel and host.survival.skills.lake.can_cast(host) else 0
	mouse_mode=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	change(0)
	show()
	host.survival.skills.interrupt()
	host.survival.skills.gesture.begin("draw")
	get_tree().paused=true

func close(success:=false):
	if not visible:return
	host.player.jump_block_until=Engine.get_physics_frames()+1
	host.survival.skills.gesture.finish(success)
	hide()
	get_tree().paused=false
	Input.mouse_mode=mouse_mode
	writing=false

func _exit_tree():
	if visible and host:close()

func change(step:int):
	kind=posmod(kind+step,NAMES.size())
	confirming=false
	trail.clear()
	writing=false
	complete=false
	note=""
	pen=GLYPHS[kind][0]
	queue_redraw()

func start(at:Vector2):
	change(0)
	next=1
	pen=at
	writing=true
	if at.distance_to(GLYPHS[kind][0])>24.:note="从朱红圆点起笔"
	trail.append(at)

func sample(at:Vector2):
	var path=GLYPHS[kind]
	if not writing or not note.is_empty():return
	var last=trail[-1]
	if last.distance_to(at)<1.:return
	# Subdivide sparse input so skipping a bend in one event also fails.
	var steps=ceili(last.distance_to(at)/4.)
	for i in range(1,steps+1):
		var q=last.lerp(at,float(i)/steps)
		var edge=Geometry2D.get_closest_point_to_segment(q,path[next-1],path[next])
		if edge.distance_to(q)>25.:
			note="偏出符路，松开重画"
			break
		if next<path.size()-1 and q.distance_to(path[next])<20.:next+=1
	trail.append(at)
	queue_redraw()

func finish():
	if not writing:return
	writing=false
	var path=GLYPHS[kind]
	complete=note.is_empty() and next==path.size()-1 and trail[-1].distance_to(path[-1])<=23.
	note="" if complete else "符路未合，重新起笔"
	pen=path[0]
	queue_redraw()

func zoom()->float:
	return minf(size.x/920.,size.y/594.)

func origin()->Vector2:
	return size*.5-Vector2(182,0)*zoom()

func _process(dt):
	if not visible or not stick or not writing:return
	pen+=Input.get_vector("strafe_left","strafe_right","move_forward","move_back")*dt*149.
	sample(pen)
	queue_redraw()

func confirm():
	if not visible or not complete:return
	var result=host.survival.skills.refusal(host,kind)
	if result=="":
		if host.survival.skills.cast(host,kind):close(true)
	else:
		note=result
		queue_redraw()

func _input(e):
	if not visible or host.player.xr:return
	get_viewport().set_input_as_handled()
	if e.is_echo():return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("draw_sigil") or (e is InputEventJoypadButton and e.button_index==JOY_BUTTON_B and e.pressed):
		close()
		return
	if not writing and not e is InputEventJoypadMotion and (e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right")):
		stick=e is InputEventJoypadButton
		change(-1 if e.is_action_pressed("ui_left") else 1)
		return
	var pad=e is InputEventJoypadButton and e.button_index==JOY_BUTTON_A
	# A also jumps in the street. Resume only on release of the confirmation.
	if complete and pad:
		if e.pressed:
			confirming=true
			return
		if not confirming:return
		confirming=false
	if complete and (pad or (e is InputEventKey and e.keycode==KEY_ENTER and e.pressed)):
		confirm()
	elif pad:
		stick=true
		if e.pressed:start(GLYPHS[kind][0])
		else:finish()
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		stick=false
		pen=(e.position-origin())/zoom()
		if e.pressed:start(pen)
		else:
			sample(pen)
			finish()
	elif e is InputEventMouseMotion and writing and not stick:
		pen=(e.position-origin())/zoom()
		sample(pen)

func ink(x,y,s,px,col):
	draw_string(host.field_guide.font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func _draw():
	if not visible or not host:return
	var vr=host.player.xr!=null
	draw_rect(Rect2(Vector2.ZERO,size),Color("07131648"))
	draw_set_transform(origin(),0.,Vector2.ONE*zoom())
	draw_rect(Rect2(-153,-253,674,506),Color("101a1bf5"))
	draw_rect(Rect2(-128,-230,256,460),Color("ddbc80"))
	draw_rect(Rect2(-119,-221,238,442),Color("9c6234"),false,2.)
	draw_line(Vector2(0,-188),Vector2(0,188),Color("b58c54"),1.)
	var path=GLYPHS[kind]
	draw_polyline(PackedVector2Array(path),Color("926038a0"),12.,true)
	for i in path.size():
		draw_circle(path[i],9. if i==0 else 5.,RED if i==0 else INK)
		ink(path[i].x+12,path[i].y+6,str(i+1),16,INK)
	if trail.size()>1:draw_polyline(trail,RED,8.,true)
	if vr and cursor.is_finite():
		draw_circle(cursor,8.,INK)
		draw_circle(cursor,5.,Color.WHITE)
	elif writing:draw_circle(pen,6.,Color.WHITE)
	ink(169,-179,"归 灯  ·  朱 砂    0%d / 03"%(kind+1),17,GOLD)
	ink(167,-113,NAMES[kind],44,Color("fff2cf"))
	ink(169,-68,PURPOSE[kind],21,GOLD)
	draw_line(Vector2(169,-42),Vector2(472,-42),Color("886744"))
	ink(169,1,"A 换符    右握拖动符纸" if vr else "十字键左右换符" if stick else "←  →    换符",20,GOLD)
	var why=host.survival.skills.refusal(host,kind)
	var help="左 X 确认施符" if complete and why=="" else "笔尖触纸描画，或按右扳机"
	ink(169,39,help if vr else "按住 A，左杆沿数字描画" if stick else "按住左键，按数字一笔描完",20,GOLD)
	var fire=host.survival.fires.count
	var price="仅练笔 · 不耗阳火" if not host.clock.is_night() else ("确认耗一盏阳火   %d → %d"%[fire,fire-1] if fire>1 else "阳火不足 · 仅可练笔")
	ink(169,75,price,18,GOLD)
	if fire==2 and host.clock.is_night():
		ink(169,101,"只余一火，离开门前会招影" if kind==2 else "只余一火，符尽后余影会跟来",18,Color("ff997c"))
	var line=note if note!="" else why if why!="" else ("X  施符" if vr else "A  施符" if stick else "回车  施符") if complete else "从朱红圆点起笔"
	if writing and note.is_empty():line="循迹描画  ·  %d / %d"%[next,path.size()]
	draw_rect(Rect2(166,113,309,53),RED if complete and why=="" else Color("39312a"))
	ink(180,148,line,19,Color("fff1ce"))
	ink(169,211,"B    收笔离开" if stick or vr else "Esc    收笔离开",18,GOLD)
