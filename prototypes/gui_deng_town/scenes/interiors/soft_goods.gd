@tool
extends RefCounted
## Fixed folds in the existing room batch. Rows run along the unsupported drop.
var m

func _init(mesh):
	m=mesh

func box(at:Vector3,size:Vector3,color:String,yaw:float):
	var tr=Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),at)
	m.st.set_color(Color(color))
	for v in m.box_faces:m.st.add_vertex(tr*v)

func strip(row:Array,next:Array,color:String):
	for i in row.size()-1:
		m.quad(row[i],row[i+1],next[i+1],next[i],color)
		m.quad(row[i],next[i],next[i+1],row[i+1],color)

# From a horizontal support over a rounded edge, or gathered straight from a rail.
func drape(edge:Vector3,out:Vector3,width:float,run:float,drop:float,color:String,trim:String,gather:=1.,slope:=0.):
	var across=out.cross(Vector3.UP)
	var previous=[]
	for v in [-1.,-.33,0.,.076,.42,.79,.85,1.]:
		if run==0. and v<0.:continue
		var row=[]
		for i in 13:
			var u=i/12.-.5
			var t=maxf(v,0.)
			var pleat=sin(u*(11.+4.*gather)+t*.75+drop*5.)+.24*cos(u*26.-.47)
			var reach=minf(v,0.)*run+.014+.027*t+pleat*minf(width,.43)*.057*t
			var lift=.009+(.013+.009*pleat)*(1.-t) if run>0. else .0
			var sag=drop*t*(1.+.035*sin(10.*u+drop*7.)+.051*u)
			var lateral=u*width*lerpf(gather,1.,sqrt(t))+.024*t*t
			row.append(edge+out*reach+across*lateral+Vector3.UP*(lift-sag+slope*u))
		if previous:strip(previous,row,trim if is_equal_approx(v,.85) else color)
		previous=row

func bedding(p:Vector3):
	# A padded roll at the turned edge; leave the centre flat for sewing.
	var previous=[]
	for j in 13:
		var row=[]
		var t=j/12.
		for i in 17:
			var u=i/16.-.5
			var crease=sin(u*13.+t*1.5)
			var lift=.008+.062*sin(PI*t)+.009*crease
			if j<3:lift-=.136*(1.-j/3.)
			row.append(p+Vector3(1.015*u,lift,-.449+.335*t+.019*crease))
		if previous:
			strip(previous,row,"af9567" if j in [5,10] else "57685e")
			# Close both folded ends down to the mattress.
			for edge in [0,-1]:
				var a=previous[edge]
				var b=row[edge]
				var base_y=p.y-.137
				strip([a,b],[Vector3(a.x,base_y,a.z),Vector3(b.x,base_y,b.z)],"495852")
		previous=row
	# Shape the overhang separately, keeping the seam clear of the sewing cloth.
	previous=[]
	for j in 7:
		var row=[]
		var t=j/6.
		for i in 21:
			var u=i/20.
			var drop=.188+.05*sin(u*8.)+.025*cos(u*12.)
			row.append(p+Vector3(.504+t*(.033+.022*cos(u*21.)),.006-t*drop,-.303+u*1.26))
		if previous:strip(previous,row,"af9567" if j==5 else "485953")
		previous=row
	# Slipcover, with a dip between the bulging ends of the headrest.
	previous=[]
	for j in 9:
		var row=[]
		var t=j/8.
		for i in 13:
			var u=i/12.-.5
			var end=maxf(0.,absf(u)-.42)*12.5
			var height=.045+.038*sin(PI*t)+.018*sin(u*6.)**2-.193*end
			if j in [0,8]:height= -.116
			row.append(p+Vector3(u*.804-.008,height,-.76+(t-.5)*.414+.006*sin(u*14.)))
		if previous:strip(previous,row,"b9986b" if j==2 else "d3b889")
		previous=row

func small_coat(p:Vector3):
	# Seam lines and contrasting cuffs follow the same surface as the cloth.
	var previous=[]
	for j in 9:
		var row=[]
		var t=j/8.
		for i in 13:
			var u=i/12.-.5
			var spread=.434+.039*t
			var y=.006+.009*cos(17.*u+t)*sin(t*PI)+.009*sin(9.*t+u*4.)
			row.append(p+Vector3(.32*(t-.5)+.018*sin(u*6.),y,.034*t+spread*u))
		if previous:strip(previous,row,"ce9d67" if j==8 else "a95440")
		previous=row
	for s in [-1,1]:
		previous=[]
		for j in 5:
			var row=[]
			for i in 7:
				var u=i/6.-.5
				row.append(p+Vector3(-.084+.152*u+j*.011,.011+.013*sin(i*1.63+j*.42),s*(.183+j*.042)+.036*u))
			if previous:strip(previous,row,"d5af78" if j==4 else "a6523b")
			previous=row
		m.beam(p+Vector3(-.155,.02,s*.074),p+Vector3(.014,.024,.012),.023,.009,"f1cb98")
	m.beam(p+Vector3(.014,.024,.012),p+Vector3(.15,.008,.045),.019,.009,"cea473")

func book(p:Vector3):
	var yaw= -.117
	var basis=Basis(Vector3.UP,yaw)
	box(p,Vector3(.492,.027,.596),"263c43",yaw)
	# Staggered page edges. A red tie keeps the place in the binding.
	for j in 4:
		box(p+Vector3(.003*sin(j),.017+j*.005,0),Vector3(.46,.005,.559-.003*j),"b49c72" if j%2 else "d9bc88",yaw)
	box(p+basis*Vector3(.197,.037,.004),Vector3(.276,.004,.012),"8a3122",yaw)
	for s in [-1,1]:
		var previous=[]
		for j in 24:
			var t=(floori(j/2.)+float(j%2)*.113)/11.113
			var height=.037+.027*sin(t*PI)+.01*t*t
			var row=[]
			for i in 7:
				var curl=.034*maxf(0.,t*4.-3.)*maxf(0.,(i-4)*.5) if s>0 else 0.
				row.append(p+basis*Vector3((i-3)*.078+curl,height+curl,s*(.008+t*.268)))
			if previous:strip(previous,row,"ac7751" if j%2 and j>1 and j<23 else "e2c996")
			previous=row
			if j%2 or j<2 or (s<0 and j<11):continue
			for k in 5:
				var mark=p+basis*Vector3(.044*k-.163,height+.005,s*(t*.268-.001))
				box(mark,Vector3(.024+.011*sin(j+k),.003,.007),"543a2b",yaw)
	box(p+basis*Vector3(.112,.072,.179),Vector3(.052,.004,.053),"963527",yaw)
	m.beam(p+basis*Vector3(-.135,.068,.218),p+basis*Vector3(.196,.079,-.056),.017,.018,"735032")
	m.beam(p+basis*Vector3(.196,.079,-.056),p+basis*Vector3(.228,.081,-.082),.009,.01,"342820")

func bundle(p:Vector3,w:float,h:float,d:float,yaw:float,color:String,grounded:=false):
	var basis=Basis(Vector3.UP,yaw)
	var bottom=[]
	var belly=[]
	var top=[]
	for side in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		bottom.append(p+basis*Vector3(side.x*w*.45,0,side.y*d*.45))
		belly.append(p+basis*Vector3(side.x*w*.5,h*.52,side.y*d*.5))
		top.append(p+basis*Vector3(side.x*w*.43,h,side.y*d*.432))
	for i in 4:
		var n=(i+1)%4
		m.quad(bottom[i],bottom[n],belly[n],belly[i],color)
		m.quad(belly[i],belly[n],top[n],top[i],color)
	m.quad(top[0],top[1],top[2],top[3],color)
	for side in [-1,1]:
		var offset=basis.x*side*w*.26
		for sign_z in [-1,1]:
			var a=p+offset+basis.z*sign_z*d*.43+Vector3.UP*h
			var b=p+offset+basis.z*sign_z*d*.504+Vector3.UP*h*.52
			m.beam(a,b,.013,.012,"69422b")
			m.beam(b,p+offset+basis.z*sign_z*d*.454+Vector3.UP*(.01 if grounded else 0.),.013,.012,"69422b")
		box(p+offset+Vector3.UP*(h+.004),Vector3(.013,.009,.86*d),"69422b",yaw)
	var tag=p+basis*Vector3(.042,(.49 if grounded else .091)*h,.49*d)
	box(tag,Vector3(.06,.135,.014),"e2c593",yaw)
	for j in 3:
		box(tag+basis*Vector3(.005*sin(j),j*.024-.02,.009),Vector3(.024,.009,.004),"704429",yaw)

func open_packet(at:Vector3):
	var basis=Basis(Vector3.UP,.23)
	var prev=[]
	for i in 5:
		var row=[]
		for j in 5:
			var edge=maxi(abs(i-2),abs(j-2))
			var h=.005+(.041+.026*sin(i*2.+j)) if edge==2 else .009
			row.append(at+basis*Vector3((j-2)*.085,h,(i-2)*.079))
		if prev:strip(prev,row,"dcc295" if i%2 else "c4a373")
		prev=row
	for j in 27:
		var a=j*2.4
		var r=.019*sqrt(j)
		var c=at+Vector3(sin(a)*r,.023+(.105-r)*.46,cos(a)*r)
		box(c,Vector3(.051,.021,.026),["684328","98703d","716338","af8652"][j%4],a)
	for j in 4:
		box(at+Vector3(.043*j-.08,.012,.196+.017*cos(j*2.)),Vector3(.029,.021,.019),"735025",j*.72)
