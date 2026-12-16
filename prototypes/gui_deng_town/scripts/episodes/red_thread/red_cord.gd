extends Node3D
## The visible strand and the return knots belong only to this episode.
const STRAND_RADIUS := .008
var strand_material=ShaderMaterial.new()
var silk=StandardMaterial3D.new()
var gold=StandardMaterial3D.new()
var ends={}
var street=[]
var needle:MeshInstance3D
var cloth:MeshInstance3D
var stitch:=0.
var tie:Node3D
var cotton:MeshInstance3D
var swatch:MeshInstance3D
var receipt:MeshInstance3D
var folded:MeshInstance3D
var returning:Node3D
var returning_line:=Curve3D.new()
var sections:=[]
var wound:=0.
var pulling:=false
var pull_sound:AudioStreamPlayer3D

var marks:MeshInstance3D
var houses
var wrist:Node3D
var swatch_home:Transform3D
var drift:=-1.
var next_section:=0

func reset_effects():
	drift=-1.
	if swatch:swatch.transform=swatch_home
	reset_return()

func animate_swatch(game,age:float):
	if drift<0.:
		if swatch.visible:swatch.rotation.x=.04*sin(age*2.3)
		return
	drift+=game.get_physics_process_delta_time()
	if drift>=2.2 or game.dwellings.inside!=12:
		drift=-1.
		swatch.hide()
		swatch.transform=swatch_home
		return
	var t=smoothstep(0.,1.55,drift)
	var start=houses[12].to_global(swatch_home.origin)
	var hand=game.player.model.socket_transform("right_hand").origin
	var arc=sin(PI*t)
	swatch.global_position=start.lerp(hand,t)+Vector3.UP*(.6*arc-.14*t)
	swatch.rotation=Vector3(.35*arc*sin(8.*drift),-1.3*t,.09+.6*arc)
	swatch.scale=Vector3.ONE*(1.-.48*t)*(1.-smoothstep(1.85,2.2,drift))

func reset_return():
	pulling=false
	wound=0.
	next_section=0
	for section in sections:section[0].show()
	if pull_sound:pull_sound.stop()

# The knot runs a short distance ahead, then waits if the player turns away.
func reel(game):
	returning.visible=false
	if game.stage!=3:
		if pulling:reset_return()
		return
	var pos=game.player.global_position
	var length=returning_line.get_baked_length()
	var point=returning_line.sample_baked(wound)
	if not pulling and pos.distance_to(point)<3. and not game.dwellings.inside:
		pulling=true
		returning.global_position=point
		pull_sound.play()
	if not pulling:return
	var near=returning_line.get_closest_offset(pos)
	var target=minf(near+4.2,length)
	if wound<target:
		wound=move_toward(wound,target,game.get_physics_process_delta_time()*4.6)
	while next_section<sections.size() and sections[next_section][1]<=wound:
		sections[next_section][0].hide()
		next_section+=1
	returning.visible=wound<length
	returning.global_position=returning_line.sample_baked(wound)+Vector3.UP*(.21+.04*sin(wound*4.))
	returning.rotation.y=atan2(pos.x-returning.position.x,pos.z-returning.position.z)


func pigment(m,color,energy):
	m.albedo_color=Color(color)
	m.emission_enabled=true
	m.emission=Color(color)
	m.emission_energy_multiplier=energy
	m.roughness=.78
	m.cull_mode=BaseMaterial3D.CULL_DISABLED

func rope(points:Array,radius:float,parent:Node3D,material)->MeshInstance3D:
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for i in range(1,points.size()):
		var a:Vector3=points[i-1]
		var b:Vector3=points[i]
		var axis=a.direction_to(b)
		if axis.is_zero_approx():continue
		var arm=axis.cross(Vector3.UP if absf(axis.y)<.94 else Vector3.RIGHT).normalized()*radius
		for k in 6:
			var u=arm.rotated(axis,k*TAU/6.)
			var v=arm.rotated(axis,(k+1)*TAU/6.)
			for pt in [a+u,b+u,b+v,a+u,b+v,a+v]:
				tool.set_normal((pt-a).slide(axis).normalized())
				tool.add_vertex(pt)
	var node=MeshInstance3D.new()
	node.mesh=tool.commit()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func knot(parent:Node3D,at:Vector3,scale_factor:float)->Node3D:
	var pivot=Node3D.new()
	parent.add_child(pivot)
	pivot.position=at
	pivot.scale=Vector3.ONE*scale_factor
	for s in [-1,1]:
		var loop=[]
		for j in 17:
			var a=j*TAU/16.
			loop.append(Vector3(s*.069*(1.-cos(a)),.055*sin(a)+.032*(1.-cos(a)),.02*sin(a*2)))
		rope(loop,.008,pivot,silk)
		rope([Vector3.ZERO,Vector3(s*.036,-.123,.01),Vector3(s*.074,-.22,-.024)],.008,pivot,silk)
		rope([Vector3(s*.067,-.205,-.02),Vector3(s*.074,-.22,-.024)],.012,pivot,gold)
	rope([Vector3(-.018,0,0),Vector3(.018,0,0)],.021,pivot,gold)
	return pivot

func path(points:Array,ground:bool):
	var line=[]
	var space=get_world_3d().direct_space_state
	for i in range(1,points.size()):
		var a:Vector3=points[i-1]
		var b:Vector3=points[i]
		var count=ceili(a.distance_to(b)/.13)
		for j in count:
			var pos=a.lerp(b,j/float(count))
			if ground:
				var test=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.58,pos-Vector3.UP*.85,1)
				var hit=space.intersect_ray(test)
				if hit:pos.y=hit.position.y+.024
				pos.x+=.041*sin(pos.z*2.9)
				pos.z+=.058*sin(pos.x*2.4)
			line.append(pos)
	line.append(points[-1])
	if street.is_empty():
		street.append(rope(line,STRAND_RADIUS,self,strand_material))
		return
	var span=Node3D.new()
	add_child(span)
	if street.size()==1:
		line.reverse()
		for pt in line:returning_line.add_point(pt)
		for i in range(0,line.size()-1,4):
			var last=mini(i+4,line.size()-1)
			var strand=rope(line.slice(i,last+1),STRAND_RADIUS,span,strand_material)
			sections.append([strand,returning_line.get_closest_offset(line[last])])
	else:
		# Leave a break between the two houses, with matching tied ends.
		var mid=line.size()>>1
		rope(line.slice(0,mid-8),STRAND_RADIUS,span,strand_material)
		rope(line.slice(mid+9),STRAND_RADIUS,span,strand_material)
		for pt in [line[mid-9],line[mid+9]]:
			var end=knot(span,pt,.92)
			end.rotation.x=PI*.5
	street.append(span)

func outside(id):
	var h=houses[id]
	return h.to_global(Vector3(h.entry,.235-h.rise,-h.approach_length))

func evidence(h,at,wood)->MeshInstance3D:
	var prop=MeshInstance3D.new()
	prop.mesh=wood.finish()
	h.add_child(prop)
	prop.position=at
	prop.layers|=1<<16
	return prop

func clues(id,h,base):
	var timber=preload("res://scenes/parts/joinery/timber.gd")
	var prop=timber.new()
	match id:
		9:
			# A torn bill on the floor crossed by the strand.
			prop.box(Vector3.ZERO,Vector3(.47,.008,.59),"efdca3")
			# Broken ink strokes in vertical columns, with uneven prescription lengths.
			for i in 5:
				for j in [4,3,5,3,2][i]:
					var x=.069*i-.141+.006*sin(i*7.+j)
					var z=-.202+.063*j
					prop.box(Vector3(x,.006,z),Vector3(.012,.004,.046),"49372c")
					prop.box(Vector3(x,.007,z-.012),Vector3(.038,.004,.009),"49372c")
					prop.box(Vector3(x+.007,.007,z+.009),Vector3(.026,.004,.009),"604531")
			prop.box(Vector3(-.15,.009,.165),Vector3(.065,.004,.064),"962823")
			# A red half seal broken by the lower edge, repeated on the loom.
			for i in 12:
				var angle=PI*(i+.5)/12.
				prop.box(Vector3(.06+.111*cos(angle),.009,.293-.111*sin(angle)),Vector3(.032,.004,.032),"a61912")
			prop.box(Vector3(.06,.01,.261),Vector3(.029,.005,.068),"a61912")
			receipt=evidence(h,Vector3(h.entry-.23,.209,3.04),prop)
			receipt.rotation.y=-.27
		10:
			for i in 4:
				prop.box(Vector3(i*.023-.035,.012*(i%2),0),Vector3(.041,.076,.09),"eedcbc",i*.36)
			cotton=evidence(h,base+Vector3(0,1.245,.259),prop)
		12:
			prop.box(Vector3.ZERO,Vector3(.57,.62,.016),"dfc9a0")
			for sign_x in [-1,1]:
				var center=Vector3(sign_x*.109,.01*sign_x,-.02)
				prop.box(center,Vector3(.088,.088,.008),"763d31",-.12*sign_x)
				for j in 4:
					var length=.05+sin(j*.95)*.03
					prop.box(center+Vector3(.023*j-.034,.036+length*.5,0),Vector3(.016,length,.01),"854637")
				prop.box(center+Vector3(sign_x*.054,.02,0),Vector3(.025,.061,.009),"854637",-.66*sign_x)
			swatch=evidence(h,base+Vector3(0,1.51,.056),prop)
			swatch.rotation.z=.09
			swatch_home=swatch.transform
		22:
			for i in 4:
				prop.box(Vector3(.014*i-.024,.07-.023*i,.032*i-.06),Vector3(.011,.16,.018),"673532",.05)
			marks=evidence(h,Vector3(-h.width*.5+.119,1.52,h.depth*.5+.21),prop)

func build(game):
	houses=game.dwellings.homes
	strand_material.shader=preload("res://scripts/red_silk.gdshader")
	pigment(silk,"a5151d",.22)
	pigment(gold,"e5ae54",.35)
	for id in [9,22,10,12]:
		var h=houses[id]
		var base=Vector3(h.width*.5-.76,.18,h.depth-.81)
		clues(id,h,base)
		var tip=base+{9:Vector3(-.252,1.468,-.529),22:Vector3(.19,.94,-.2),10:Vector3(0,1.25,.21),12:Vector3(.19,.94,-.2)}[id]
		var local=[tip,tip+Vector3(.02,-.09,-.04),Vector3(tip.x+.05,.24,base.z-.65),Vector3(h.entry-.18,.235,h.depth*.43),Vector3(h.entry,.235,-.12)]
		var thread=rope(local,STRAND_RADIUS,h,strand_material)
		var bow=knot(h,tip,.82)
		var outer=knot(h,Vector3(h.entry+.6,1.43,-.15),1.34)
		var stairs=rope([local[-1],Vector3(h.entry,.24-h.rise,-h.approach_length)],STRAND_RADIUS,h,strand_material)
		ends[id]=[thread,bow,outer,stairs]
		if id==22:
			needle=rope([Vector3(-.24,0,0),Vector3(.24,0,0)],.04,h,gold)
			needle.position=base+Vector3(0,1.61,.04)
			var m=preload("res://scenes/parts/joinery/timber.gd").new()
			m.box(Vector3(0,-.33,0),Vector3(.61,.66,.015),"dfc7a2")
			for side in [-1,1]:
				m.box(Vector3(.271*side,-.33,-.013),Vector3(.024,.66,.01),"8e2831")
			for i in 8:
				var a=Vector3(.092,0,0).rotated(Vector3.BACK,i*TAU/8.)
				var b=a.rotated(Vector3.BACK,TAU/8.)
				m.beam(Vector3(0,-.32,-.022)+a,Vector3(0,-.32,-.022)+b,.014,.012,"8e2831")
			cloth=MeshInstance3D.new()
			cloth.mesh=m.finish()
			h.add_child(cloth)
			cloth.position=base+Vector3(0,1.84,.071)
			folded=MeshInstance3D.new()
			folded.mesh=receipt.mesh
			cloth.add_child(folded)
			folded.rotation.x=-PI*.5
			folded.position=Vector3(0,-.33,-.031)
		if id==12:
			tie=knot(h,Vector3(-h.width*.5+.17,1.58,h.depth*.5),1.04)
		if id==10:
			ends[10].append(knot(h,Vector3(-h.width*.5+.65,1.23,h.depth-.54),.83))
	path([outside(9),Vector3(-23.33,3.44,-8.22),Vector3(-25.6,4.02,-8.55),Vector3(-28,5.1,-9),outside(22)],true)
	path([outside(22),Vector3(-28,5.1,-9),Vector3(-29.05,5.5,-3.5),Vector3(-30,6.03,1),Vector3(-26.65,5.17,3.4),Vector3(-23,3.24,6),Vector3(-21.94,3.,7.88),outside(10)],true)
	path([outside(10),Vector3(-21.94,3.,7.88),Vector3(-21.2,2.92,5.47),Vector3(-17.1,2.04,4.2),Vector3(-13,1.02,3),Vector3(-12.83,1.02,6.67),outside(12)],true)
	returning=knot(self,Vector3.ZERO,1.42)
	returning.hide()
	pull_sound=game.AUDIO.emitter(returning,"ReturningBell",Vector3.ZERO,10.,2.)
	pull_sound.stream=game.Tones.cue("bell")
	wrist=Node3D.new()
	add_child(wrist)
	knot(wrist,Vector3(0,.09,0),.86)
	rope([Vector3.ZERO,Vector3(.04,-.21,.01),Vector3(-.05,-.44,.09),Vector3(.07,-.59,.12)],.007,wrist,silk)

func display(stage:int,bits:int):
	for id in ends:
		var show_line=stage<5 and (id==9 or (id==22 and stage>=1) or (id in [10,12] and stage>=2 and stage<4))
		for item in ends[id]:item.visible=show_line
		if (id==10 and bits&1) or (id==12 and bits&2):ends[id][1].hide()
	street[0].visible=stage>=1 and stage<5
	street[1].visible=stage in [2,3]
	street[2].visible=stage==2 or (stage==3 and not pulling)
	receipt.visible=stage<4
	cotton.visible=not bits&1
	swatch.visible=drift>=0. or not bits&2
	tie.visible=stage==2 and not bits&2
	if bits&1:ends[10][-1].hide()
	cloth.visible=stage>=4
	wrist.visible=stage==5

func animate(game,age:float,working:bool):
	strand_material.set_shader_parameter("breath",sin(age*1.15))
	reel(game)
	marks.visible=game.saw and not is_instance_valid(game.echo) and not houses[22].vented
	animate_swatch(game,age)
	needle.position.x=houses[22].width*.5-.76+(.16*sin(age*6.7) if working else 0.)
	if cloth.visible:
		stitch=move_toward(stitch,1.,game.get_physics_process_delta_time()*.36)
		cloth.scale.y=maxf(.01,stitch)
	else:stitch=0.
	if wrist.visible:
		wrist.global_position=game.player.model.socket_transform("right_hand").origin
		wrist.rotation.y=game.player.model.global_rotation.y+.18*sin(age*3.)
