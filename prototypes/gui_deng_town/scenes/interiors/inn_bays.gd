extends RefCounted
## In the existing stair's frame +Z runs along the corridor, +X into the west wing.
const POST="4e3025"
const WOOD="815634"
const LINEN=["596860","854f3c","4b5867"]

static func build(stair,m):
	var kit=preload("furniture_kit.gd").new(m,"meal",1)
	var crockery=preload("keepsakes.gd").new()
	crockery.m=m
	var solid=func(at,size,tint):
		m.box(at,size,tint)
		stair.contact(at,size)
	for i in 3:
		var z=1.5+3*i
		# Open screens on both sides of a 1.16 m threshold.
		for side in [-1,1]:
			var p=Vector3(-1.5,4.4,z+side*1.04)
			solid.call(p,Vector3(.085,2.8,.92),"a78f69")
			for edge in [-.42,.42]:m.box(p+Vector3(0,0,edge),Vector3(.12,2.84,.075),POST)
			for y in [-1.12,-.65,.74,1.14]:m.box(p+Vector3(0,y,0),Vector3(.113,.07,.92),WOOD)
			for j in 4:m.box(p+Vector3(.05,.04,(j-1.5)*.17),Vector3(.017,1.35,.023),POST)
		m.box(Vector3(-1.5,5.51,z),Vector3(.12,.61,1.16),POST)
		for mark in i+1:
			m.box(Vector3(-1.427,5.4+mark*.084,z),Vector3(.03,.033,.32),"d8b370")
		if i:
			solid.call(Vector3(-2.94,4.4,z-1.5),Vector3(2.8,2.8,.09),"96795a")
		var bed=Vector3(-3.58,3,z)
		solid.call(bed+Vector3.UP*.24,Vector3(1.06,.48,2.06),POST)
		m.box(bed+Vector3.UP*.49,Vector3(1.08,.12,2.08),"bdab83")
		m.box(bed+Vector3(0,.61,-.7),Vector3(.72,.16,.32),"e0cd9d")
		m.box(bed+Vector3(0,.61,.33),Vector3(1.09,.15,1.32),LINEN[i])
		for line in [-.23,-.16,.84]:m.box(bed+Vector3(0,.694,line),Vector3(1.1,.016,.032),"c9ab6c")
		var stand=Vector3(-2.33,3.,z+1.04)
		stair.contact(stand+Vector3.UP*.36,Vector3(.78,.72,.48))
		kit.support(stand,.78,.48,.72,"双屉书案")
		kit.oil(stand+Vector3(.2,.72,0))
		# Timber wainscot, a comb of vertical battens and a mortised headboard.
		for side in [-1,1]:
			m.box(Vector3(-2.96,3.5,z+side*1.43),Vector3(2.75,.96,.04),WOOD)
			for y in [3.1,3.98,5.53]:
				m.box(Vector3(-2.96,y,z+side*1.39),Vector3(2.8,.066,.06),POST)
			for j in 6:
				m.box(Vector3(-1.76-j*.46,4.74,z+side*1.42),Vector3(.047,1.49,.069),POST)
			m.box(bed+Vector3(.48*side,.58,.995),Vector3(.073,1.17,.073),POST)
		m.box(bed+Vector3(0,.9,.997),Vector3(1.03,.51,.042),WOOD)
		m.box(bed+Vector3(0,1.17,.997),Vector3(1.09,.074,.085),POST)
	# A covered dining gallery opens off the existing side door. Keep the
	# north end open to the lantern and leave a through aisle next to the wall.
	solid.call(Vector3(3,-.1,2.92),Vector3(3,.2,5.84),"615044")
	for i in 15:m.box(Vector3(1.6+i*.2,.005,2.92),Vector3(.196,.016,5.84),WOOD if i%3 else "705033")
	for x in [1.64,4.36]:
		for z in [.12,2.9,5.7]:
			m.box(Vector3(x,1.27,z),Vector3(.15,2.54,.15),POST)
			stair.contact(Vector3(x,1.27,z),Vector3(.15,2.54,.15))
		m.box(Vector3(x,2.47,2.9),Vector3(.18,.16,5.94),POST)
	for i in 26:
		m.box(Vector3(3.11,2.72,.11+i*.227),Vector3(3.36,.13,.225),"3f4446" if i%3 else "494d4a",-.16)
		m.box(Vector3(3.11,2.8,.11+i*.227),Vector3(3.36,.055,.056),"565952",-.16)
	for z in [1.52,4.23]:
		solid.call(Vector3(4.36,.4,z),Vector3(.09,.8,2.58),POST)
		m.box(Vector3(4.36,.83,z),Vector3(.17,.09,2.65),WOOD)
		var center=Vector3(3.42,0,z)
		stair.contact(center+Vector3.UP*.4,Vector3(1.2,.8,.8))
		kit.support(center,1.2,.8,.8,"穿枨板桌")
		for side in [-1,1]:
			var setting=center+Vector3(side*.14,.8,side*.22)
			crockery.bowl(setting)
			for dx in [.19,.22]:
				m.box(setting+Vector3(dx*side,.009,0),Vector3(.012,.017,.255),"b08753")
			var bench=center+Vector3(0,0,side*.72)
			stair.contact(bench+Vector3.UP*.23,Vector3(1.09,.46,.27))
			m.box(bench+Vector3.UP*.425,Vector3(1.09,.07,.27),WOOD)
			for x in [-.41,.41]:
				m.box(bench+Vector3(x,.2,0),Vector3(.068,.41,.235),POST)
			m.box(bench+Vector3.UP*.14,Vector3(.93,.07,.056),POST)
