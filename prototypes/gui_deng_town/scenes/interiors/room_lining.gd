@tool
extends RefCounted
## The lining occupies the interior face only. Never alter shared facade variants.
const SAMPLES=preload("daily_life.gd").SAMPLES
const Timber=preload("../parts/joinery/timber.gd")
const Paint=preload("res://addons/art_style/painted.gd")
const WOOD=1
const PLASTER=2
const FLOOR=3
const BRASS=4
const PAPER=5
var history:String
var grade:int
var rail:String
var panel:String
var material=ShaderMaterial.new()
var frame=Transform3D.IDENTITY
var m

static func supports(lot:int)->bool:
	return lot in preload("res://scenes/interiors/residents.gd").LOTS

func _init(index:int):
	grade=index
	rail=["584539","66381f","411d1a"][grade]
	panel=["7b6045","935936","692e22"][grade]
	material.shader=preload("room_finish.gdshader")
	material.set_shader_parameter("grade",float(grade))
	material.set_shader_parameter("wood",Paint.PAINT.wood)
	material.set_shader_parameter("lime",Paint.PAINT.plaster)

func block(x,y,z,w,h,d,color,finish:=WOOD):
	m.st.set_uv(Vector2(finish,x*.71+z*.15 if finish==FLOOR else 0.))
	m.box(frame*Vector3(x,y,z),(frame.basis*Vector3(w,h,d)).abs(),color)

func build(room,home,mesh):
	m=mesh
	history=SAMPLES.get(home.lot,["",""])[1]
	# History follows the occupant's habits, independently of the price of the wood.
	material.set_shader_parameter("history",{"mend":1,"supper":2,"ledger":3}.get(history,0))
	material.set_shader_parameter("half_width",home.width*.5)
	material.set_shader_parameter("depth",home.depth)
	flooring(-home.width*.5,home.width*.5,0.,home.depth,.183)
	if home.loft:
		var edge=home.width*.5-home.loft.EDGE
		var y=home.loft.position.y+3.003
		flooring(-home.width*.5,edge,0.,home.depth,y)
		flooring(edge,home.width*.5,0.,home.loft.START,y)
		flooring(edge,home.width*.5,home.loft.END,home.depth,y)
	for face in home.get_meta("room_faces"):
		frame=face[0].scaled_local(Vector3(1,1,.65))
		wall(face[1],face[2],face[3])
	m.st.set_uv(Vector2.ZERO)
	frame=Transform3D.IDENTITY.scaled_local(Vector3(preload("../parts/joinery/door.gd").STRETCH,1,.56))
	for i in 2:
		m=Timber.new()
		leaf(1 if i==0 else -1)
		attach(room,home.wings[i])
	if home.sash:
		frame=Transform3D.IDENTITY.scaled_local(Vector3(1,1,.56))
		m=Timber.new()
		lattice(0.,-1.26)
		attach(room,home.sash)

func attach(room,pivot):
	var geometry=m.finish()
	room.finish_material=material
	room.skins.append(geometry)
	room.fit_skin(pivot,geometry)

func flooring(left,right,start,end,y):
	var palette=[["76583e","66503c","886b4a","634b39"],["855437","7d4b2e","885635","754628"],["482723","522a21","593126","502920"]][grade]
	var n=ceili((right-left)/[.326,.227,.171][grade])
	var width=(right-left)/n
	for j in n:
		var x=left+width*(j+.5)
		var a=start
		var k=0
		while a<end-.001:
			var b=minf(end,a+([2.31,1.78,1.21][grade] if k else .62+.39*((3*j+1)%4)))
			if end-b<.25:b=end
			var replacement=history=="mend" and y>3. and left<0 and j==5 and k==0
			var stain="b38b56" if replacement else palette[(j*7+k*3)%4]
			block(x,y-.006,(a+b)*.5,width-.003,.012,b-a-.004,stain,FLOOR)
			if replacement:
				for z in [a+.31,b-.069]:
					for s in [-1,1]:block(x+s*.087,y+.001,z,.018,.003,.018,"392f26")
				block(x,y+.001,b-.176,width*.94,.002,.035,"865b32")
			if grade==0 and j%3==1:
				for side in [-1,1]:block(x+side*.095,y+.001,a+.069,.018,.003,.018,"392f26")
			a=b
			k+=1
	if grade==2 and right-left>2.:
		for s in [-1,1]:
			for inset in [.33,.378]:
				block((right+left)*.5+s*((right-left)*.5-inset),y+.001,(end+start)*.5,.012,.002,end-start-.66,"ad7940")

func fill(a,b,lo,hi):
	if b-a<.001:return
	block((a+b)*.5,(lo+hi)*.5,.194,b-a,hi-lo,.014,["98856d","af9e82","cbbb98"][grade],PLASTER)

func wall(span,bays,moving):
	var edge=-span*.5
	for bay in bays:
		var x=bay[0]
		var door=bay[1]
		var w=bay[2]
		var bottom=.12 if door else .92
		fill(edge,x-w*.5,.13,2.91)
		fill(x-w*.5,x+w*.5,bottom+bay[3],2.91)
		if not door:fill(x-w*.5,x+w*.5,.13,bottom)
		edge=x+w*.5
		for s in [-1,1]:
			block(x+s*(w*.5+.026),1.24 if door else 1.55,.21,.083,2.24 if door else 1.37,.085,rail)
		block(x,bottom+bay[3],.226,w+.252,.103,.112,rail)
		if door:
			block(x,2.49,.225,w+.15,.173,.071,panel)
			if grade==2:
				for j in 7:block(x+(j-3)*.176,2.49,.268,.081,.081,.015,"c09859",BRASS)
		else:
			block(x,.923,.249,w+.207,.089,.173,panel)
			if not moving:lattice(x,bottom)
	fill(edge,span*.5,.13,2.91)
	block(0,2.81,.234,span,.295,.112,rail)
	block(0,2.956,.213,span,.093,.041,rail)
	if grade==2:
		for y in [2.612,2.78]:block(0,y,.25,span,.024,.077,"b78a52",BRASS)
		for j in floori(span/.235):
			block((j+.5)*.235-span*.5,2.681,.294,.117,.024,.014,"a37241")
	var a=-span*.5+.19
	for bay in bays:
		if bay[1]:
			baseboard(a,bay[0]-bay[2]*.5)
			a=bay[0]+bay[2]*.5
	baseboard(a,span*.5-.19)

func baseboard(a,b):
	if b-a<.12:return
	var c=(a+b)*.5
	var h=[.29,.65,.838][grade]
	block(c,(h+.17)*.5,.215,b-a,h-.17,.024,rail)
	block(c,h,.242,b-a,.055,.075,panel)
	var n=ceili((b-a)/[.72,.248,.634][grade])
	var w=(b-a)/n
	for i in n:
		var x=a+w*(i+.5)
		if grade==0:
			block(x,.226,.234,w-.014,.094,.019,"6d5843" if i%3 else "47392d")
		elif grade==1:
			block(x,.408,.232,w-.009,.409,.022,"875437" if i%3 else "78452c")
		else:
			block(x,.504,.235,w-.065,.478,.026,panel)
			for s in [-1,1]:
				block(x,.504+s*.197,.253,w-.135,.014,.011,"bb8851")
				block(x+s*(w*.5-.071),.504,.253,.012,.406,.011,"bb8851")
	if grade==0 and b-a>1. and frame.origin.y<1.:
		# Exposed timber laths caught in a patch of lost plaster.
		for j in 5:
			block(a+.54+.027*sin(j),.341+.053*j,.204,.591-.091*j,.037,.013,"7c6246" if j%2 else "865b38")

func lattice(x,bottom):
	var y=bottom+.63
	if grade==0:
		# Mended paper, short battens. Keep the torn opening readable.
		block(x-.284,y+.168,.112,.201,.176,.012,"ba9f74",PAPER)
		block(x+.21,y-.186,.113,.143,.122,.011,"967d5a",PAPER)
		for side in [-1,1]:block(x+side*.536,y,.167,.043,1.14,.027,"796043")
		return
	for s in [-1,1]:
		block(x+s*.274,y,.17,.032,1.1,.034,rail)
		block(x,y+s*.34,.173,1.09,.037,.036,rail)
		if grade==2:
			for side in [-1,1]:
				var cx=x+s*.273
				var cy=y+side*.17
				for k in [-1,1]:
					block(cx+k*.115,cy,.185,.022,.202,.024,panel)
					block(cx,cy+k*.101,.185,.247,.022,.024,panel)
			for j in 9:block(x+(j-4)*.117,y+s*.443,.17,.019,.192,.038,rail)

func leaf(s):
	var x=s*.307
	for j in 4:
		block(x+(j-1.5)*.141,1.14,.082,.138,2.026,.017,panel if j%2 else rail)
	for y in [.38,1.81]:
		block(x,y,.124,.578,.087,.047,rail)
	if grade==0:
		for y in [.38,1.81]:
			for signum in [-1,1]:block(x+signum*.219,y,.151,.03,.03,.012,"342e27")
	else:
		for y in [.712,1.415]:
			block(x,y,.102,.461,.593,.024,panel)
			for a in [-1,1]:
				block(x+a*.213,y,.124,.024,.565,.029,rail)
				block(x,y+a*.271,.124,.435,.022,.029,rail)
				if grade==2:
					block(x,y+a*.226,.118,.346,.012,.008,"c29452",BRASS)
					block(x+a*.167,y,.118,.012,.451,.008,"c29452",BRASS)
	if history=="mend" and s==1:
		# One split lower plank was splinted with a short offcut.
		block(x,.683,.107,.519,.142,.034,"967047")
		for dx in [-.21,.207]:block(x+dx,.684,.13,.025,.023,.016,"463a30")
	var latch= x+s*.183
	block(latch,1.074,.137,.112,.159,.026,"b4894c" if grade==2 else "463732",BRASS)
	block(latch,1.062,.169,.028,.106,.05,"b19a65" if grade else "5b4537",BRASS)
