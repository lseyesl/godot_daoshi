import random,json,math,csv
from pathlib import Path
from shapely.geometry import LineString,Point,Polygon,box
from shapely.ops import unary_union
from shapely.affinity import rotate
root=Path(__file__).parent
roads=[
('入镇街',3.4,[(2.25,24),(2,17),(-5,11),(-6,6),(1,1),(2,-8.5),(2,-12),(-4.8,-16),(-2,-19),(2.3,-22.5)]),
('桥与东街',3,[(2.3,-22.5),(14,-22.5),(14,-17),(16,-14),(20,-13)]),
('客栈后巷',2.5,[(-6,6),(-13,3),(-12,-4),(-16,-10),(-13,-16),(-7,-19),(-2,-19)]),
('高巷',2.6,[(-13,3),(-23,6),(-30,1),(-28,-9),(-34,-14),(-30,-22),(-21,-24),(-19,-19),(-13,-16)]),
('井巷',2.4,[(-30,-22),(-33,-31),(-26,-38),(-18,-37),(-13,-31),(-16,-26),(-21,-24)]),
('北市',2.9,[(-13,-31),(-9,-36),(-2,-34),(1,-29),(-3,-26),(2.3,-22.5)]),
('东岸渡巷',2.5,[(14,-22.5),(14,-29),(20,-34),(18,-41),(25,-44),(31,-39),(29,-32),(24,-26),(26,-19),(20,-13)]),
('水磨巷',2.5,[(20,-13),(23,-7),(30,-5),(29,2),(22,5),(16,1),(16,-6),(20,-13)]),
('断巷',2.2,[(-28,-9),(-22,-8),(-20,-4)]),
('染坊后门',2.2,[(24,-26),(19,-28),(18,-25)])]
stream=[('寺后山泉',137,37,-57,2),('北沟',121,34,-60,3),('上瀑口',105,31,-57,3),('上潭',102,17,-57,7),('石槽',91,16,-59,3),('下瀑口',80,15,-57,4),('下潭',77,5,-57,8),('松涧',63,3,-60,4),('山溪',48,1,-55,3),('竹林',40,.2,-45,4),('溪桥下',40,-.36,-16.25,4),('溪尾',39,-.5,5,4),('水磨',30,-.66,10,4),('河口',20,-.82,8,4),('主河',8,-.89,12,5)]
trail=[(float(r['x']),float(r['z'])) for r in csv.DictReader((root/'route.csv').open())]
wet=LineString([(x,z) for _,x,y,z,w in stream])
assert all(a[2]>b[2] for a,b in zip(stream,stream[1:]))
cross=wet.intersection(LineString(trail))
assert cross.geom_type=='Point' and cross.distance(Point(40,-16.25))<.5
print('water crossing',cross)
assert all(not wet.buffer(2).intersects(LineString(p).buffer(w/2)) for _,w,p in roads)
streets=unary_union([LineString(p).buffer(w/2) for _,w,p in roads]+[LineString(trail).buffer(1.8)])
assert streets.geom_type=='Polygon'
sites=unary_union([box(-39,-44,3.9,17),box(12.1,-49,35,6)])
blocked=unary_union([LineString([(63,-48),(3.98,-23.58)]).buffer(1),streets,wet.buffer(2.6),Point(3.98,-23.58).buffer(1.2)])
buildings=[]
def place(name,x,z,w,l,deg):
 poly=rotate(box(x-w/2,z-l/2,x+w/2,z+l/2),deg)
 if not sites.contains(poly) or blocked.distance(poly)<.16 or any(q.distance(poly)<.6 for _,q in buildings):return False
 buildings.append((name,poly))
 return True
for r in [('客栈',-5,-8.5,8.6,5.4,0),('更楼',.8,8,5,4,-3),('封门铺',2.3,-16.7,2.9,2.8,0),('染坊',18.7,-19.7,4,4.5,0),('水磨',33,2,3,3,0),('纸扎铺',-11.6,-10.7,2.3,3.6,-10)]:
 if not place(*r): raise ValueError(r)
rng=random.Random(628)
for _ in range(50000):
 x,z=rng.uniform(-37,34),rng.uniform(-46,15)
 if not 1.7<streets.distance(Point(x,z))<7.5:continue
 w,l=rng.uniform(2.9,7.8),rng.uniform(3,7)
 place('民居',round(x,2),round(z,2),w,l,rng.choice([-22,-12,-7,0,6,12,20]))
 if len(buildings)>=47:break
print(len(buildings))
for a,b in [((2,17),(.65,-8.5)),((2,-8.5),(3.98,-23.58)),((14,-22.5),(20,-13))]:
 assert any(q.crosses(LineString([a,b])) for _,q in buildings)
def coordinates(p):return [[round(x,3),round(z,3)]for x,z in list(p.exterior.coords)[:-1]]
data=dict(roads=roads,stream=stream,trail=trail,buildings=[dict(id=i+1,name=n,outline=coordinates(q)) for i,(n,q) in enumerate(buildings)])
(root/'layout-study.json').write_text(json.dumps(data,ensure_ascii=False,indent=1))
