@tool
extends RefCounted
## Permanent household marks. X across the room, +Z towards the rear.
var m

func dress(plan,home,profile:String):
	m=plan.mesh
	match profile:
		"mend":
			if home.loft:repairs(home.width*.5)
		"supper":family(home.width,home.depth)
		"ledger":
			if home.loft:
				scroll(Vector3(-home.width*.5+.235,4.71,1.431))
				screen(plan,home.width*.5-home.loft.EDGE)
	m.st.set_uv(Vector2.ZERO)

func repairs(half:float):
	# Two differently aged sill splices, fastened across the old split.
	var x=half*.46
	for patch in [Vector3(-x,.32,.43),Vector3(x,-.29,.54)]:
		var c=Vector3(patch.x+patch.y,3.926,.344)
		m.box(c,Vector3(patch.z,.104,.033),"896238" if patch.x<0 else "ab8351")
		for s in [-1,1]:
			m.box(c+Vector3(s*(patch.z*.5-.044),0,.02),Vector3(.021,.021,.012),"453429")
	# A wall cleat holding the tools for keeping the basin corner in order.
	var p=Vector3(-half+.244,4.59,1.32)
	m.box(p,Vector3(.081,.106,1.012),"735139")
	for j in [-1,0,1]:
		var pin=p+Vector3(.083,.008,.329*j)
		m.box(pin,Vector3(.135,.034,.036),"ad8658")
		if j==0:continue
		for k in 6:
			var cloth=pin+Vector3(.019*(k%2),-.213+(j*.036),.04*(k-2.5))
			m.box(cloth,Vector3(.027,.461-j*.071+.014*sin(k),.044),"747e73" if j==1 else "c2b18e")
			for y in [-.177,-.153]:
				m.box(cloth+Vector3(.015,y+.035*j,0),Vector3(.006,.013,.041),"5a5042")

func family(w:float,d:float):
	# Empty anchors inside the pale outline of an earlier shelf.
	for x in [-.47,.61]:
		m.box(Vector3(x,1.692,d-.207),Vector3(.047,.033,.013),"695445")
		m.box(Vector3(x,1.695,d-.221),Vector3(.018,.018,.032),"392c24")
	# Pencil heights on the jamb by the bench, irregularly spaced.
	var post=Vector3(w*.23-.636,0,d-.256)
	for j in 7:
		var mark=post+Vector3(.004,.97+.078*j+.022*sin(j*4),0)
		m.box(mark,Vector3(.047+.014*cos(j),.009,.006),"d5af76",.084*sin(j))
		for k in 1+j%3:
			m.box(mark+Vector3(-.019+.014*k,.023,0),Vector3(.005,.017,.006),"c58a56",-.12)
	# A faded red plum cutout on the fixed rear window, clear of the movable sash.
	var center=Vector3(w*.23+.137,1.55,d-.137)
	flower(center,Vector3.LEFT,Vector3.UP,.104,"92372a","d6a765")
	for s in [-1,1]:
		var other=center+Vector3(0,s*.167,0)
		flower(other,Vector3.LEFT,Vector3.UP,.049,"ac5037","d6a765")
		m.box(center+Vector3(0,s*.095,0),Vector3(.009,.156,.005),"9e4129")

func flower(c:Vector3,u:Vector3,v:Vector3,r:float,hue:String,heart:String):
	for k in 5:
		var a=k*TAU/5.
		var tip=(u*sin(a)+v*cos(a))*r
		var side=(u*cos(a)-v*sin(a))*r*.294
		var p=c+tip*.635
		var l=c+tip*.918-side*.654
		var right_edge=c+tip*.918+side*.654
		m.quad(c,p-side,l,c+tip,hue)
		m.quad(c,c+tip,right_edge,p+side,hue)
	var radius=r*.17
	var mid=c+u.cross(v)*.002
	m.box(mid,Vector3(.006,.006,.006)+(u.abs()+v.abs())*radius*1.7,heart)

# Tapered ink strokes on the scroll. Local +U points towards the front wall.
func ink(p:Vector3,a:Vector2,b:Vector2,width:float,tone:String):
	var side=(b-a).normalized().orthogonal()
	var left=a+side*width*.45
	var right=a-side*width*.45
	var belly=a.lerp(b,.39)+side*width
	var tip=p+Vector3(0,b.y,-b.x)
	var l=p+Vector3(0,left.y,-left.x)
	var r=p+Vector3(0,right.y,-right.x)
	var mid=p+Vector3(0,belly.y,-belly.x)
	m.quad(l,mid,tip,r,tone)
	m.quad(r,tip,mid,l,tone)

func scroll(c:Vector3):
	# Mounted bamboo study. Paper, silk brocade, and weighted rollers.
	m.box(c,Vector3(.023,1.418,.711),"49594c")
	m.st.set_uv(Vector2(5,0))
	m.box(c+Vector3.RIGHT*.015,Vector3(.01,1.128,.584),"e0c999")
	m.st.set_uv(Vector2.ZERO)
	for s in [-1,1]:
		m.box(c+Vector3(.018,0,.319*s),Vector3(.015,1.34,.012),"b29b62")
		m.box(c+Vector3(.014,.696*s,0),Vector3(.053,.048,.81),"513124")
		m.box(c+Vector3(.022,.584*s,0),Vector3(.012,.019,.633),"b99c65")
		m.beam(c+Vector3(0,.708,.294*s),c+Vector3(-.018,.877,0),.011,.011,"795532")
	var paper=c+Vector3.RIGHT*.024
	for j in 2:
		var stem=Vector2(-.139+.171*j,-.556)
		var step=Vector2(.057-.094*j,.203-.038*j)
		var color="374336" if j==0 else "758065"
		for k in 5:
			var node=stem+step*k
			ink(paper,node,node+step*.98,.015-j*.005,color)
			ink(paper,node-Vector2(.021,0),node+Vector2(.027,.003),.006,color)
			if k==0:continue
			var signum=1 if (j+k)%2 else -1
			var end=node+Vector2(.116*signum,.091)
			ink(paper,node,end,.007,color)
			for t in 5:
				var angle=(t-2)*.57
				var goal=end+Vector2(signum*cos(angle),sin(angle)-.4)*(.113+.027*sin(t+k))
				goal.x=clampf(goal.x,-.276,.276)
				ink(paper+Vector3.RIGHT*.002,end.lerp(node,.087*t),goal,.019,color)
	m.box(paper+Vector3(.004,-.441,-.218),Vector3(.006,.073,.071),"9d3623")
	for j in 3:m.box(paper+Vector3(.009,-.44,.018*j-.238),Vector3(.004,.042,.006),"cb9567")

func screen(plan,edge:float):
	# Return along the stair nose. Both feet remain on the solid front deck.
	var center=Vector3(edge-.262,3.18,1.126)
	plan.solid(center+Vector3.UP*.696,Vector3(.91,1.392,.27))
	var wood="51271f"
	for i in [-1,0,1]:
		var post=center+Vector3(.414*i,.714,0)
		m.box(post,Vector3(.047,1.428,.062),wood)
		m.box(post+Vector3.UP*.711,Vector3(.065,.056,.075),"a47743")
		if i!=0:m.box(post-Vector3.UP*.676,Vector3(.103,.076,.27),wood)
	for i in [-1,1]:
		var bay=center+Vector3(.207*i,0,0)
		m.box(bay+Vector3.UP*.622,Vector3(.383,.925,.023),"69684a")
		for y in [.163,1.073,1.364]:
			m.box(bay+Vector3.UP*y,Vector3(.406,.048,.057),wood)
		# Openwork above the painted panel. A stepped key pattern repeats around the hub.
		var hub=bay+Vector3.UP*1.218
		for s in [-1,1]:
			m.box(hub+Vector3(.125*s,0,0),Vector3(.016,.252,.029),"834635")
			m.box(hub+Vector3(0,.085*s,0),Vector3(.236,.017,.029),"834635")
			for t in [-1,1]:
				m.box(hub+Vector3(.076*s,.063*t,0),Vector3(.014,.056,.032),"834635")
				m.box(hub+Vector3(.098*s,.037*t,0),Vector3(.048,.014,.032),"834635")
			m.beam(hub+Vector3.UP*.069*s,hub+Vector3.RIGHT*.06,.017,.015,"bc9351")
			m.beam(hub+Vector3.UP*.069*s,hub-Vector3.RIGHT*.06,.017,.015,"bc9351")
		for s in [-1,1]:
			m.box(bay+Vector3(.154*s,.618,.018),Vector3(.009,.846,.01),"b58c4d")
			m.box(bay+Vector3(0,.618+.419*s,.018),Vector3(.316,.01,.01),"b58c4d")
		for k in 3:
			var c=bay+Vector3(.026*sin(k*4+i),.385+k*.239,.025)
			flower(c,Vector3.RIGHT,Vector3.UP,.084+.017*cos(k),"b5945a","632e22")
			for a in 5:
				var direction=Vector3.UP.rotated(Vector3.BACK,-TAU*a/5.)
				m.box(c+direction*.041,Vector3(.011,.05,.014),"866038",-TAU*a/5.)
