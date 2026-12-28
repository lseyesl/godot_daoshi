extends RefCounted
## World XZ, heading in degrees, crown breadth and height. Preserve the
## surveyed root and collision even where the legacy crown had a different axis.
const WILLOWS = [
	# The small tree behind the bridge leans away from the waterside leader.
	[Vector2(1.,-31.),0.,1.,1.],
	[Vector2(2.161034,-32.6337),178.,.25,.38],
	[Vector2(-24.77101,-20.46452),18.,.298,.46],
	# Fan the north shore branches over the basin, clear of market roofs.
	[Vector2(-17.8,-61.45),38.,.95,1.06],
	[Vector2(-3.,-54.),74.,.93,1.17],
	[Vector2(-22.,-61.),44.,.63,.97],
]
const GINKGOS = [
	[Vector2(-6.224979,-38.57995),0.,1.,1.],
	[Vector2(-32.55323,15.16889),66.,.249,.38],
	[Vector2(-44.68957,-44.99493),-98.,.66,.98],
]

static func basis_at(kind:int,base:Vector3,authored:Basis)->Basis:
	if kind==1 and Vector2(base.x,base.z).distance_to(Vector2(-3.75,7.45))<=.01:
		return Basis.IDENTITY
	if kind!=2 and kind!=3:return authored
	var point:=Vector2(base.x,base.z)
	for site in (WILLOWS if kind==2 else GINKGOS):
		if point.distance_to(site[0])<=.01:
			return Basis(Vector3.UP,deg_to_rad(site[1])).scaled_local(Vector3(site[2],site[3],site[2]))
	return authored
