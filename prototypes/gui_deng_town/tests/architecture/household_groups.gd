extends "res://tests/architecture/interiors.gd"

func run():
	town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	p=town.player
	await settle(10)
	var homes=town.dwellings
	homes.resources[homes.ROOM]=load(homes.ROOM)
	var styles={}
	var decorated=0
	var stations=0
	var lamps=0
	var traces=0
	for id in homes.RECORDS.LOTS:
		var h=homes.homes[id]
		p.reset_at(h.to_global(Vector3(0,.24,h.depth*.5)))
		homes.advance(town)
		var room=h.content
		if id in preload("res://scenes/interiors/furniture_kit.gd").FIXED:
			check(room.furniture_names.is_empty(),"scripted furniture %d"%id)
		elif not room.furniture_names.is_empty():
			decorated+=1
			var activity={8:"盘绳",14:"半开衣柜",16:"药碾",45:"余下的枣糕",17:"洒落饭粒",18:"晾晒布巾",26:"空陶罐",32:"半开衣柜",50:"旧包袱",33:"半碟小菜",35:"鱼骨",36:"掀开的被角"}
			if id in activity:check(activity[id] in room.furniture_names,"activity %d"%id)
			if id==44:check("半开衣柜" not in room.furniture_names,"tidy cabinet")
			if id==40:check("掀开的被角" not in room.furniture_names,"tidy quilt")
			var personal={"stage":"胭脂盒","dye":"铜镜","silk":"梳妆匣","paper":"家书","watch":"旧钥匙",
				"net":"补网梭","meal":"针插","mill":"针线盘","herbs":"随身药瓶","cradle":"木马拖车"}
			check(personal.get(room.resident[0],"") in room.furniture_names,"personal item %d"%id)
			if room.layout_items[0].type in ["stove","work"]:
				stations+=1
				var tools={"meal":"碗橱","herbs":"药碾","watch":"更梆","net":"竹鱼篓","mill":"量粮斗","paper":"纸灯骨架","silk":"木织机","dye":"靛染缸"}
				check(tools.get(room.resident[0],"") in room.furniture_names,"trade %d"%id)
			for name in room.furniture_names:styles[name]=true
			print("KIT ",id," ",",".join(room.furniture_names))
		var desk=room.desk
		var trace=room.trace
		var shifted=not desk.is_equal_approx(Vector3(-h.width*.5+.65,.93,h.depth-.71))
		var moved=not trace.is_equal_approx(Vector3(h.width*.5-.76,.18,h.depth-.81))
		check(h.desk_contact.position.is_equal_approx(Vector3(desk.x,.55,desk.z)),"desk shape %d"%id)
		check(h.trace_contact.position.is_equal_approx(Vector3(trace.x,.55,trace.z)),"trace shape %d"%id)
		if id in [5,7,9,10,11,12,15,19,21,22,25,31,42]:
			check(not shifted and not moved,"protected home %d"%id)
		var group=[]
		for item in room.layout_items:group.append(item.type)
		print("GROUP ",id," ",desk," ",trace," ",",".join(group))
		if not shifted and not moved:continue
		await settle(12)
		var key="home/%d/"%id
		if shifted:
			lamps+=1
			await walk_to(h,-h.width*.5+.91,h.depth*.5)
			check(town.choose_target()==key+"window","window centre %d %s"%[id,town.choose_target()])
			if desk.x< -1.2:
				await walk_to(h,desk.x+.32,desk.z-.83)
			else:
				await walk_to(h,0.,h.depth*.5)
				await walk_to(h,0.,desk.z)
			check(town.request_interaction(key+"lamp") and not room.flame.visible,"extinguish %d %s %s"%[id,town.choose_target(),h.to_local(p.global_position)])
			check(town.request_interaction(key+"lamp") and room.flame.visible,"restore %d"%id)
			await walk_to(h,0.,h.depth*.5)
		if moved:
			traces+=1
			await walk_to(h,trace.x-.87,trace.z-.26)
			check(town.request_interaction(key+"trace"),"inspect %d %s"%[id,town.choose_target()])
	for item in ["拨浪鼓","积木","交领短衫","木衣架","布鞋","面巾架","铜脸盆","木箍盆","木梳","发簪","束信绳","镇纸","折纸药包"]:
		check(item in styles,"missing personal item "+item)
	print("Trade stations ",stations)
	check(stations==27,"trade station count")
	for model in ["夯土灶","青砖灶","釉砖灶","双耳铁锅","柴薪格","木锅盖","竹蒸笼","木柄汤勺","裁纸案"]:
		check(model in styles,"unused trade item "+model)
	print("Decorated ",decorated," models ",styles.size())
	var base=preload("res://scenes/interiors/furniture_kit.gd")
	check(decorated==34,"household furniture coverage")
	for model in base.TABLES+base.SEATS+base.LAMPS+["草席板床","格扇架子床","围子漆床","折边棉被","侧帐",
			"板条木箱","包铁衣箱","铜扣漆箱","带盖粮缸","编竹篓","格门衣柜","纸匣柜","粮架"]:
		check(styles.has(model),"unused furniture "+model)
	check(lamps>=20 and traces>=10,"unexpected fallback")
	print("Dynamic lamps ",lamps," traces ",traces," errors ",errors)
	town.queue_free()
	await process_frame
	OS.delay_msec(500)
	quit(int(errors>0))
