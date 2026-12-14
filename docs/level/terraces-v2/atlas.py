"""Run with Pillow and Noto CJK fonts. Godot XZ plan and chainage profile."""
from PIL import Image,ImageDraw,ImageFont
import csv,math,random,functools
from pathlib import Path
from itertools import accumulate
root=Path(__file__).parent
rows=list(csv.DictReader((root/'route.csv').open(encoding='utf8')))
pts=[(float(r['x']),float(r['z'])) for r in rows]
h=[float(r['y']) for r in rows]
d=list(accumulate([0]+[math.dist(a,b) for a,b in zip(pts,pts[1:])]))
keys=[i for i,r in enumerate(rows) if r['id']]
assert all(a<=b for a,b in zip(h,h[1:])) and 120<d[-1]<180
print(d[-1],sum(math.hypot(d[i]-d[i-1],h[i]-h[i-1]) for i in range(1,len(d))))
paper='#f4efe1'; ink='#183435'; rust='#ad4024'; gold='#fae6af'; grey='#486460'; water='#609a9e'
@functools.lru_cache(None)
def font(n,b):
 return ImageFont.truetype('/usr/share/fonts/opentype/noto/Noto'+('SerifCJK-Bold' if b else 'SansCJK-Regular')+'.ttc',n,index=2)
def t(x,y,s,n=24,c=ink,a='mm',b=False):
 g.text((x,y),s,font=font(n,b),fill=c,anchor=a)
def line(p,c,w=2): g.line(p,c,width=w,joint='curve')
def page(k,title,sub):
 global im,g
 im=Image.new('RGB',(2048,1350),paper);g=ImageDraw.Draw(im)
 t(68,58,'归 灯 镇    /    暮 鼓      +      关 卡 规 划     0'+k,22,rust,'lm')
 t(65,126,title,55,ink,'lm',True)
 t(1978,127,sub,26,grey,'rm')
 line([(65,185),(1983,185)],ink,3)
def badge(x,y,i):
 g.ellipse((x-23,y-23,x+23,y+23),rust,paper,3)
 t(x,y-1,rows[i]['id'],25,'white',b=True)
def legend(y):
 for j,i in enumerate(keys):
  x=92+j%4*485; yy=y+j//4*89
  badge(x,yy,i);t(x+42,yy-15,rows[i]['name'],27,ink,'lm',True)
  t(x+42,yy+21,f'里程 {d[i]:.1f} m    /    标高 +{h[i]:g} m',21,grey,'lm')
from layout import buildings,roads,stream,coordinates
def xy(x,z):return ox+s*x,oz+s*z
def path(p,c,w):line([xy(*a) for a in p],c,max(1,round(w*s)))
def rect(x,z,u,v,c):g.rectangle([xy(x,z),xy(u,v)],c)
def tag(x,z,txt,n=22,fg=ink,bg=paper):
 a,b=xy(x,z); box=g.textbbox((a,b),txt,font=font(n,False),anchor='mm')
 g.rounded_rectangle((box[0]-9,box[1]-6,box[2]+9,box[3]+6),5,bg)
 t(a,b,txt,n,fg)
def dot(x,z,k,color=rust):
 a,b=xy(x,z);g.ellipse((a-20,b-20,a+20,b+20),color,paper,2);t(a,b,k,23,'white',b=True)
def drawtown(detail=False):
 rect(-39,-49,35,18,'#d9c69e')
 rect(-39,-49,-21,18,'#b3ae84')
 rect(-21,-49,-9,18,'#cab687')
 rect(0,-49,17,18,'#e6d7b4')
 path([(8,-51),(8,15),(10,20),(14,24)],water,7)
 path([(8,-51),(8,15),(10,20),(14,24)],'#b9dad4',.16)
 for a,b in zip(stream,stream[1:]):
  if detail and b[1]>39:continue
  path([(a[1],a[3]),(b[1],b[3])],'#397e86',4.4)
  path([(a[1],a[3]),(b[1],b[3])],'#85c1c0',3.4)
  if a[4]>=4:
   u,v=xy(a[1],a[3]);r=s*a[4]/2;g.ellipse((u-r,v-r,u+r,v+r),'#85c1c0')
 for name,w,p in roads:path(p,'#f8efd6',w)
 path([(3.8,-22.5),(12.2,-22.5)],ink,3.6);path([(3.8,-22.5),(12.2,-22.5)],'#f5d994',2.8)
 path(pts[:2] if detail else pts,paper,2.4)
 for j,(n,q) in enumerate(buildings):
  pp=[xy(*a)for a in coordinates(q)]
  g.polygon([(x+s*.44,y+s*.53)for x,y in pp],'#8d805d')
  g.polygon(pp,('#844530' if j<6 else ['#304846','#3f5850','#516357'][j%3]),ink,2)
  def mid(i):return tuple((a+b)*.5 for a,b in zip(pp[i],pp[(i+1)%4]))
  k=0 if math.dist(pp[0],pp[1])<math.dist(pp[1],pp[2]) else 1
  line([mid(k),mid(k+2)],'#a5aa8c',2)
 for name,w,p in roads[:2]:path(p,rust,.45 if detail else .69)
 path(pts[:2] if detail else pts,rust,.55 if detail else 1.0)
def notes(x,y,k,title,desc):
 t(x,y,k,26,rust,'lm',True);t(x+60,y,title,29,ink,'lm',True)
 for j,txt in enumerate(desc):t(x,y+50+j*35,txt,22,grey,'lm')
page('1','寺山飞瀑与两岸街巷','总平面    /    上北下南     ·     红线为进镇上山路线')
ox,oz,s=472,815,8.7
rect(-46,-69,173,28,'#cad1b3')
for j in range(27):
 p=[(26+j*5+4*math.sin(z*.12+j*.26)+2*math.sin(z*.21+j*.08),z)for z in range(-69,29)]
 if j%5==0:g.polygon([xy(*a)for a in p+[(173,28),(173,-69)]],['#c2ccaa','#afbe9e','#9cb190','#899f83','#748f78','#637d6c'][j//5])
 path(p,'#81977c',.13)
rng=random.Random(20)
for i in range(800):
 a,b=xy(rng.uniform(25,169),rng.uniform(-67,26));r=rng.uniform(3,9)
 g.polygon([(a-r,b+r),(a,b-r),(a+r,b+r)],rng.choice(['#587760','#789475','#64866c']))
drawtown()
rect(100,-50,157,-4,ink);rect(101,-49,156,-5,'#d8c398')
for x in (113,131):path([(x,-49),(x,-5)],ink,.6)
for x,z,w,l in [(110,-37,5,9),(110,-17,5,9),(121,-42,7,10),(121,-12,7,10),(137,-27,9,22),(151,-27,8,27)]:rect(x-w/2,z-l/2,x+w/2,z+l/2,ink)
path([(100,-27),(132,-27)],paper,3)
for x,z,txt in [(-20,-54,'西街高巷'),(23,-54,'东岸渡巷'),(-20,22,'南口入镇'),(24,16,'水磨河口'),(44,-9,'溪桥'),(62,-39,'半山亭'),(117,-27,'旧寺前院'),(143,-27,'正殿'),(140,-64,'寺后山泉'),(103,-64,'上瀑 14 m'),(78,-64,'下瀑 10 m'),(74,9,'临崖栈道'),(7,-29,'桥灯')]:tag(x,z,txt,21)
for i in keys:badge(*xy(*pts[i]),i)
for i in (2,5):
 a=stream[i];dot(a[1],a[3],'↓','#1d5865')
for i in (1,4,7,9,11,13):
 _,x,y,z,w=stream[i];_,u,_,v,_=stream[i+1]
 a,b=xy((x+u)/2,(z+v)/2);r=math.atan2(v-z,u-x)
 g.polygon([(a+12*math.cos(q+r),b+12*math.sin(q+r))for q in (0,2.35,-2.35)],'white')
tag(137,16,'山泉经北沟与两级瀑布，向西汇入主河')
line([(66,1092),(1980,1092)],ink);legend(1152)
t(65,1315,'蓝线为寺山支流。山路保留 15 个控制点，寺院台地标高 +32 m。山纹为分区示意。',22,grey,'lm')
im.save(root/'01-plan.png')
page('2','看不穿的老街','街巷放大    /    深色为建筑占地     ·     浅色为可走街巷')
ox,oz,s=733,966,15
rect(-44,-51,42,24,'#a3b195')
drawtown(True)
for x,z,txt in [(-5,-8.5,'客栈'),(8,-25.5,'桥灯'),(8,-31,'渡口'),(-26,-46,'井巷'),(-17,15,'高巷'),(-19,-5,'断巷'),(24,14,'水磨支流'),(25,-11,'上山'),(2,20,'入镇'),(30,-23,'窄巷')]:tag(x,z,txt,20)
for i in [1,2,3,4,5]:
 p=buildings[i][1].centroid;dot(p.x,p.y,str(i))
for k,(title,ds) in enumerate([('更楼挡街',['先看见楼檐，绕到西侧才露出客栈。','返程可从后巷绕行。']),('封门铺挡桥',['出客栈向北，先听到河水。','沿铺后斜巷折回，桥灯才入画。']),('染坊错门',['桥东入口贴墙转向，错开山路。','染坊背后留一条尽头巷。']),('水磨临溪',['水轮声掩住脚步，巷尾见水。','沿支流回望上山的溪桥。']),('纸扎铺后院',['纸窗朝向客栈后巷，背靠高街。','从井巷绕行可回到桥头。'])]):
 notes(1410,261+k*191,'0'+str(k+1),title,ds)
t(1410,1221,f'{len(buildings)} 栋建筑占地   /   10 条街巷',29,ink,'lm',True)
t(1410,1273,'最窄支巷 2.2 m    ·    入镇街 3.4 m',22,grey,'lm')
line([(112,1274),(262,1274)],ink,5);t(187,1243,'10 m',21)
im.save(root/'02-town.png')
page('3','从寺后山泉到水磨河口','支流纵断面    /    由上游至下游展开 · 单位为米')
chain=list(accumulate([0]+[math.hypot(a[1]-b[1],a[3]-b[3])for a,b in zip(stream,stream[1:])]))
def point(x,y):return (132+1790*x/chain[-1],884-y*14)
for val in range(0,41,5):
 a,b=point(0,val)
 line([(a,b),point(chain[-1],val)],'#ccc9b6')
 t(100,b,str(val),23,grey,'rm')
t(130,245,'水面标高 Y',21,grey,'lm')
profile=[point(x,r[2])for x,r in zip(chain,stream)]
g.polygon(profile+[(1922,945),(132,945)],'#c4c1a4')
for i,(x,y) in enumerate(profile):
 if i in (2,5):
  u,v=profile[i+1]
  g.polygon([(x,y),(u,v),(u+16,v),(x+8,y)],water)
  t(u+35,(y+v)/2,str(stream[i][2]-stream[i+1][2])+' m',28,rust,'lm',True)
  for j in range(3):g.ellipse((u-13+j*9,v-6-j*2,u+20+j*9,v+8),'#faffed')
line(profile,'#2c7079',9)
for i in (0,2,5,7,9,10,12,14):
 x,y=profile[i];name,_,level,_,_=stream[i]
 up=82 if i!=10 else 145
 line([(x,y),(x,y-up+23)],ink)
 g.ellipse((x-7,y-7,x+7,y+7),paper,'#266973',3)
 t(x,y-up-16,name,26,ink,b=True)
 t(x,y-up+19,f'{level:+g} m',21,grey)
x,y=profile[10];line([(x-47,y-48),(x+47,y-48)],ink,9)
for k in (-35,35):line([(x+k,y-48),(x+k,y+9)],ink,6)
for x in range(0,int(chain[-1])+1,20):
 a,_=point(x,0);t(a,977,str(x),21,grey)
t(1965,978,'里程',21,grey,'rm')
line([(66,1020),(1980,1020)],ink)
for j,(title,ds)in enumerate([('北崖两跌',['上瀑落入岩潭，绕过石槽再落下瀑。','平面绕开寺院，保留钟鼓亭的位置。']),('过桥先闻水',['溪桥下水面 −0.36 m，拟建桥面 +3 m。','登到半山亭后，向东北看见下瀑。']),('水磨汇流',['水磨下游转向西南，在南街旁入河。','汇口 −0.89 m，与现有主河水面齐平。'])]):
 notes(74+655*j,1087,'0'+str(j+1),title,ds)
t(70,1290,f'沿线水平展开 {chain[-1]:.1f} m    /    总水位差 37.89 m    /    两处集中落差合计 24 m    /    折线为设计水位，未模拟流速。',24,grey,'lm')
im.save(root/'03-falls.png')
# Interactive sightline review uses exactly the same building footprints.
import base64,json
from shapely.geometry import LineString,Point
from layout import blocked,streets
walk=LineString(roads[0][2]+roads[1][2][1:])
targets=[(.65,-8.5),(3.98,-23.58),(20,-13)]
frames=[]
for j in range(501):
 pos=walk.interpolate(j/500,normalized=True)
 hits=[]
 for dest in targets:
  ray=LineString([(pos.x,pos.y),dest])
  blocks=[(q.distance(pos),n)for n,q in buildings if ray.intersects(q)]
  hits.append(min(blocks)[1] if blocks else '')
 frames.append([round(pos.x,2),round(pos.y,2),round(j*walk.length/500,1),*hits])
stops=[round(500*walk.project(Point(*a),normalized=True))for a in [(2,17),(2,-8.5),(2.3,-22.5),(14,-22.5),(20,-13)]]
print([frames[k]for k in stops])
html=(root/'preview.template').read_text()
(root/'04-sight.html').write_text(html.replace('FRAMES_JSON',json.dumps(frames,ensure_ascii=False)).replace('STOPS_JSON',json.dumps(stops)).replace('TARGETS_JSON',json.dumps(targets)).replace('IMAGE_B64',base64.b64encode((root/'02-town.png').read_bytes()).decode()))
