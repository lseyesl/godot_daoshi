extends Control
## A paused, read-only view. The current run remains the authority for evidence.
const INK:=Color("342d22")
const RED:=Color("97382b")
const PALE:=Color("ecdab2")
var font:=SystemFont.new()
var pages:Array=[]
var action="story_book"
var index:=0
var host:Node
var read_letter:=false
var read_rx:=false
var pad:=false
var hud:CanvasLayer

func _ready():
	font.font_names=PackedStringArray(["Noto Serif CJK SC","Songti SC","SimSun"])
	font.fallbacks=[preload("res://assets/type/traveller.otf")]
	process_mode=Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func open(town,preferred:String):
	if visible or get_tree().paused:return
	host=town
	pages.clear()
	pad=town.using_gamepad
	hud=town.journal.get_parent()
	var ids=["invitation"]
	for key in town.chapter.pages:
		if town.found.has(key) or (key=="scorch" and town.state.run.get("scorch",false)):ids.append(key)
	if town.umbrella.read_page():ids.append("umbrella_paper")
	if town.inner.memory!="":ids.append("memory")
	for id in ids:
		var page:Dictionary=town.chapter.pages[id].duplicate()
		page.id=id
		if id=="ledger" and not town.passage.previous(town).is_empty():
			page.source="柜台  /  末页夹着上回的流水"
			page.slip=town.passage.account(town).replace("，","\n")+ "\n"+town.passage.margin(town).replace("。","\n").strip_edges()
		if id=="memory":page.body=town.cues.line("memory",town.inner.memory)
		if id=="scorch" and town.found.has("old_lantern"):
			page.remark=page.get("comparison",page.remark)
		if id=="old_lantern" and town.state.run.get("heard_hill",false) and town.state.run.get("heard_river",false):
			page.remark=page.get("comparison",page.remark)
		pages.append(page)
	if town.has_method("extra_pages"):
		for leaf in town.extra_pages():
			pages.append(leaf)
			ids.append(leaf.id)
	index=maxi(0,ids.find(preferred))
	hud.hide()
	show()
	get_tree().paused=true
	queue_redraw()

func close():
	if not visible:return
	hide()
	hud.show()
	get_tree().paused=false
	var id=pages[index].id
	if id=="invitation":
		host.score.cue("gate_again" if read_letter else "letter")
		read_letter=true
	elif id=="memory" and host.inner.memory in ["names","words"]:
		host.score.cue("loop_"+host.inner.memory)
	elif id=="paper" and host.found.has("ledger") and not host.score.seen.has("paper_account"):
		host.score.once("paper_account")
	elif id in ["draft","paper","bow"] and host.state.permanent.has(id):
		host.score.cue(id+"_again")
	elif id=="keeper":host.score.cue("end_book")
	elif id=="prescription":
		host.score.cue("rx_again" if read_rx else "rx_debt")
		read_rx=true
	elif id=="slip":host.score.cue("lake_again")
	elif id=="old_lantern" and host.state.run.get("heard_hill",false):host.score.cue("bridge_yard")
	elif id=="thread" and host.state.permanent.has("thread_sent"):host.score.cue("thread_again")

func _exit_tree():
	if visible:get_tree().paused=false

func _input(event):
	if not visible:return
	if event.is_action_pressed(action) or event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("turn_hill") or event.is_action_pressed("turn_bridge"):
		index=wrapi(index+(-1 if event.is_action_pressed("turn_hill") else 1),0,pages.size())
		queue_redraw()
	get_viewport().set_input_as_handled()

func ink(content:String,x:float,y:float,px:int,color:=INK):
	draw_string(font,Vector2(x,y),content,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _draw():
	if pages.is_empty():return
	draw_rect(Rect2(Vector2.ZERO,size),Color(.022,.039,.043,.78))
	var scale_factor:=minf(size.x/1280.,size.y/800.)
	draw_set_transform(size*.5-Vector2(640,400)*scale_factor,0.,Vector2.ONE*scale_factor)
	var page:Dictionary=pages[index]
	ink("归 灯 镇     ／     见 闻 录" if action=="campaign_book" else "归 灯 镇     ／     住 一 宿",190,80,20,PALE)
	ink("%02d    /    %02d"%[index+1,pages.size()],981,80,20,PALE)
	draw_rect(Rect2(199,121,902,563),Color(0,0,0,.32))
	draw_rect(Rect2(190,112,900,560),Color("dcc79f"))
	draw_rect(Rect2(209,130,862,524),Color("9c835e"),false,1.)
	var rng:=RandomNumberGenerator.new()
	rng.seed=17
	for i in 2600:
		var a:=Vector2(rng.randf_range(192,1083),rng.randf_range(114,670))
		draw_line(a,a+Vector2(rng.randf_range(1,5),.4),Color(.28,.18,.12,.08))
	for x in [483,790]:
		draw_line(Vector2(x,113),Vector2(x,671),Color(.25,.16,.07,.12),2.)
		draw_line(Vector2(x+2,113),Vector2(x+2,671),Color(1,.95,.8,.24))
	for i in 5:draw_line(Vector2(257,308+i*52),Vector2(747,308+i*52),Color(.37,.24,.12,.2))
	ink(page.title,258,214,39)
	ink(page.source,258,251,18,RED)
	var y:=300
	for line in page.body.split("\n"):
		ink(line,260,y,26)
		y+=52
	if page.has("slip"):
		draw_rect(Rect2(807,164,234,165),Color(0.17,0.12,0.04,0.21))
		draw_rect(Rect2(803,160,234,165),Color("ebd7ae"))
		draw_rect(Rect2(811,168,218,149),Color("ac764e"),false,1.)
		ink("沈 照　／　续 住",828,196,19,RED)
		draw_line(Vector2(825,204),Vector2(1014,204),Color("ac764e"),1.)
		var baseline=230
		for line in page.slip.split("\n"):
			ink(line,829,baseline,19)
			baseline+=26
	if page.id=="ledger":
		for i in 17:
			var x:=260+i%9*47
			var sy:=391+int(i/9)*50
			draw_rect(Rect2(x,sy,33,34),RED,false,1.7)
			ink("结",x+5,sy+25,22,RED)
	draw_line(Vector2(258,512),Vector2(746,512),Color("997f57"),1.)
	y=560
	for line in page.remark.split("\n"):
		ink(line,260,y,22,Color("604e38"))
		y+=35
	draw_colored_polygon(PackedVector2Array([Vector2(1020,112),Vector2(1090,112),Vector2(1090,182)]),Color("b09873"))
	draw_colored_polygon(PackedVector2Array([Vector2(1020,112),Vector2(1090,182),Vector2(1020,182)]),Color("efdcba"))
	draw_colored_polygon(PackedVector2Array([Vector2(1020,672),Vector2(1090,602),Vector2(1020,602)]),Color("efdcba"))
	# Half a square-holed coin resting on the folded sheet.
	draw_set_transform(size*.5+Vector2(272,-4)*scale_factor,-.39,Vector2.ONE*scale_factor)
	var half:=PackedVector2Array()
	for i in 61:half.append(Vector2.from_angle(PI*i/60.)*85.)
	half.append_array(PackedVector2Array([Vector2(-19,0),Vector2(-19,19),Vector2(19,19),Vector2(19,0)]))
	draw_colored_polygon(half,Color("49584a"))
	for radius in [71,80]:draw_arc(Vector2.ZERO,radius,0,PI,60,Color("ad9053"),3,true)
	ink("归",-49,41,24,Color("ceb479"))
	ink("灯",23,41,24,Color("ceb479"))
	draw_set_transform(size*.5-Vector2(640,400)*scale_factor,0.,Vector2.ONE*scale_factor)
	ink("半 枚 房 钱",864,538,20)
	ink("十字键左右    翻页" if pad else "←   →    翻页",190,730,20,PALE)
	ink(("View    收起" if action=="campaign_book" else "Y    收起") if pad else "J    收起",990,730,20,PALE)
