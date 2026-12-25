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
