extends Control
## The scene owns input bindings and interaction eligibility. This layer only presents them.
const GOLD:=Color("e3bd7c")
const IVORY:=Color("fff0cf")
const INK:=Color("22201c")
const VERMILION:=Color("993828")
const DARK:=Color("101818da")
var town
var font:=SystemFont.new()
var opened:=false
var rescue_time:=0.
var rescue_ready:=false

func can_rescue()->bool:
	return town.player.desktop_eye() and town.in_guest_room()

func rescue(dt:float):
	if not can_rescue():return
	if not Input.is_action_pressed("interact"):
		rescue_ready=true
		rescue_time=0.
	elif rescue_ready:
		rescue_time+=dt
		if rescue_time>=2.:
			toggle_book()
			town.survival.room.use(town,"fourth/leave")
	queue_redraw()

var objective:=""
var remaining:=0.
var intro:=8.
var pad:=false
var chapter:=false
var show_lantern_controls:=true
var fade:=0.
var last_hint:=""

func setup(host):
	town=host
	chapter=host.has_method("can_wait")
	font.font_names=PackedStringArray(["Noto Serif CJK SC","Songti SC","SimSun","Microsoft YaHei"])
	font.fallbacks=[preload("res://assets/type/traveller.otf")]
	process_mode=Node.PROCESS_MODE_ALWAYS
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Keep the existing text sources and visibility controls used by replay tools.
	for label in [town.prompt,town.controls,town.journal,town.clock_label]:
		label.self_modulate.a=0.

func toggle_book():
	if not is_visible_in_tree() or (not opened and get_tree().paused):return
	rescue_time=0.
	rescue_ready=false
	opened=not opened
	get_tree().paused=opened
	town.echo_caption.visible=not opened
	queue_redraw()

func vr()->bool:
	return town.player.xr!=null

func _input(event):
	if get_tree().paused and not opened:return
	if opened and town.has_meta("campaign") and event.is_action_pressed("ui_accept") and town.get_parent().has_method("menu"):
		toggle_book()
		town.get_parent().menu()
		get_viewport().set_input_as_handled()
		return
	if not is_visible_in_tree():return
	if event.is_action_pressed("field_guide") and (opened or not get_tree().paused):
		town.set_using_gamepad(event is InputEventJoypadButton)
		toggle_book()
	elif opened:
		if event is InputEventKey and event.pressed:town.set_using_gamepad(false)
		if event is InputEventJoypadButton and event.pressed:town.set_using_gamepad(true)
		if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index==JOY_BUTTON_B):
			opened=false
			get_tree().paused=false
			town.echo_caption.show()
	else:return
	get_viewport().set_input_as_handled()
	pad=town.using_gamepad
	queue_redraw()

func _exit_tree():
	if opened:get_tree().paused=false

func _process(delta):
	if not is_visible_in_tree():return
	pad=town.using_gamepad
	if town.survival:
		fire_time+=delta
		smoke=maxf(0.,smoke-delta)
		if town.survival.fires.count<last_fire:smoke=1.
		last_fire=town.survival.fires.count
	if opened:
		rescue(delta)
		return
	var next:String=town.journal.text
	if chapter:
		var local:String=town.umbrella.focus()
		if local!="":next="归灯镇\n"+local
	if objective!=next:
		objective=next
		remaining=8.
	remaining=maxf(0.,remaining-delta)
	intro=maxf(0.,intro-delta)
	if last_hint!=town.prompt.text:
		if last_hint.is_empty():fade=.85 if chapter and town.target.begins_with("umbrella/") else 0.
		last_hint=town.prompt.text
	fade=move_toward(fade,1.,delta*7.)
	queue_redraw()

func ink(s:String,x:float,y:float,px:int,col:Color,width:float=-1.):
	var align:=HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(font,Vector2(x,y),s,align,width,px,col)

func key(s:String,x:float,y:float,w:float,light:=false):
	var color:=INK if light else IVORY
	var fill:=Color("f4dfb6") if light else Color("202827")
	if pad and s in ["A","X","Y","B"]:
		draw_circle(Vector2(x+w*.5,y+16),16,fill)
		draw_arc(Vector2(x+w*.5,y+16),15,0,TAU,32,color,1.5,true)
	else:
		draw_rect(Rect2(x,y,w,32),fill)
		draw_rect(Rect2(x,y,w,32),color,false,1.)
		draw_line(Vector2(x+3,y+29),Vector2(x+w-3,y+29),Color(color,.38))
	ink(s,x,y+22,16,color,w)

func landscape():
	# A quiet margin cut from three ink washes, drawn only when the guide changes.
	var rng:=RandomNumberGenerator.new()
	rng.seed=17
	for i in 1450:
		var p:=Vector2(rng.randf_range(14,996),rng.randf_range(16,578))
		draw_line(p,p+Vector2(rng.randf_range(.8,4.),.5),Color("95684222"))
	draw_circle(Vector2(885,315),27,Color("b149302d"))
	for layer in 3:
		var edge:=PackedVector2Array([Vector2(440,383)])
		for i in 131:
			var x:=i/130.
			var rise:=sin(x*PI*.85)*(.45+.24*sin(x*16+layer)+.12*cos(x*37+layer*4)+.05*sin(x*84))
			edge.append(Vector2(440+i*4,380-(115-layer*29)*rise-rng.randf_range(0,5)))
		edge.append(Vector2(960,383))
		draw_colored_polygon(edge,Color(.17,.26,.23,.07+.035*layer))

func guide():
	draw_rect(Rect2(Vector2.ZERO,size),Color("091211cc"))
	var scale_factor:=minf(size.x/1120.,size.y/720.)
	draw_set_transform(size*.5-Vector2(506,298)*scale_factor,0.,Vector2.ONE*scale_factor)
	draw_rect(Rect2(6,9,1012,596),Color("090d0c80"))
	draw_rect(Rect2(0,0,1012,596),Color("e6d1a9"))
	landscape()
	draw_rect(Rect2(12,12,988,572),Color("95774e"),false,1.)
	draw_rect(Rect2(44,38,48,48),VERMILION)
	ink("行",44,74,30,IVORY,48)
	ink("行路手记",112,74,34,INK)
	ink("归 灯 镇    /    "+("PCVR" if vr() else "手柄" if pad else "键盘与鼠标"),742,70,19,VERMILION)
	draw_line(Vector2(44,106),Vector2(968,106),Color("96754a"))
	var rows=[["WASD","左摇杆","移动"],["鼠标","右摇杆","环顾"],["Shift","LB","奔跑"],["Q","RB","换肩"],["Space","A","跳跃"],["E","X","调查与交互"],["←  →","十字键","转灯"],["R","View","重置场景"]]
	if town.player.allow_views:
		rows.append(["V","按右杆","切换视角"])
	if chapter:
		rows[6][2]="转灯与翻页"
		if town.has_meta("campaign"):rows[7]=["Enter","A","手记内打开暂停菜单"]
		rows.insert(7,["J",town.book_button(),"翻阅与收起信物"])
	elif not show_lantern_controls:rows.remove_at(6)
	if vr():
		rows=[["左摇杆","移动"],["右杆左右","转身 30°"],["右杆前推","松开短移，侧拨取消"],["按右杆","校准坐姿与站姿"],["右扳机","调查、开门、摇铃"],["右握","指向线索并拿取"],["A / B","摇铃 / 画符，桥头转灯"],["左扳机","回应、上香"],["左腕","看阳火，抬手挥腕摇铃"]]
	for i in rows.size():
		key(rows[i][0 if vr() else int(pad)],48,128+(39 if rows.size()>9 else 43)*i,100,true)
		ink(rows[i][-1],171,151+(39 if rows.size()>9 else 43)*i,20,INK)
	draw_line(Vector2(400,130),Vector2(400,500),Color("ae936b"))
	ink("此刻",438,156,23,VERMILION)
	var lines:PackedStringArray=town.journal.text.split("\n")
	if chapter and town.encounter.active:lines=PackedStringArray(["","街上传来了喊声。避到墙后，或正面贴符。"])
	var notes=town.survival.room if town.survival and town.survival.fires.enabled else null
	var writing=notes and notes.stage(town)>0
	for i in range(1,lines.size()):
		ink(lines[i],438,160+i*22 if writing else 165+i*35,18 if writing else 19,INK)
	if chapter and not town.survival:
		var note:String=town.umbrella.note()
		if note!="":ink(note,438,388,18,VERMILION)
		ink("遇险",438,420,23,VERMILION)
		ink("绕到墙后甩开追赶。近身时面向掌柜，",438,457,19,INK)
		ink("按 "+("X" if pad else "E")+" 贴符。被抓后保留证物。",438,489,19,INK)
	if town.survival and town.survival.fires.enabled:
		if writing:
			draw_rect(Rect2(426,272,542,111),Color("e6d1a9dc"))
			ink("肆号房 · 旧忆",438,291,19,VERMILION)
			for i in notes.stage(town):
				ink(notes.NOTES[i],438,313+i*21,18,INK)
			if notes.stage(town)==3:ink("夜里再问桥头掌柜，或听听门外。",438,376,17,INK)
		elif notes.knocks==4:
			ink("墙后敲了四下。桥头掌柜知道些什么？",438,373,18,INK)
		var fire=town.survival.fires
		ink("阳火  %d / 3    ·    复火符  %s"%[fire.count,"有" if fire.charm else "已用"],438,404,21,VERMILION)
		ink("长按 %s 回应，松开取消。青焰借出，%s 收回。"%["左扳机" if vr() else "Y" if pad else "F","X" if vr() else "十字下" if pad else "H"],438,429,18,INK)
		ink("剩一火有影跟随，火尽被追上会失去本轮进度。",438,461,18,INK)
		ink("%s 用复火符或回店补熄火，借火天明归还。"%("左握" if vr() else "十字键上" if pad else "G"),438,493,18,INK)
	draw_line(Vector2(44,528),Vector2(968,528),Color("96754a"))
	ink("游戏已暂停",48,563,18,INK)
	if town.survival and town.survival.skills and not can_rescue():
		if town.state.memory.has("passengers"):ink("回水湖 · 去时一人，回来两人",348,72,18,VERMILION)
		ink("A 摇铃    B 画符    ·    夜间连摇会招影" if vr() else "B 摇铃    按左杆 画符" if pad else "B 摇铃    C 画符    ·    夜间连摇会招影",268,563,17,VERMILION)
	if can_rescue():
		ink("受困时长按 %s 两秒返回客栈"%("X" if pad else "E"),290,563,18,VERMILION)
		draw_rect(Rect2(290,570,260*rescue_time/2.,3),VERMILION)
	ink("Y  返回" if vr() else "Start 或 B  返回" if pad else "F1 或 Esc  返回",782,563,18,INK)

func marker():
	if vr():return
	var id:String=town.target
	var point:Vector3
	if town.item_nodes.has(id):point=town.item_nodes[id].global_position
	elif id.begins_with("street/"):
		var cast=town.residents
		if not cast or cast.speaker!="":return
		var actor=cast.actors.get(id.trim_prefix(cast.PREFIX))
		if not actor or not actor.is_visible_in_tree():return
		point=actor.global_position+Vector3.UP*.96
	elif id.begins_with("home/") and id.ends_with("/trace"):
		var h=town.dwellings.homes.get(int(id.get_slice("/",1)))
		if not h or not h.content:return
		point=h.to_global(h.content.trace+Vector3.UP*1.08)
	elif id=="token":point=town.exploration.rite.drop
	elif id=="seal":point=town.innkeeper.global_position+Vector3.UP*1.35
	elif id in ["hook","ring","dusk"]:
		point=town.anchors.point("bridge.hook")-Vector3.UP*.5
		if id=="dusk" and town.player.global_position.distance_to(point)>3.:
			point=town.regions.inn.anchor.to_global(Vector3(2.33,1.,0.))
	elif id in town.inner.ACTIONS:point=town.inner.WEST if id=="drum" else town.inner.EAST
	else:return
	var camera=town.player.camera
	if not camera.is_position_in_frustum(point):return
	var pos:Vector2=camera.unproject_position(point)+Vector2(0,-24)
	if not Rect2(18,18,size.x-36,size.y-170).has_point(pos):return
	var diamond:=PackedVector2Array([pos+Vector2.UP*11,pos+Vector2.RIGHT*8,pos+Vector2.DOWN*11,pos+Vector2.LEFT*8,pos+Vector2.UP*11])
	draw_colored_polygon(diamond.slice(0,4),DARK)
	draw_polyline(diamond,GOLD,1.6,true)
	draw_circle(pos,3,IVORY)

func prompt_bar():
	var s:=last_hint.strip_edges()
	if s.is_empty():return
	var button:=""
	var urgent:bool=chapter and town.encounter.chasing
	if urgent:
		button="X" if pad else "E"
		s="贴符定身" if town.target=="seal" else "近身面向掌柜贴符，或躲到墙后"
	elif town.target=="ring" and s.ends_with("摇铃"):
		button="X" if pad else "E"
		s="摇铃     "+("十字键左右" if pad else "←  →")+" 转灯   ·   亮面朝"+("山路" if town.exploration.rite.hill else "桥面")
	elif s.left(1) in ["J","Y","E","X"] and s.substr(1,1)==" ":
		button=s.left(1)
		s=s.substr(1).strip_edges()
	if vr() and button!="":
		button=""
		s="右扳机  "+s.replace("十字键左右","A / B").replace("←  →","A / B")
	if pad:s=s.replace("← 山墙　→ 河岸","十字键左右转灯")
	var w:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+64.+(48. if button!="" else 0.)
	var f:=minf(1.,(size.x-36.)/w)
	var a:=1. if urgent else fade
	draw_set_transform(Vector2((size.x-w*f)*.5,size.y-117+6*(1.-a)),0.,Vector2.ONE*f)
	draw_rect(Rect2(0,0,w,56),Color(VERMILION if urgent else DARK,.91*a))
	draw_rect(Rect2(0,0,4,56),Color(GOLD,a))
	if a<.35:return
	if button!="":key(button,22,12,36)
	ink(s,74 if button!="" else 32,36,22,Color(IVORY,a))

func _draw():
	if not town:return
	if vr() and town.player.xr.ritual and town.player.xr.ritual.writing_mode:return
	if opened:
		guide()
		return
	if town.inner.age>=0.:return
	if town.journal.visible and not (chapter and town.encounter.active) and remaining>0. and not objective.is_empty():
		var a:=minf(1.,remaining*2.)
		var line:=objective.get_slice("\n",1)
		var width:=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+76.
		draw_rect(Rect2(26,25,width,56),Color(DARK,.83*a))
		draw_rect(Rect2(36,35,34,36),Color(VERMILION,a))
		ink("记",36,61,22,Color(IVORY,a),34)
		ink(line,82,61,20,Color(IVORY,a))
	if town.clock_label.visible:
		var s:String=town.clock_label.text
		var w:=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+36.
		draw_rect(Rect2(size.x-w-26,25,w,40),DARK)
		ink(s,size.x-w-8,52,18,GOLD)
	if town.controls.visible and not (vr() and town.player.xr.ritual and town.player.xr.ritual.props.bell.visible):
		var tip:="手记"
		if town.survival and town.survival.skills:
			var status=town.survival.skills.status(town)
			if status!="":tip+="  "+status
			elif intro>0.:tip+="   A 摇铃   B 画符" if vr() else "   B 摇铃   "+("按左杆" if pad else "C")+" 画符"
		if intro>0. and not town.player.vessel and tip=="手记":
			tip+="   ·   "+("左杆移动   右杆转身" if vr() else "左摇杆移动   右摇杆环顾" if pad else "WASD 移动   鼠标环顾")
		var width:=font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+102.
		draw_rect(Rect2(26,size.y-60,width,42),DARK)
		key("Y" if vr() else "Start" if pad else "F1",32,size.y-55,60)
		ink(tip,104,size.y-32,16,IVORY)
	if not vr() and town.survival and town.survival.fires.enabled and town.prompt.visible:draw_fires(town.survival.fires)
	if town.survival and town.survival.hint!="" and town.prompt.visible:
		var line:String=town.survival.hint.strip_edges()
		var w=font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+40
		draw_rect(Rect2((size.x-w)*.5,97,w,41),DARK)
		ink(line,(size.x-w)*.5,125,20,GOLD,w)
	if town.survival and town.survival.skills and town.prompt.visible:
		var a=town.survival.skills
		if a.effects.intensity>0.:
			draw_rect(Rect2(Vector2.ZERO,size),Color(GOLD,a.effects.intensity*.56),false,6.)
		if a.notice_time>0.:
			var width=font.get_string_size(a.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+40
			var top=148 if town.survival.hint!="" else 97
			draw_rect(Rect2((size.x-width)*.5,top,width,41),DARK)
			ink(a.notice,(size.x-width)*.5,top+28,20,GOLD,width)
	if town.prompt.visible:
		marker()
		prompt_bar()

var fire_time:=0.
var smoke:=0.
var last_fire:=3

func draw_fires(f):
	var borrowed:int=f.loans.size()
	var y:=size.y-94.
	draw_rect(Rect2(26,y-25,324 if borrowed else 175,48),DARK)
	for i in 3:
		var p:=Vector2(53+i*30,y+7)
		var slot:int=[2,0,1][i]
		draw_arc(p-Vector2(0,3),10,.22,PI-.22,15,GOLD,1.6,true)
		if slot>=f.count+borrowed:continue
		var lit:bool=slot<f.count
		var color:=Color("ffad48") if lit else Color("59c6bf")
		var wave:=sin(fire_time*(13. if f.count==1 else 4.)+i*2)
		var tip:=Vector2(3*wave,-19-wave*(4 if f.count==1 else 2))
		draw_circle(p+Vector2(0,-6),13,Color(color,.13))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-5),p+Vector2(-4,-12),p+tip,p+Vector2(7,-6),p+Vector2(4,0),p+Vector2(-4,0)]),color)
		draw_circle(p-Vector2(0,4),3,IVORY)
	if smoke>0.:
		draw_circle(Vector2(83,y-28+smoke*16),5-smoke*3,Color(IVORY,smoke*.6))
	ink("阳火 %d/3"%f.count,132,y+6,17,GOLD)
	if borrowed:ink("借出%d · %s 收回"%[borrowed,"十字下" if pad else "H"],210,y+6,16,IVORY)
