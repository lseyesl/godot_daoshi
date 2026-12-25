extends "res://addons/procedural_trees/detailed_tree.gd"
## Town foliage. Each brush is folded along its rib and rooted to a woody
## joint in model space. Neither eye nor the shadow camera rotates a leaf.
const ATLAS=preload("town_brush.png")
const PALETTE=["365047","687647","839659","dab05c"]

func mark(part:Part):
	surface.set_uv(Vector2.ZERO)
	super.mark(part)

func buttress(start:Vector3,dir:Vector3,length:float,width:float,tint:Color,turn:float):
	var factor=1. if landmark or species==Species.LOCUST else .82
	super.buttress(start,dir,length*factor,width*factor,tint.lerp(Color("504039"),.48),turn)

# A single calligraphic gesture defines each trunk. Long and short boughs
# alternate around the bends, with gaps left between the three main tiers.
# Preserve attachment points when rounding the trunk and main forks.
func sweep_wood(guide:Array[Vector3],radii:Array[float],sides:int,main:=false):
	var path:Array[Vector3]=[]
	var widths:Array[float]=[]
	for i in guide.size()-1:
		var a=guide[i]
		var b=guide[i+1]
		var prev=guide[maxi(0,i-1)]
		var next=guide[mini(guide.size()-1,i+2)]
		path.append(a)
		path.append(a.cubic_interpolate(b,prev,next,.5))
		widths.append(radii[i])
		widths.append(lerpf(radii[i],radii[i+1],.52))
	path.append(guide[-1])
	widths.append(radii[-1])
	bent_wood(path,widths,bark,sides,main,main)

func grow():
	if simple or species==Species.LOCUST:
		super.grow()
		return
	facing=shape.randf()*TAU
	var side=radial(facing)
	var across=side.cross(Vector3.UP)
	var tall=shape.randf_range(.89,1.08)
	var sweep=shape.randf_range(.85,1.14)
	var pine=species==Species.PINE
	var fan=species==Species.GINKGO
	var profile=[0.,-.26,-.22,.23,1.13,1.35,.89,-.22,-.49,-.21,.53,.8]
	if fan:profile=[0.,.16,.14,-.08,-.45,-.56,-.33,.19,.43,.38,.17,-.19]
	if species==Species.WILLOW:profile=[0.,-.08,.17,.7,1.44,1.86,1.91,1.74,1.21,.6,.46,.82]
	var path:Array[Vector3]=[]
	var widths:Array[float]=[]
	bark=Color("403331").lerp(bark,.18)
	for i in profile.size():
		var t=i/11.
		var p=side*profile[i]*sweep+across*.32*sin(t*8.)
		path.append(p+Vector3.UP*tall*(-.31+6.2*t))
		widths.append((.335 if pine else .29)*pow(1.08-t,1.14)+.026)
	for i in 6:
		buttress(path[2]*.39,radial(facing+i*TAU/6),shape.randf_range(.96,1.47),.24,bark,sin(i*2.6))
	sweep_wood(path,widths,12,true)
	for i in range(4,11):
		var t=(i-4.)/6.
		var angle=facing+[PI+.1,.08,1.73,3.87,2.8,-.2,1.6][i-4]+shape.randf_range(-.23,.23)
		var dir=radial(angle)
		var reach=[3.36,1.6,1.83,1.82,1.53,1.21,.94][i-4]*sweep
		if not pine:reach=(2.34-1.34*t)*sweep
		var joint=path[i]
		var lift=.22 if pine else (.62 if fan else .51)
		var wrist=joint+dir*reach*.48+Vector3.UP*lift
		var elbow=joint+dir*reach*.72+across*.18+Vector3.UP*(lift-.16)
		var tip=elbow+dir*reach*.28+Vector3.UP*(.35+.28*t)
		var r=.16-.09*t
		sweep_wood([joint,joint.lerp(wrist,.52)-Vector3.UP*.14,wrist,elbow,tip],[r,r*.85,r*.62,r*.36,.025],7)
		var size=shape.randf_range(1.04,1.34)*(1.-.16*t)
		if fan:size*=1.19
		for k in [-1,1]:
			var base=elbow.lerp(tip,.48) if k==1 else wrist
			var shoot=dir.rotated(Vector3.UP,k*.95)
			var knot=base+shoot*size*.32+Vector3.UP*.19
			var bud=knot+shoot*size*.22+Vector3.UP*.18
			bent_wood([base,knot,bud],[r*.26,r*.16,.009],bark,5)
			for j in 4:
				var slip=shoot.rotated(Vector3.UP,(j-1.5)*1.14)
				brush(bud,slip*.44+Vector3.UP*.13,slip.cross(Vector3.UP)*.41,Vector3.UP*.12,leaf)
		_pad(tip,size,leaf)
		if species==Species.WILLOW:_curtain(tip,size,dir)
		var twig=dir.rotated(Vector3.UP,1.18)
		var end=wrist+twig*(1.19-.44*t)+Vector3.UP*.56
		bent_wood([wrist,wrist.lerp(end,.64)-Vector3.UP*.16,end],[r*.58,r*.34,.021],bark,5)
		_pad(end,size*.71,leaf)
		if species==Species.WILLOW:_curtain(end,size*.72,twig)
	_pad(path[-1],1.26,leaf)

func brush(root:Vector3,axis:Vector3,across:Vector3,bow:Vector3,tint:Color):
	var row=Species.LOCUST if landmark else species
	if species==Species.WILLOW and axis.y>-.29: row=Species.LOCUST
	var tile=Vector2(detail.randi_range(0,3),row)
	var mid=root+axis*.55+bow
	surface.set_color(tint)
	for half in 2:
		var start=root if half==0 else mid
		var end=mid if half==0 else root+axis
		for v in [Vector2.ZERO,Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
			var t=(half+v.y)*.5
			surface.set_uv((tile+Vector2(v.x,t))*.25)
			surface.set_uv2(Vector2(4.,.45+.4*t))
			surface.add_vertex(start.lerp(end,v.y)+across*(v.x-.5))

# Crown interiors carry the wash. Individual sprays break the contour.
func _pad(p:Vector3,size:float,tone:Color):
	var row=Species.LOCUST if landmark else species
	var phase=detail.randf()*TAU
	var tint=Color(PALETTE[row]).lerp(tone,.21)
	var depth=[.25,.44,.46,.55][row]
	var reach=size*(1.12 if row==Species.PINE else 1.)
	var groups=2 if landmark or row==Species.WILLOW else 3
	for i in groups:
		var d=radial(phase+i*GOLDEN_ANGLE)
		var radius=reach*(.64 if i==0 else detail.randf_range(.32,.45))
		var center=p+Vector3.UP*radius*.14
		if i>0:center+=d*reach*.43+Vector3.UP*size*detail.randf_range(-.14,.25)
		wash(center,radius,depth,phase+i,tint,7 if landmark else 10)
	var count=10 if landmark else (21 if row==Species.WILLOW else 30)
	for i in count:
		var d=radial(phase+i*GOLDEN_ANGLE)
		var upper=detail.randf_range(0.,1.)
		var lift=lerpf(-.32,depth*1.53,upper)
		var root=p+d*reach*detail.randf_range(.19,.36)+Vector3.UP*reach*depth*(upper-.46)
		var axis=(d*(1.-upper*.53)+Vector3.UP*lift)*reach*detail.randf_range(.62,.99)
		var tangent=d.cross(Vector3.UP).rotated(axis.normalized(),detail.randf_range(-1.,1.))
		brush(root,axis,tangent*size*.77,Vector3.UP*size*.145,shade(tint,.73+.47*upper))

func wash(p:Vector3,r:float,depth:float,phase:float,tint:Color,n:int):
	surface.set_color(tint)
	var skirt=[]
	var shoulder=[]
	for i in n:
		var angle=i*TAU/n+phase
		var d=radial(angle)*r*detail.randf_range(.85,1.18)
		d.z*=.86
		var edge=p+d+Vector3.UP*r*depth*detail.randf_range(-.36,.23)
		skirt.append(edge)
		shoulder.append(p.lerp(edge,.68)+Vector3.UP*r*depth*detail.randf_range(.45,.96))
	var top=p+Vector3.UP*r*depth
	var bottom=p-Vector3.UP*r*depth*.51
	for i in n:
		var j=(i+1)%n
		var points=[bottom,skirt[j],skirt[i],skirt[i],skirt[j],shoulder[i],shoulder[i],skirt[j],shoulder[j],shoulder[i],shoulder[j],top]
		var levels=[.0,.27,.27,.27,.27,.76,.76,.27,.76,.76,.76,1.]
		for k in 12:
			surface.set_uv2(Vector2(5.,.6))
			surface.set_uv(Vector2(levels[k],phase/12.))
			surface.add_vertex(points[k])

func _curtain(p:Vector3,size:float,dir:Vector3):
	for k in 7:
		var out=dir.rotated(Vector3.UP,k*GOLDEN_ANGLE)
		var drop=minf(p.y-.38,detail.randf_range(2.85,4.92))*(.73+.24*out.dot(dir))
		var drift=out.cross(Vector3.UP)
		var sweep=detail.randf_range(-.35,.35)
		var thickness=detail.randf_range(.76,1.14)
		var start=p
		var count=clampi(ceili(drop/.73),2,5)
		for j in count:
			var t=(j+1.)/count
			var end=p+out*size*(1.-exp(-t*7.))+drift*(sweep*t+.09*sin(t*5.+k))+Vector3.RIGHT*.17*t*t-Vector3.UP*drop*t
			var across=drift.rotated(Vector3.UP,j*.63+k)*(.58-.31*t)*thickness
			brush(start,(end-start)*1.24,across,out*.05,shade(Color(PALETTE[2]),.84+.2*t))
			start=end

# Seven branch tips, three folded sprays each. The shared ridge mesh
# stays below 150 triangles and does not need a canopy bake.
func _crown_faces(p:Vector3,high:Vector3,low:Vector3,rim:Array[Vector3],tint:Color):
	if not simple:
		super._crown_faces(p,high,low,rim,tint)
		return
	var size=p.distance_to(rim[0])
	var angle=detail.randf()*TAU
	for i in 3:
		var d=radial(angle+i*TAU/3.)
		var axis=d*size*1.55+Vector3.UP*(high.y-p.y)*.62
		var wing=d.cross(Vector3.UP).rotated(d,.32*(i-1))
		brush(p-d*size*.29,axis,wing*size*1.86,Vector3.UP*size*.28,tint)
