@tool
extends RefCounted
## Build in the same surface as the room. Positive Z points towards the rear wall.
const Cloth=preload("res://scenes/parts/joinery/frontage.gd")
const WOOD="593323"
const EDGE="92603a"
const INK="352527"
const GOLD="d5a14f"
const RED="9a3627"
const PAPER="ebcea0"
var origin:Vector3
var m
var kind:String
var tint:String

func box(x,y,z,w,h,d,c,a=0.):
	m.box(origin+Vector3(x,y,z),Vector3(w,h,d),c,a)

func drum(y:float,r:float,h:float,c:String):
	for j in 12:
		var v:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/12.)*r
		var u:=v.rotated(Vector3.UP,TAU/12.)
		var a=origin+Vector3.UP*y
		var b=a+Vector3.UP*h
		m.quad(a+v,b+v,b+u,a+u,c)
		m.quad(b,b+u,b+v,b,c)

func bowl(pos):
	var rings=[Vector2(.061,0),Vector2(.068,.028),Vector2(.116,.105),Vector2(.102,.105),Vector2(.05,.035)]
	for j in 12:
		var v=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/12.)
		var u=Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+1)/12.)
		for k in 4:
			var a=pos+Vector3.UP*rings[k].y
			var b=pos+Vector3.UP*rings[k+1].y
			m.quad(a+v*rings[k].x,b+v*rings[k+1].x,b+u*rings[k+1].x,a+u*rings[k].x,"53767a" if k==2 else "e7d6ae")
		var center=pos+Vector3.UP*.035
		m.quad(center,center+u*.05,center+v*.05,center,"997d58")

func frame(height):
	for s in [-1,1]:
		box(s*.36,height*.5,.29,.064,height,.07,WOOD)
		box(s*.36,height-.13,.285,.08,.04,.084,GOLD)
	box(0,height,.29,.88,.064,.08,EDGE)

func furnish(mesh,h,props,type,base_y:=.18,anchor:=Vector3.INF,furniture=null):
	m=mesh
	kind=type
	origin=anchor if anchor.is_finite() else Vector3(h.width*.5-.76,base_y,h.depth-.81)
	tint=["335358","8e412d","354565","886333"][h.lot%4]
	var table=.48 if kind in ["meal","cradle","mill"] else .76
	if furniture:furniture.support(origin,.83,.82,table,furniture.stand)
	else:
		for s in [-1,1]:
			for k in [-1,1]:
				box(s*.32,table*.5,k*.32,.077,table,.077,WOOD)
			box(0,table-.13,s*.32,.68,.135,.052,RED if kind=="shrine" else WOOD)
		box(0,table-.04,0,.83,.08,.82,EDGE)
	box(.1,.009,-.48,.95,.016,1.37,tint)
	for s in [-1,1]:
		box(.1,.019,-.48+s*.58,.95,.006,.033,"b49161")
	# v01 predates the tea shop. Lot 26 has the same meal, dye and grade.
	# A catalog override of the trade must keep using the live recipe.
	if m.has_method("insert_part"):
		var lot=26 if h.lot==50 and kind=="meal" else h.lot
		if m.insert_part("lot_%02d_%s"%[lot,kind],origin):return
	match kind:
		"meal":
			for s in [-1,1]:
				var a=.18*s
				box(0,.49,a,.55,.018,.24,"533028")
				bowl(origin+Vector3(.06,.5,a))
				for x in [-.18,-.14]:box(x,.52,a,.013,.014,.26,EDGE,.0)
			frame(1.9)
			Cloth.rag(m,origin+Vector3(0,1.87,.29),.63,.87,false)
		"mill":
			for row in 2:
				drum(.48+.19*row,.38,.18,"777064" if row else "514f4b")
			drum(.85,.087,.014,INK)
			for j in 12:
				var v=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/12.)*.23
				m.beam(origin+v*.48+Vector3.UP*.866,origin+v*1.5+Vector3.UP*.866,.023,.008,"514e46")
			box(-.27,1.02,.04,.056,.36,.055,EDGE)
			box(.16,.882,.09,.13,.012,.25,PAPER)
		"cradle":
			for s in [-1,1]:
				box(0,.68,s*.32,.76,.4,.052,EDGE)
				box(s*.36,.83,0,.045,.06,.72,EDGE)
				for j in 6:box(s*.36,.66,.1*j-.25,.025,.33,.025,WOOD)
			box(0,.58,0,.63,.19,.59,tint)
			box(0,.72,.19,.41,.11,.16,PAPER)
			box(.06,.691,-.08,.37,.06,.31,"bb8759")
			box(.06,.73,-.08,.045,.021,.32,RED)
			frame(1.83)
			box(0,1.6,.27,.012,.44,.013,RED)
			box(0,1.33,.27,.09,.1,.09,GOLD)
		"herbs":
			box(0,1.29,.12,.8,1.09,.49,INK)
			for j in 5:
				for k in 3:
					var z=-.14 if j*3+k!=h.lot%15 else -.3
					var x=.252*(k-1)
					var y=.88+.208*j
					box(x,y,z,.232,.19,.33,WOOD if (j+k)%2 else EDGE)
					box(x,y+.042,z-.17,.096,.052,.012,PAPER)
					box(x,y-.036,z-.19,.06,.036,.046,GOLD)
			box(0,1.86,.12,.86,.064,.55,EDGE)
			for j in 3:props.jar(origin+Vector3(.23*(j-1),1.9,.13),.64+.15*(j%2),tint)
		"shrine","mortuary":
			frame(2.14)
			var mourning=kind=="mortuary"
			Cloth.rag(m,origin+Vector3(0,2.12,.29),.68,1.36,mourning)
			for j in 3:
				var x=(j-1)*.207
				var height=.58 if j!=1 else .82
				box(x,.82,.04,.204,.11,.23,WOOD)
				box(x,.87+height*.5,.04,.158,height,.092,INK)
				box(x,.87+height*.5,-.014,.061,height*.75,.016,PAPER if mourning else GOLD)
				for k in 4:box(x,1.04+.069*k,-.027,.028,.033,.01,INK)
			for s in [-1,1]:
				box(s*.32,.94,-.28,.053,.36,.053,PAPER if mourning else RED)
				box(s*.32,1.14,-.28,.016,.055,.016,INK)
			props.jar(origin+Vector3(0,.76,-.23),.72,"756344")
		"silk","dye","net":
			frame(2.03)
			box(0,.94,.15,.8,.065,.075,EDGE)
			if kind=="dye":
				for j in 3:
					Cloth.rag(m,origin+Vector3(.23*(j-1),2.01,.26),.23,1.03+.15*(j%2),j!=1)
				props.jar(origin+Vector3(0,.76,-.17),1.24,"364857")
			elif kind=="silk":
				for j in 22:
					box(j*.029-.3,1.48,.19,.014,1.07,.015,RED if j%4 else GOLD)
				for j in 6:box(0,1.04+j*.05,.15,.65,.03,.044,tint)
				box(.04,1.49,.15,.31,.05,.046,EDGE,.29)
				for j in 3:
					var x=(j-1)*.19
					box(x,.94,-.12,.05,.34,.052,EDGE)
					box(x,.94,-.12,.127,.17,.13,[PAPER,tint,RED][j])
			else:
				for j in 7:
					for s in [-1,1]:
						var length=.14*(7-j)
						box(s*j*.049,1.48+j*.069,.21,.014,length,.018,"bea16e",s*.61)
				for j in 5:box((j-2)*.15,1.92,.17,.09,.13,.082,"c37a39",.19)
				props.jar(origin+Vector3(0,.76,-.14),.88,"395354")
		"paper","stage","watch":
			frame(2.09)
			if kind=="watch":
				for j in 5:
					var x=(j-2)*.14
					box(x,1.86,.26,.014,.41,.014,RED)
					box(x,1.42,.26,.116,.61,.049,EDGE if j<4 else INK)
					for k in j+1:box(x,1.58-.065*k,.23,.061,.022,.015,GOLD)
				box(0,.81,-.11,.63,.085,.12,WOOD)
				box(-.15,.89,-.07,.41,.056,.054,RED,.14)
			elif kind=="stage":
				for s in [-1,1]:Cloth.rag(m,origin+Vector3(s*.29,2.07,.29),.19,1.38,false)
				box(0,1.14,0,.073,.75,.08,WOOD)
				box(0,1.53,0,.43,.46,.15,PAPER)
				box(0,1.3,0,.29,.17,.14,PAPER)
				for s in [-1,1]:
					box(s*.167,1.72,0,.14,.24,.18,RED,s*.53)
					box(s*.112,1.56,-.082,.18,.1,.043,INK,s*.41)
					box(s*.112,1.54,-.11,.06,.03,.018,GOLD,s*.41)
					box(s*.127,1.42,-.083,.062,.16,.03,RED,-s*.44)
				box(0,1.32,-.08,.094,.044,.021,RED)
			else:
				box(0,1.88,.29,.023,.41,.031,RED)
				box(0,1.44,.11,.43,.54,.4,"e3bd83")
				for y in [1.14,1.74]:box(0,y,.11,.51,.067,.47,INK)
				for s in [-1,1]:
					box(s*.215,1.44,-.1,.039,.57,.047,WOOD)
					box(s*.22,1.44,.31,.039,.57,.045,WOOD)
				box(0,1.44,-.11,.18,.18,.026,RED,PI/4)
				box(0,.935,.11,.045,.33,.041,RED)
				box(.05,.775,-.2,.24,.016,.29,PAPER)
