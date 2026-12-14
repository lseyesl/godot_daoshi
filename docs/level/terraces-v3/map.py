"""Run with Pillow and Noto CJK fonts. Godot XZ plan and chainage profile."""
from PIL import Image,ImageDraw,ImageFont
import csv,math,random,functools
from pathlib import Path
from itertools import accumulate
root=Path.cwd()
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
 t(68,58,'归 灯 镇    /    暮 鼓      +      观 瀑 路 线     0'+k,22,rust,'lm')
 t(65,126,title,55,ink,'lm',True)
 t(1978,127,sub,26,grey,'rm')
 line([(65,185),(1983,185)],ink,3)
def badge(x,y,i):
 g.ellipse((x-23,y-23,x+23,y+23),rust,paper,3)
 t(x,y,rows[i]["id"],25,"white",b=True)
import json
stream=json.load(open('stream.json'))
page('3','折入山涧，沿瀑上寺','第三版    /    水平里程 178.9 m    ·    净爬升 31.5 m    ·    北向上')
def P(x,z):return (12+13.2*x,1080+13.2*z)
def path(ps,c,w):line([P(*v)for v in ps],c,w)
g.rectangle((65,214,1982,1182),'#c4cfb2')
for i in range(26):
 p=[(23+i*4+4*math.sin(z*.1+i*.33),z)for z in range(-65,8)]
 if not i%5:g.polygon([P(*a)for a in p+[(125,7),(125,-65)]],['#bcc6a4','#acbb98','#9cae8e','#899f85','#798e78','#6a8170'][i//5])
 path(p,'#839b81',2)
g.rectangle([P(100,-50),P(125,-4)],'#d3bc98',ink,6)
for z in (-42,-15):g.rectangle([P(105,z),P(113,z+4)],ink)
path([(100,-27),(125,-27)],paper,28)
path([(x,z)for _,x,y,z,w in stream[:11]]+[(40,5)],'#34717b',47)
path([(x,z)for _,x,y,z,w in stream[:11]]+[(40,5)],'#89bbba',34)
def tag(x,z,name):
 a,b=P(x,z);w=len(name)*12+10;g.rounded_rectangle((a-w,b-19,a+w,b+19),5,paper)
 t(a,b,name,23,ink)
for i in (2,5):
 _,x,y,z,w=stream[i]
 path([(x,z),(x-3,z)],'white',46)
 tag(x-2,z-5,'上瀑' if i==2 else '下瀑')
for i,j in [(5,5),(7,5),(7,2),(13,2)]:
 a,b=pts[i];_,x,y,z,w=stream[j]
 for k in range(0,24,2):
  path([(a+(x-1.5-a)*m/24,b+(z-b)*m/24)for m in (k,k+1)],ink,3)
path(pts,paper,24);path(pts,rust,13)
for i in range(1,len(pts)):
 x,z=pts[i-1];u,v=pts[i];a,b=P((x+u)/2,(z+v)/2);r=math.atan2(v-z,u-x)
 g.polygon([(a+15*math.cos(q+r),b+15*math.sin(q+r))for q in (0,2.4,-2.4)],rust)
for i in keys:badge(*P(*pts[i]),i)
for x,z,txt in [(22,-8,'山脚牌坊'),(38,-10,'溪桥'),(47,-50,'竹林出口'),(63,-53,'半山破亭'),(59,-26,'荒坟岔口'),(76,-15,'临崖栈道'),(90,-54,'听瀑台'),(88,-23,'寺前石阶'),(113,-31,'旧寺前院')]:tag(x,z,txt)
g.rectangle((1668,214,1982,1182),ink)
for n,i in enumerate((5,7,13)):
 y=310+n*276
 t(1825,y,rows[i]['id']+'   '+rows[i]['name'],30,gold,b=True)
 t(1825,y+58,f'里程 {d[i]:.1f} m',25,paper)
 t(1825,y+105,f'路面 +{h[i]:g} m',25,paper)
 t(1825,y+155,['从亭柱间初见水帘','同框看两级瀑布','近看上瀑后折返'][n],22,paper)
t(66,1250,'红线为登山方向，虚线为观瀑视线。听瀑台设在寺院西北角外，离开后沿山墙向南折返，再由西侧登阶。',26,ink,'lm')
im.save('00-plan.png')
