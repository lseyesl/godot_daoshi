extends StaticBody3D
## Local +Z climbs the stair. Origin at the centre of the front wall, floor level.
const START=1.5
const RUN=3.25
const END=START+RUN
const COUNT=16
const EDGE=1.44
var lane:float

func contact(at:Vector3,size:Vector3,angle:=0.):
	var part=CollisionShape3D.new()
	part.shape=BoxShape3D.new()
	part.shape.size=size
	part.rotation.x=angle
	part.position=at
	add_child(part)

func deck(m,x0,x1,z0,z1):
	var span=x1-x0
	var count=ceili(span/.22)
	var center=Vector3((x0+x1)*.5,2.94,(z0+z1)*.5)
	# Recess the leading collision edge under the ramp so a capsule cannot snag
	# on the vertical side of the upper deck. Keep the visible boards continuous.
	var inset=.08 if z0==END else 0.
	contact(center+Vector3.BACK*inset*.5,Vector3(span,.12,z1-z0-inset))
	for i in count:
		var at=center+Vector3.RIGHT*((i+.5)*span/count-span*.5)
		m.box(at,Vector3(span/count-.002,.12,z1-z0),["765137","614431","684734"][i%3])

func build(m,w:float,d:float):
	name="Loft"
	set_meta("module_id","floor_stairs")
	var edge=w*.5-EDGE
	lane=edge+.62
	deck(m,-w*.5,edge,0.,d)
	deck(m,edge,w*.5,0.,START)
	deck(m,edge,w*.5,END,d)
	var base=Vector3(lane,0,START)
	var climb=Vector3(0,3,RUN)
	var angle=-atan2(3.,RUN)
	# Let the capsule roll over the lip instead of catching the shared box edge.
	# A short overlap stays below the height of the top riser.
	var overlap=.035
	contact(base+climb*.5+climb.normalized()*overlap*.5-Vector3.UP.rotated(Vector3.RIGHT,angle)*.06,Vector3(1.24,.12,climb.length()+overlap),angle)
	for i in COUNT:
		var at=base+climb*((i+.5)/COUNT)
		m.box(at-Vector3.UP*.033,Vector3(1.22,.066,RUN/COUNT+.024),"86583a" if i%2 else "775039")
		m.box(at+Vector3(0,-.12,-.087),Vector3(1.18,.18,.042),"492e21")
	# Close the triangular stringer so the side collision is visible.
	for i in COUNT:
		var height=3.*(i+.5)/COUNT
		m.box(Vector3(edge,height*.5,START+RUN*(i+.5)/COUNT),Vector3(.075,height,RUN/COUNT-.002),"513628" if i%2 else "573b29")
	contact(Vector3(edge,1.52,START+RUN*.5),Vector3(.082,3.04,RUN))
	for s in [-1,1]:
		var foot=base+Vector3(.577*s,-.11,0)
		m.beam(foot,foot+climb,.089,.18,"482f21")
	var rail=Vector3(edge,.87,START)
	for i in 9:
		m.box(rail+climb*(i/8.)-Vector3.UP*.45,Vector3(.067,.96,.067),"563728")
	m.beam(rail,rail+climb,.089,.085,"925e3b")
	# Guard the opening from above, leaving the landing clear.
	contact(Vector3(edge,3.45,START+RUN*.5),Vector3(.08,.9,RUN))
	contact(Vector3(lane,3.45,START),Vector3(1.25,.9,.08))
	for i in 13:
		m.box(Vector3(edge,3.43,START+RUN*i/12.),Vector3(.06,.92,.06),"543124")
	for i in 5:
		m.box(Vector3(edge+.25*(i+1),3.43,START),Vector3(.06,.92,.06),"543124")
	for y in [3.18,3.88]:
		m.box(Vector3(edge,y,START+RUN*.5),Vector3(.09,.082,RUN+.07),"895732")
		m.box(Vector3(lane,y,START),Vector3(1.24,.082,.09),"895732")

# Place furniture on the wall opposite the stair, clear of the landing.
static func has_bed(lot:int)->bool:
	return lot in [1,2,9,13,14,21,26,29,38,44,45]

func furnish(m,wall:float,lot:int):
	var bed=has_bed(lot)
	var center=Vector3(wall+.78,3.,2.58 if lot%3 else 3.28)
	var fabric=["4e5953","695042","424e53"][lot%3]
	if bed:
		contact(center+Vector3.UP*.255,Vector3(1.04,.51,2.04))
		for sx in [-1,1]:
			for sz in [-1,1]:
				m.box(center+Vector3(sx*.466,.26,sz*.954),Vector3(.09,.52,.09),"4f3022")
		m.box(center+Vector3.UP*.38,Vector3(1.05,.17,2.04),"714731")
		m.box(center+Vector3.UP*.51,Vector3(1.,.094,1.99),"988565")
		m.box(center+Vector3(0,.635,-.76),Vector3(.62,.15,.255),"b09a73")
		m.box(center+Vector3(0,.618,.34),Vector3(1.014,.139,1.29),fabric)
		for z in [-.23,-.18,.86]:
			m.box(center+Vector3(0,.691,z),Vector3(1.015,.012,.025),"938460")
		m.box(center+Vector3(0,.63,-.997),Vector3(1.05,.42,.074),"553526")
	else:
		for s in [-1,1]:
			var at=center+Vector3(-.1,0,s*.62)
			var h=.55 if s<0 else .79
			contact(at+Vector3.UP*h*.5,Vector3(.8,h,1.12))
			m.box(at+Vector3.UP*h*.5,Vector3(.77,h,1.08),"765034")
			m.box(at+Vector3.UP*(h-.06),Vector3(.81,.123,1.12),"93653e")
			for z in [-.36,.36]:
				m.box(at+Vector3(0,h*.5,z),Vector3(.822,h+.01,.063),"41392f")
			m.box(at+Vector3(.413,h-.15,0),Vector3(.027,.153,.112),"ad8551")
