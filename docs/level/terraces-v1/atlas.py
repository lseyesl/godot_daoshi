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
def xy(x,z):return (345+9.5*x,805+9.5*z)
def path(p,c,w):line([xy(*v) for v in p],c,w)
def rect(x,z,u,v,c,edge=None,w=2):g.rectangle([xy(x,z),xy(u,v)],c,edge,w)
def label(x,z,s,n=22):
 a,b=xy(x,z); box=g.textbbox((a,b),s,font=font(n,False),anchor='mm')
 g.rounded_rectangle((box[0]-9,box[1]-6,box[2]+9,box[3]+6),5,paper)
 t(a,b,s,n)
def roof(x,z,w,l):
 rect(x-w/2,z-l/2,x+w/2,z+l/2,ink)
 rect(x-w/2+.45,z-l/2+.45,x+w/2-.45,z+l/2-.45,'#536960')
 if w>l:path([(x-w*.41,z),(x+w*.41,z)],'#9daa90',3)
 else:path([(x,z-l*.41),(x,z+l*.41)],'#9daa90',3)
page('1','沿河低街与折返山路','总平面草案     /     上北下南 · 东为 +X · 北为 −Z')
rect(-29,-63,172,27,'#d6d6bb')
# Schematic relief bands, not surveyed contour lines.
for j in range(32):
 x=21+j*4.4
 p=[(x+4*math.sin(z*.12+j*.26)+2*math.sin(z*.21+j*.08),z) for z in range(-63,28)]
 if j in (0,5,10,15,20,25):g.polygon([xy(*a) for a in p+[(172,27),(172,-63)]],['#cccfac','#b6c09e','#a4b596','#94a98a','#809a83','#708b78'][j//5])
 path(p,'#99a58b' if j<15 else '#647f71',1)
rnd=random.Random(22)
for i in range(690):
 x=rnd.uniform(23,169);z=rnd.uniform(-61,24)
 if 96<x<161 and -53<z<-1:continue
 a,b=xy(x,z);r=rnd.randint(4,11)
 g.polygon([(a,b-r),(a-r*.67,b+r),(a+r*.67,b+r)],rnd.choice(['#64836f','#749273','#476956']))
rect(-23,-54,1,15,'#c7ac84');rect(-14,-51,1,15,'#dec69d')
rect(-7,-50,24,15,'#e9d9af')
path([(8,-63),(8,14),(11,20),(16,27)],water,70)
for x in (6,10):path([(x,-63),(x,14),(x+3,20),(x+8,27)],'#abd0c7',2)
creek=[(39.9+1.46*math.sin(-z*.2)+.66*math.sin(-z*.39+1.5),z) for z in range(-57,8)]
path(creek,water,40);path(creek,'#bbd7c9',3)
for x in [-18,-9,-2,20]:
 for z in [-45,-35,-25,-7,5]:
  if x==20 and z==-7:continue
  roof(x,z,rnd.uniform(4.4,6),rnd.uniform(5,8))
path([(2.25,27),(2.25,-49)],paper,25)
path([(14,-45),(14,12)],paper,22)
path([(2,-22.5),(14,-22.5)],ink,35);path([(2,-22.5),(14,-22.5)],'#f6d595',26)
path([(14,-13),(20,-13)],paper,26)
path([(-17,-9),(-13,-9),(-13,-17),(2,-17)],paper,14)
rect(100,-50,157,-4,'#d3be95',ink,6)
for x in (112,130):path([(x,-50),(x,-4)],ink,4)
path([(100,-27),(152,-27)],paper,31)
for x,z,w,l in [(110,-37,6,9),(110,-17,6,9),(121,-42,7,10),(121,-12,7,10),(137,-27,9,22),(151,-27,8,27),(63,-48,6,6)]:roof(x,z,w,l)
for x,z,s in [(-13,-58,'高巷 +6'),(-11,-37,'民居 +3'),(-4,-8.5,'客栈'),(1,10,'主街 +1'),(8,-29,'低滩'),(7,-18,'桥灯'),(21,-18,'东街'),(39,-43,'山溪'),(50,-54,'回望桥灯'),(74,-30,'山脊'),(65,8,'折返'),(112,-56,'寺院台地 +32'),(143,-27,'正殿'),(120,-27,'前院'),(87,-59,'北侧山林')]:label(x,z,s)
# Sight line from the pavilion to the actual lantern hook.
for k in range(0,32,2):
 path([(63+(3.98-63)*u/32,-48+24.42*u/32) for u in (k,k+1)],ink,3)
path(pts,paper,20);path(pts,rust,10)
for i in [1,3,5,7,9,11,13]:
 x,z=pts[i];u,v=pts[i+1];a,b=xy(.5*(x+u),.5*(z+v));r=math.atan2(v-z,u-x)
 g.polygon([(a+16*math.cos(q+r),b+16*math.sin(q+r)) for q in (0,2.4,-2.4)],rust)
for i in keys:badge(*xy(*pts[i]),i)
label(125,16,'寺院东界延至 X 164，预留外墙缓冲')
t(1910,274,'北',23,paper);g.polygon([(1910,304),(1896,352),(1910,343),(1924,352)],paper)
line([(116,997),(306,997)],ink,5)
for x in (116,211,306):line([(x,987),(x,1007)],ink,3)
t(211,969,'20 m',21)
line([(65,1090),(1983,1090)],ink)
legend(1150)
t(66,1310,'红线为上山动线，虚线为拟保留视线。建筑与山纹示意分区，路线按世界坐标等比绘制。',22,grey,'lm')
im.save(root/'01-plan.png')
page('2','从桥灯到山门','沿路线展开的纵断面     /     竖向放大 1.5 倍 · 单位为米')
def pp(x,y):return (118+10.6*x,904-15.9*y)
for z in range(0,36,5):
 a,b=pp(0,z)
 line([(a,b),pp(173,z)],'#cbcbb9',2)
 t(89,b,str(z),21,grey,'rm')
t(116,245,'标高 Y',21,grey,'lm')
p=[pp(x,y) for x,y in zip(d,h)]
g.polygon(p+[pp(d[-1],-2),pp(0,-2)],'#bbbea2')
for i in range(0,15):
 x,y=p[i]
 line([(x,y),(x,935)],'#949e89',2)
for i in [2,5,9,12]:
 x,y=p[i];u,v=p[i+1]
 g.rectangle((x,y,u,y+10),ink)
 if i==2:
  g.polygon([(x,y+10),((x+u)/2,927),(u,v+10)],paper)
  g.rectangle((x+18,910,u-18,928),water)
for i in range(0,161,20):
 a,b=pp(i,0)
 line([(a,936),(a,946)],ink)
 t(a,966,str(i),21)
line([(118,935),pp(d[-1],-2)],ink,3)
t(1975,966,'水平里程',21,grey,'rm')
# Pavilion and gateway silhouettes.
for i,w in [(5,82),(14,100)]:
 x,y=p[i];x+=40 if i==5 else 0
 for sign in [-1,1]:
  a=x+w*.33*sign
  line([(a,y),(a,y-48)],ink,6)
 g.polygon([(x-w*.66,y-53),(x-w*.4,y-54),(x-w*.23,y-75),(x+w*.23,y-75),(x+w*.4,y-54),(x+w*.66,y-53),(x+w*.47,y-44),(x-w*.47,y-44)],ink)
for i in [3,4,7,8,9,11,12]:
 x,y=p[i]
 for dx,ht in [(-25,54),(-10,87),(14,63)]:
  g.polygon([(x+dx-15,y-12),(x+dx,y-ht),(x+dx+14,y-12)],'#779080')
line(p,paper,15);line(p,rust,8)
for i,dy in zip(keys,[111,172,229,178,165,178,145,141]):
 x,y=p[i];line([(x,y),(x,y-dy)],grey,2)
 g.ellipse((x-8,y-8,x+8,y+8),rust,paper,2)
 badge(x,y-dy,i)
 t(x,y-dy-48,rows[i]['name'],24,ink,b=True)
 t(x,y-dy+46,f'+{h[i]:g}',22,rust)
for x,z,txt in [(60,5,'+13  亭前歇脚'),(97,10,'+19  进入坟地'),(119,15,'+22  临崖缓行'),(149,21,'+27  照壁转向')]:
 a,b=pp(x,z);t(a,b,txt,22,ink)
t(68,1018,'水平展开 166.9 m      /      三维折线 171.0 m      /      净爬升 31.5 m      /      末段 14 m 升高 5 m',26,rust,'lm',True)
line([(65,1060),(1983,1060)],ink,2)
for j,(a,b) in enumerate([('01    溪桥','桥面保持水平，过桥后进竹林。'),('02    半山','停步可见桥灯，转过山脊后遮断视线。'),('03    旧寺','照壁后接两段石阶，中间留休息平台。')]):
 x=70+650*j;t(x,1124,a,30,ink,'lm',True);t(x,1187,b,24,grey,'lm')
t(68,1295,'标高为拟建路面。折线连接设计控制点，实际踏步与坡道将在灰盒阶段细分。',22,grey,'lm')
im.save(root/'02-profile.png')
