extends RefCounted
## Bake once in world XZ. Each obstacle is (x, z, radius). RG redirects the
## moving texture, B masks foam and A marks the sheltered downstream wake.
static func bake(rect:Rect2,obstacles:Array,direction:Vector2,resolution:=256) -> Image:
	assert(rect.has_area() and direction.length_squared()>0 and resolution>0)
	var image=Image.create(resolution,resolution,false,Image.FORMAT_RGBA8)
	image.fill(Color(.5,.5,0,0))
	var along=direction.normalized()
	var side=along.orthogonal()
	var step=rect.size/float(resolution)
	for obstacle in obstacles:
		var center=Vector2(obstacle.x,obstacle.y)
		var radius=maxf(.08,obstacle.z)
		var span=Vector2.ONE*radius*6.
		var start=((center-span-rect.position)/step).floor().max(Vector2.ZERO)
		var end=((center+span-rect.position)/step).ceil().min(Vector2.ONE*resolution)
		for y in range(int(start.y),int(end.y)):
			for x in range(int(start.x),int(end.x)):
				var q=(rect.position+step*Vector2(x+.5,y+.5)-center)/radius
				var v=q.dot(along)
				var u=q.dot(side)
				var arc=1.-smoothstep(.85,2.8,q.length())
				var wake=smoothstep(.2,1.,v)*(1.-smoothstep(1.,5.8,v))*(1.-smoothstep(.15,1.4,absf(u)))
				var edge=(1.-smoothstep(.0,.55,absf(q.length()-1.)))*(1.-smoothstep(.2,1.3,v))
				var old=image.get_pixel(x,y)
				image.set_pixel(x,y,Color(.5+.45*clampf(u,-1.,1.)*arc,.5+.4*arc,maxf(edge,old.b),maxf(wake,old.a)))
	return image
