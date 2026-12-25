extends "res://scripts/episodes/one_night/one_night.gd"
## The player campaign uses one town, one clock and the original story actions.
var ending=preload("res://scripts/episodes/long_night/ending.gd").new()
var witnesses=preload("res://scripts/episodes/long_night/witnesses.gd").new()
var thread=preload("res://scripts/episodes/red_thread/strand.gd").new()
var thread_cycle=0
var pull_left:=0.

func _ready():
	super._ready()
	add_child(thread)
	thread.bind(self,false)
	add_child(witnesses)
	witnesses.bind(self)
	add_child(ending)
	ending.bind(self)
	refresh_journal()

func candidate()->Interaction:
	var choice=super.candidate()
	if choice.selected=="rope":
		var key="X" if using_gamepad else "E"
		choice.hint=key+(" 再牵归门 · 退开取消" if pull_left>0. else " 试牵内绳 · 查看归门代价")
	if choice.selected.begins_with("home/"):thread.offer(choice,"X  " if using_gamepad else "E  ")
	witnesses.offer(choice)
	return choice

func request_interaction(id:String)->bool:
	if id.begins_with("witness/"):return witnesses.use(id)
	if id=="rope":
		if choose_target()!="rope":return false
		if pull_left<=0.:
			pull_left=7.
			captions.show("passage","归门将失去本轮物件与未完仪式。拓印、送别与旧忆会留下。",60)
			return true
		clear_pull()
	if not super.request_interaction(id):return false
	if id.begins_with("home/") and int(id.get_slice("/",1)) in [9,10,12,22]:
		thread.used(id)
		state.run.thread=thread.snapshot()
		if thread.stage>0:last_page="thread"
		if thread.stage==5:state.permanent.thread_sent=true
	return true

func _physics_process(delta:float):
	if pull_left>0.:
		pull_left-=delta
		if pull_left<=0. or inner.target(self)!="rope":
			clear_pull()
			score.cue("temple_cancel")
	quiet_tick(delta)
	super._physics_process(delta)
	if not is_inside_tree():return
	if cycle!=thread_cycle:
		thread_cycle=cycle
		clear_pull()
		thread.restore(returned_thread())
		witnesses.reset()
	witnesses.advance(delta)
	ending.advance(delta)
	var seen=thread.saw
	thread.advance(delta)
	if seen!=thread.saw:state.run.thread=thread.snapshot()

func discovery_reserved()->bool:
	return quiet_left>0. or super.discovery_reserved() or in_guest_room() or (thread.is_inside_tree() and thread.discovery_reserved() and dwellings.inside in [9,10,12,22])

func discovery_offers(audio):
	if thread.is_inside_tree():thread.discovery_offers(audio)
	super.discovery_offers(audio)

func allow_anomalies()->bool:
	return not (thread.stage in [1,2,3,4] and dwellings.inside in [9,10,12,22])

func load_game(path:String)->bool:
	if not super.load_game(path):return false
	ending.clear()
	thread_cycle=cycle
	witnesses.reset()
	thread.restore(state.run.get("thread",returned_thread()))
	return true

func refresh_journal():
	super.refresh_journal()
	if not arrived and cycle>0:
		journal.text="归灯镇\n"+("上一回，桥边有人叫我的小名。" if inner.memory=="words" else "信背多了四个人的名字。" if inner.memory=="names" else "山口的灰，还是热的。")
	elif not arrived and cycle==0:
		journal.text="归灯镇\n师父要我挂回桥灯。"+("View" if using_gamepad else "J")+" 拆信"
	elif arrived and not quest.ready(found):
		var question="桥头有半枚朱印，客栈是谁在等我？" if state.run.get("scorch",false) else "十七年前的信，为什么叫我住一宿？"
		if found.has("ledger"):question="谁替我付了十七年的灯油钱？"
		elif found.has("letter"):question="有人要摘灯，师父却叫我挂回去。"
		journal.text="归灯镇\n"+question+"\n"+quest.objective(facts())
	if encounter.active:journal.text="归灯镇\n避到墙后，或面向掌柜贴符。"

func extra_pages():
	var pages=[]
	if thread.stage>0:
		var lines=thread.notes().split("\n")
		var seen=lines.slice(maxi(1,lines.size()-4))
		var leads=["","去西巷听听织机。","棉絮怕暗，布样怕风。去找摇篮和线轴。","带两截线回到织架。","回药铺，看看原来的药方。","我是什么时候送过这包药的？"]
		pages.append({"id":"thread","title":"长命缕","source":"西巷  /  药铺与织户  ·  所见","body":"\n".join(seen),"remark":"疑处  ·  "+leads[thread.stage]})
	if umbrella.held() or umbrella.done() or state.run.get("umbrella_found",false):
		pages.append({"id":"rain","title":"檐下的水声","source":"客栈  /  伞架与老槐","body":umbrella.note().replace(" · ","\n"),"remark":"疑处  ·  敲门的声音，和我听见的一样吗？"})
	if state.memory.has("passengers"):
		pages.append({"id":"slip","title":"湿船票","source":"回水湖  /  孤树下","body":"去时一人。\n回来两人。","remark":"疑处  ·  回程我一直看着船头。"})
	if state.memory.has("prescription"):
		pages.append({"id":"prescription","title":"封门药签","source":"西巷药铺  /  门外  ·  显字","body":"桃儿生于暮鼓时。\n药钱未清，典去长命缕。\n收据上是母亲的指印。","remark":"疑处  ·  病的是孩子，为何拿娘的寿数抵账？"})
	if witnesses.t:pages.append_array(witnesses.pages())
	if state.permanent.has("keeper"):pages.append(ending.page())
	return pages

# Reserve the foreground only for a story beat or the short silence following it.
var quiet_left:=0.
func quiet_tick(delta):
	var spell=survival.skills if survival else null
	var busy=encounter.active or pending_exchange or exchange.active or umbrella.beat!=umbrella.Beat.IDLE or thread.reveal_delay>0. or thread.beat>0. or is_instance_valid(thread.echo)
	if spell and (spell.delay>0. or spell.effects.intensity>0.):busy=true
	if busy or exploration.focus!="" or inner.age>=0.:
		quiet_left=6.
	else:quiet_left=maxf(0.,quiet_left-delta)
	if busy:
		exploration.cooldown=maxf(.25,exploration.cooldown)

func listen_place():
	var house=survival.skills.door(self)
	if house and house.lot in [9,10,12,22]:return house
	if player.global_position.distance_to(anchors.point("bridge.hook"))<5.:return anchors.at("bridge.hook")
	return null

func answer_place(point):
	if point==anchors.at("bridge.hook"):return "桥下有脚步 · 随身铃只问路，送别要用桥灯"
	return {9:"屉里一声轻响 · 封门可读旧药签",10:"摇篮边的铃声发闷",12:"窗纸后传来断线声",22:"织机响了，屋内没人"}[point.lot]

func ward_read(house):
	if house.lot!=9 or not state.run.get("heard_drawer",false):return
	state.memory.prescription=true
	score.cue("rx_ward")
	last_page="prescription"
	survival.skills.say("药签浮字，记进了信物册。")

func clear_pull():
	pull_left=0.
	captions.clear("passage")

func returned_thread():
	return [5,3,3,false] if state.permanent.get("thread_sent",false) else [0,0,0,false]
