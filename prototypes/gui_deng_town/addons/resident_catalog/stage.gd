@tool
extends SubViewportContainer
const Layout=preload("res://scenes/interiors/footprint.gd")
const Roof=preload("res://scenes/parts/joinery/street_roof.gd")
const Catalog=preload("catalog.gd")
var view:=SubViewport.new()
var eye:=Camera3D.new()
var sun:=DirectionalLight3D.new()
var world:=Environment.new()
var subject:Node3D
var focus:=Vector3.ZERO
var distance:=3.
var angle:=0.
var pitch:=.2
var zoom:=1.
var night:=false
var measured:=Vector3.ZERO
var layout_style:=""
var furniture_names:=""
var cutaway:=false

func _ready():
	stretch=true
	view.own_world_3d=true
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	view.handle_input_locally=false
	add_child(view)
	view.add_child(eye)
	view.add_child(sun)
	eye.near=.018
	eye.fov=55
	eye.environment=world
	world.background_mode=Environment.BG_COLOR
	world.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	sun.rotation_degrees=Vector3(-48,32,0)
	mouse_filter=Control.MOUSE_FILTER_STOP
	visibility_changed.connect(redraw)

func redraw():
	if is_visible_in_tree():view.render_target_update_mode=SubViewport.UPDATE_ONCE

func aim():
	if cutaway:
		eye.position=focus+Vector3.UP*8.
		eye.look_at(focus,Vector3.BACK)
		eye.set_orthogonal((maxf(measured.x,measured.z)+.5)*zoom,5.45,8.04)
		redraw()
		return
	eye.position=focus+Vector3(sin(angle)*cos(pitch),sin(pitch),-cos(angle)*cos(pitch))*distance*zoom
	eye.look_at(focus)
	redraw()

func _gui_input(event):
	if not cutaway and event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		angle-=event.relative.x*.008
		pitch=clampf(pitch+event.relative.y*.007,-1.47,1.47)
		aim()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:zoom=maxf(.17,zoom*.89)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(5.,zoom*1.12)
		aim()

func setup(e,row:Array,dark:bool,wide:bool,plan:=false):
	layout_style=""
	furniture_names=""
	cutaway=plan and e.group==0 and e.lot in Catalog.Records.LOTS
	eye.set_perspective(55.,.018,4000.)
	night=dark
	if subject:subject.free()
	subject=Node3D.new()
	view.add_child(subject)
	world.background_color=Color("121925" if dark else "343d44")
	world.ambient_light_color=Color("879dce" if dark else "fff1dd")
	world.ambient_light_energy=.35 if dark else .84
	sun.light_energy=.16 if dark else 1.03
	zoom=1.
	angle=-.44
	pitch=.24
	measured=Vector3.ZERO
	if e.source.ends_with(".tscn"):
		var packed=load(e.source)
		if not packed:return
		var scene=packed.instantiate()
		subject.add_child(scene)
		var bounds=AABB()
		var parts=subject.find_children("*","MeshInstance3D",true,false)
		for node in parts:
			if not node.mesh:continue
			var box=node.global_transform*node.get_aabb()
			bounds=box if bounds.size==Vector3.ZERO else bounds.merge(box)
		focus=bounds.get_center()
		measured=bounds.size
		distance=maxf(.45,measured.length()*1.32)
	elif e.key=="hall":
		var hall=preload("res://scenes/interiors/deep_house.gd").new()
		subject.add_child(hall)
		hall.build(not dark)
		focus=Vector3(0,1.3,10)
		distance=5.8
		angle=0.
		pitch=.09
		measured=Vector3(9,3.43,12)
	else:
		var lot=e.lot
		if e.group==1:
			lot=11
			row=[e.key,e.label,"",""]
		elif e.group==2:lot=3 if e.key in ["paper","jar","panel"] else 11
		var plot=Catalog.PLAN.BUILDINGS.filter(func(b):return b.id==lot)[0]
		var size=Layout.layout(plot)
		var w=size.w-2*Roof.OVERHANG
		var depth=size.l-2*Roof.OVERHANG
		# Match street entry offsets, including signs, reversed doors and stair lanes.
		var tall=size.kind==1 and lot in Catalog.Records.LOTS and e.group==0
		var h={"width":w,"depth":depth,"lot":lot,"entry":Layout.entrance(lot,w,tall),"loft":null}
		if tall:
			var loft=preload("res://addons/building_interiors/loft.gd").new()
			loft.position.y=.18
			h.loft=loft
			var stair=preload("res://scenes/parts/joinery/timber.gd").new()
			loft.build(stair,w,depth)
			loft.furnish(stair,-w*.5,lot)
			var visual=MeshInstance3D.new()
			visual.mesh=stair.finish()
			visual.position=loft.position
			subject.add_child(visual)
		var room=preload("res://scenes/interiors/room.gd").new()
		subject.add_child(room)
		room.furnish(h,row)
		layout_style=room.layout_style
		furniture_names="、".join(room.furniture_names)
		if tall:h.loft.free()
		room.illuminate(dark)
		if room.bounce:room.bounce.visible=dark
		measured=Vector3(w,3.,depth)
		if lot!=3:
			var walls=preload("res://scenes/parts/joinery/timber.gd").new()
			walls.box(Vector3(0,1.5,depth-.07),Vector3(w,3.,.12),"9e8973")
			for side in [-1,1]:walls.box(Vector3(side*(w*.5-.06),1.5,depth*.5),Vector3(.12,3.,depth),"978069")
			room.part(walls)
		angle=0.
		focus=Vector3(0,1.34,depth-.78)
		pitch=.12
		distance=depth-.98
		if cutaway:
			focus=Vector3(0,0,depth*.5)
		elif e.group==2 and e.key not in ["frame","panel"]:
			focus=room.desk+Vector3(0,.29,0)
			angle=.63
			distance=1.58
			pitch=.32
			if e.key=="scroll":focus.y=1.85
			if e.key=="paper":focus=Vector3(w*.5-.71,1.56,depth-.32)
			if e.key=="jar":focus=Vector3(w*.5-.5,.48,depth-.83)
			if e.key in ["jar","paper"]:angle=-.65
		elif lot!=3 and not wide:
			focus=room.trace+Vector3.UP*(.72 if room.resident[0] in ["mill","meal","cradle"] else 1.12)
			if room.prop_height>0:focus.y=room.trace.y+room.prop_height*.67
			angle=-.52
			pitch=.23
			distance=minf(2.28,depth-.96)
	aim()
