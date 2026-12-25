extends "res://tests/runtime/story_walk.gd"
## No teleport or quest writes. Walk from the valley to both entrances.
func settle(n:int):
	for i in n:await physics_frame

func use(id:String):
	if failed:return
	await action("umbrella/"+id)

func run():
	if "campaign" in OS.get_cmdline_user_args():town=preload("res://scenes/systems/campaign.tscn").instantiate()
	else:town=preload("res://scenes/one_night.tscn").instantiate()
	root.add_child(town)
	p=town.player
	var u=town.umbrella
	await settle(8)
	var entry:=[]
	for z in range(102,24,-2):entry.append([town.get_node("Valley").lane(z),z])
	await walk(entry+PLAN.ROADS[0][2].slice(0,4)+[[-5.65,3],[-5.65,2.05]])
	await use("paper")
	await walk([[-5,4],[-1,2],[1,1],[2,-6.8],[1.55,-6.8]])
	await use("take")
	await use("return")
	if not u.read_page() or u.held():fail("lost paper on return")
	await use("take")
	await walk([[2,-3.7]])
	await use("try")
	await walk([[1,1],[-6,6]])
	await use("dusk")
	if not failed:
		await settle(245)
		await walk([[-5,4]])
		await settle(55)
		if not u.props.shadow.visible:fail("no follower after stopping")
	await walk([[-5.65,3],[-5.65,2.05]])
	if not failed:
		await settle(140)
		await use("tap")
		await settle(10)
		await use("tap")
		await settle(300)
		if u.revealed():fail("two taps accepted")
		await use("tap")
		await settle(290)
		await use("leave")
		if not u.done() or u.held() or not town.found.is_empty() or town.ritual_done:fail("independent ending")
	if not failed:print("PASS umbrella walk")
	town.queue_free()
	await process_frame
	OS.delay_msec(350)
	quit(int(failed))
