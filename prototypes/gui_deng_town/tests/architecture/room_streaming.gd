extends "res://tests/architecture/interiors.gd"

func signature(room):
	var data=[room.desk,room.trace,room.resident,room.prop_height,room.scroll_x,room.layout_items,room.furniture_names,room.zones]
	for child in room.find_children("*","CollisionShape3D",true,false):
		data.append([child.transform,child.shape.size])
	for part in room.find_children("*","MeshInstance3D",true,false):
		data.append([part.transform,hash(part.mesh.get_faces()) if part.name=="DepartureTrace" else part.mesh.get_instance_id(),part.layers])
	return hash(data)

func run():
	town=load("res://scenes/main.tscn").instantiate()
	root.add_child(town)
	p=town.player
	await settle(8)
	town.set_physics_process(false)
	p.set_physics_process(false)
	var d=town.dwellings
	d.resources[d.ROOM]=load(d.ROOM)
	await check_budget(d)
	for id in [13,35,41,19,25,9,18,2,8,28]:
		var h=d.homes[id]
		p.global_position=h.to_global(Vector3(h.entry,.2,1.))
		d.stream(town)
		check(d.inside==id and h.content!=null,"priority %d"%id)
		if not h.content:continue
		var old=signature(h.content)
		var prev=weakref(h.content)
		h.content.illuminate(false)
		var extra=Node3D.new()
		extra.name="Transient"
		h.content.add_child(extra)
		p.global_position+=Vector3.UP*40.
		d.stream(town)
		await settle(2)
		check(not h.content and prev.get_ref()==null,"release %d"%id)
		p.global_position=h.to_global(Vector3(h.entry,.2,1.))
		d.stream(town)
		check(signature(h.content)==old,"geometry %d"%id)
		check(not h.content.has_node("Transient") and h.content.flame.visible,"fresh state %d"%id)
		for pivot in h.wings:
			check(pivot.get_node_or_null("InsideFinish")!=null,"lining %d"%id)
		check(d.templates.size()<=d.CACHE_LIMIT,"bounded")
	for h in d.homes.values():
		p.global_position=h.to_global(Vector3(h.entry,.2,1.))
		d.stream(town)
		check(d.templates.size()<=d.CACHE_LIMIT and h.content,"eviction")
		await physics_frame
	check(d.templates.size()==d.CACHE_LIMIT and not d.templates.has(3),"shop exclusion")
	print("Room streaming errors ",errors)
	town.queue_free()
	await process_frame
	OS.delay_msec(600)
	quit(int(errors>0))

# Repeat several physics ticks per rendered frame in the dense block, then
# cross the candidate-cache boundary in small steps with a window left open.
func check_budget(d):
	var h=d.homes[10]
	var center=h.to_global(Vector3(h.entry,.2,1.18))
	p.global_position=center
	d.advance(town)
	var around=d.near_homes.duplicate()
	check(around.size()>2 and around.all(func(x):return x.content!=null),"synchronous preload")
	var window=null
	for x in around:
		if x.sash and center.distance_to(x.global_position)>d.XR_SEALED_RADIUS:
			window=x
			break
	check(window!=null,"distant window fixture")
	if window:window.set_window(true,true)
	p.global_position=center+Vector3.UP*40.
	d.stream(town)
	await process_frame
	p.global_position=center
	for tick in 4:d.stream(town)
	check(h.content and d.inside==10 and around.filter(func(x):return x.content!=null).size()==1,"occupied first on warm return")
	var xr=p.xr!=null
	if "--xr-sim" in OS.get_cmdline_user_args():check(xr,"XR simulation attached")
	var previous=-100
	for i in around.size()*(d.XR_PREFETCH_FRAMES if xr else 1):
		await process_frame
		var before=around.filter(func(x):return x.content!=null).size()
		for tick in 4:d.stream(town)
		var count=around.filter(func(x):return x.content!=null).size()
		if count!=before:
			check(count==before+1 and (not xr or i-previous>=d.XR_PREFETCH_FRAMES),"prefetch budget")
			previous=i
	for x in around:
		var eligible=not xr or x.opened or x.vented or center.distance_to(x.global_position)<=d.XR_SEALED_RADIUS
		check((x.content!=null)==eligible,"window and sealed rooms %d"%x.lot)
	if window:window.set_window(false,true)
	p.global_position=h.global_position+Vector3.UP*13.
	d.stream(town)
	check(h.content and h.content.flame.visible and not h.content.lamp.visible and not h.content.bounce.visible,"retained room light")
	for i in 80:
		p.global_position=center+Vector3.RIGHT*(i*.25)
		d.stream(town)
		var expected=d.buildings_in_order.filter(func(x):return p.global_position.distance_to(x.global_position)<=d.MOUNT_RADIUS)
		check(d.near_homes==expected,"candidate order %d"%i)
	check(not h.content,"release beyond retention")
