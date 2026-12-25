extends Node3D
## Optional detours. Only physical evidence survives a passage. Listening
## positions and timings are intentionally discarded on load.
const DOCK=Vector3(9.55,.04,-29.5)
const SHOP=Vector3(-7.25,0,-.47)
const COURT=Vector3(115.,32.,-27.)
const KNOCK=preload("res://assets/foley/wood-land.ogg")
const PAPER=preload("res://assets/foley/paper-effigy.ogg")
const CALL=preload("res://assets/foley/temple-keeper.ogg")
const IDS=["draft","paper","bow"]
var t
var hull:=Node3D.new()
var keys=[]
var figures=[]
var light
var rings=[]
var last:Vector3
var still:=0.
var heard:=false
var walking:=false
var keeper
var ripple:=0.
var caption_left:=0.

static func valid(save):
	if save.permanent.has("keeper"):
		if not save.permanent.has_all(IDS) or save.permanent.keeper not in ["names","words"]:return false
	for id in IDS:
		if save.permanent.has(id) and save.permanent[id]!=true:return false
		var value=save.run.get(id,0)
		if not value is int or value<0 or value>(1 if id=="bow" else 3):return false
	return true

func bind(town):
	t=town
	add_child(hull)
	hull.position=Vector3(7.92,-1.,-29.5)
	var piece=t.inner.piece
	piece.call(hull,Vector3.ZERO,Vector3(1.25,.13,4.1),"483127")
	# Wet boards just above the water plane, draft marks on the near rail.
	for i in 13:
		piece.call(hull,Vector3(0,.362,(i-6)*.302),Vector3(1.17,.046,.293),"5d4631" if i%2 else "523c2b")
	for i in 4:
		piece.call(hull,Vector3(.708,.48-i*.086,0),Vector3(.03,.024,.18),"ead9a1")
	for s in [-1,1]:
		piece.call(hull,Vector3(s*.656,.55,0),Vector3(.12,.085,4.34),"39281d")
		for i in 5:
			piece.call(hull,Vector3(0,.48+.046*i,s*(2.19+.14*i)),Vector3(1.34-.2*i,.16,.15),"714932" if i%2 else "583b2c")
		piece.call(hull,Vector3(s*.62,.26,0),Vector3(.09,.55,4.25),"654739",-s*.16)
		piece.call(hull,Vector3(0,.24,s*2.08),Vector3(1.32,.52,.12),"584032")
		piece.call(hull,Vector3(0,.53,s*1.42),Vector3(1.32,.1,.46),"916847")
		var key=Node3D.new()
		keys.append(key)
		add_child(key)
		key.position=DOCK+Vector3(-.36,.41,s*2.5)
		piece.call(key,Vector3.ZERO,Vector3(.1,.26,.16),"d7ad67")
		piece.call(key,Vector3(.05,0,0),Vector3(.02,.15,.04),"932d1d")
		var cut=Node3D.new()
		add_child(cut)
		figures.append(cut)
		cut.position=SHOP+Vector3(s*.75,.02,-.91)
		piece.call(cut,Vector3(0,.64,0),Vector3(.44,1.24,.045),"c8ad84")
		piece.call(cut,Vector3(0,1.43,0),Vector3(.32,.36,.055),"dfc695")
		piece.call(cut,Vector3(0,1.09,0),Vector3(.71,.27,.04),"be9265")
		piece.call(cut,Vector3(0,.83,.03),Vector3(.46,.06,.02),"853a23")
		var label=Label3D.new()
		label.font=preload("res://assets/type/traveller.otf")
		label.text="沈" if s<0 else "照"
		label.font_size=86
		label.pixel_size=.0026
		label.modulate=Color("5b1e17")
		label.outline_size=0
		cut.add_child(label)
		label.position=Vector3(0,1.42,.04)
	light=t.point_light(SHOP+Vector3(0,1.2,-.38),Color("ffbe75"),0.,2.6)
	for i in 3:
		var ring=MeshInstance3D.new()
		ring.mesh=TorusMesh.new()
		ring.mesh.inner_radius=.27
		ring.mesh.outer_radius=.285
		ring.mesh.rings=24
		ring.mesh.ring_segments=5
		add_child(ring)
		ring.position=COURT+Vector3(1.2+i*1.35,.09,.32)
		rings.append(ring)
	reset()

func salute():
	keeper=preload("res://addons/character_system/visual.gd").new()
	keeper.profile=t.actors.actor("TempleKeeper").get_node("Figure/Model").profile
	add_child(keeper)
	keeper.position=Vector3(122.1,32.04,-28.35)
	keeper.rotation.y=-PI/2.
	var tween=keeper.create_tween()
	tween.tween_property(keeper,"rotation:x",.48,.94)
	tween.tween_interval(1.4)
	tween.tween_property(keeper,"rotation:x",0.,1.)
	tween.tween_callback(keeper.queue_free)

func reset():
	if is_instance_valid(keeper):keeper.queue_free()
	walking=false
	heard=false
	still=0.
	last=t.player.global_position
	caption_left=0.
	t.captions.clear("witness")
	sync()

func done(id):
	return t.state.permanent.get(id,false)

func step(id):
	return t.state.run.get(id,0)

func sync():
	hull.position.y=-.98 if done("draft") else -1.26
	for i in 2:
		keys[i].visible=not done("draft") and step("draft")<i+2
		figures[i].position.x=SHOP.x+(2*i-1)*(1.37 if done("paper") else .75)
		figures[i].rotation.y=0. if step("paper")>0 or done("paper") else PI
		figures[i].get_child(4).visible=step("paper")>0 or done("paper")
	light.light_energy=.83 if step("paper") and not done("paper") else 0.
	for ring in rings:ring.visible=walking

func available():
	return t!=null and not (t.inner.age>=0. or t.encounter.active or t.in_guest_room() or t.exchange.active or t.pending_exchange or t.exploration.rite.active())

func offer(choice):
	if not available() or choice.selected!="":return
	var pos=t.player.global_position
	var button="X  " if t.using_gamepad else "E  "
	if not done("draft") and pos.distance_to(DOCK)<2.96 and pos.x<10.95:
		if step("draft")==0:choice.offer("witness/draft",button+"看空船吃水",8)
		elif step("draft")==3:
			if t.facts().token:choice.offer("witness/shore",button+"出示渡牌 · 送船返岸",8)
			else:choice.hint="还差桥头的渡牌"
		else:
			var key=keys[step("draft")-1]
			if heard and pos.distance_to(key.position)<1.65:choice.offer("witness/key",button+"还一块房牌",8)
			else:choice.hint="走到"+("北" if step("draft")==1 else "南")+"头木桩边，停步听"
	elif not done("paper") and pos.distance_to(SHOP)<1.86 and pos.z<.68 and pos.z> -1.38:
		if step("paper")==0:choice.offer("witness/paper",button+"挑亮纸屏",8)
		elif step("paper")==3:choice.offer("witness/join",button+"合上两个剪字",8)
		else:
			var i=step("paper")-1
			var ray=figures[i].position+Vector3.UP*1.42-pos-Vector3.UP*1.42
			if (-t.player.camera.global_basis.z).dot(ray.normalized())>.86:
				choice.offer("witness/read",button+"描下透光的字",8)
			else:choice.hint="看向"+("左" if i==0 else "右")+"边纸人的脸"
	elif not done("bow") and t.clock.is_night() and pos.distance_to(COURT)<1.86 and not walking and not step("bow"):
		choice.offer("witness/bow",button+"听身后的脚步",8)

func say(text):
	caption_left=4.
	t.quiet_left=5.
	t.captions.show("witness",text,41)

func use(id):
	if t.book.visible or id!=t.choose_target():return false
	match id:
		"witness/draft":
			t.state.run.draft=1
			t.score.cue("draft_mark")
			say("空船压着水线。北头的木桩在响。")
		"witness/key":
			t.state.run.draft+=1
			if step("draft")==3 and not t.facts().token:t.score.cue("draft_wait")
			heard=false
			say("南头也响了。" if step("draft")==2 else "房牌还清了。船工还在等渡牌。")
		"witness/shore":
			t.state.permanent.draft=true
			t.score.cue("draft_shore")
			say("船浮起来了。船工折返救过人，舱里只剩一张缺名的纸样。")
		"witness/paper","witness/read":
			t.state.run.paper=step("paper")+1
			t.score.cue(["","paper_screen","paper_left","paper_right"][step("paper")])
			t.soundscape.play_prop(SHOP,PAPER,-7.)
			say(["","灯后有两个字。先看左边。","沈。右边的脸动了。","照。是我的名字。"][step("paper")])
		"witness/join":
			t.state.permanent.paper=true
			t.score.cue("paper_join")
			say("纸人给我让路。灯签背面画着旧寺鼓亭。")
		"witness/bow":
			walking=true
			t.soundscape.play_prop(COURT-Vector3.RIGHT*2.,CALL,-4.)
			say("有人在背后叫我。朝鼓亭走，别回头。")
		_:return false
	t.last_page="bow" if walking else "paper" if id in ["witness/paper","witness/read","witness/join"] else "draft"
	sync()
	return true

func advance(dt):
	if caption_left>0.:
		caption_left-=dt
		if caption_left<=0.:t.captions.clear("witness")
	var p=t.player.global_position
	if not done("draft") and step("draft") in [1,2]:
		var point=keys[step("draft")-1].position
		if p.distance_to(point)>1.65 or p.distance_to(last)>.01:
			heard=false
			still=0.
		elif not heard and available():
			still+=dt
			if still>.65:
				heard=true
				t.soundscape.play_prop(point,KNOCK,-3.)
	last=p
	if walking:
		ripple=fmod(ripple+dt,1.5)
		for i in rings.size():
			var radius=fposmod(ripple-i*.5,1.5)
			rings[i].scale=Vector3(radius+.1,.28,radius+.1)
		if not available() or not t.clock.is_night() or p.distance_to(COURT)>7. or -t.player.camera.global_basis.z.x<.1:
			walking=false
			t.score.cue("bow_broken")
			say("脚步断了。回到积水边再听。")
			sync()
		elif p.x>118.8 and absf(p.z+27.)<2.:
			t.state.run.bow=1
			t.score.cue("bow_pass")
			walking=false
			say("鼓声从左边来。归还鼓槌。")
			sync()
	if step("bow") and not done("bow") and t.inner.armed and p.distance_to(t.inner.WEST)<2.1 and t.clock.is_night():
		t.state.permanent.bow=true
		t.score.cue("bow_salute")
		salute()
		t.last_page="bow"
		t.soundscape.play_prop(t.inner.WEST,CALL,-8.)
		say("守殿人朝我身后行礼。东钟亭下，两个沈照。")

func pages():
	var out=[]
	for id in IDS:
		if not done(id) and not step(id) and not (walking and id=="bow"):continue
		var title={"draft":"空船吃水","paper":"借一张脸","bow":"背朝来人"}[id]
		var source={"draft":"渡口木桩","paper":"纸扎铺","bow":"旧寺鼓亭"}[id]
		var hint={"draft":"去两头停步听，再带渡牌返岸。","paper":"从铺前透光看左右两张脸。","bow":"朝鼓亭走，莫回头，归还鼓槌。"}[id]
		var body={"draft":"船工回过头，救了两趟人。\n纸样缺名，剪边出自纸扎铺。","paper":"灯签上的名字是沈照。\n纸背画着旧寺鼓亭。","bow":"他拜的是我身后那个人。\n东钟亭下有两行相同的名字。"}[id]
		if id=="paper" and t.found.has("ledger"):body+="\n账上复悬桥灯的也是我。"
		out.append({"id":id,"title":title,"source":source,"body":body if done(id) else hint,"remark":"旧忆  ·  "+source if done(id) else "疑处  ·  "+title})
	return out
