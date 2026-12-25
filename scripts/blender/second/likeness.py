"""Measured front-sheet landmarks, garment sections and head silhouettes for version 6."""
from math import sin, cos, pi, exp
from mathutils import Vector
import numpy as np

# Face breadth at jaw, cheek, temple. Local depth multiplier for facial relief.
FACES = {
    "shen-zhao": (.97,.98,.98,.75), "keeper": (1.26,1.07,.99,.71),
    "ferry-worker": (.98,1.02,1,.81), "paper-artisan": (.9,1.01,1.07,.44),
    "temple-keeper": (.81,1.00,1,.84), "scholar": (.85,.98,1,.53),
    "physician": (.92,1.02,1,.7), "butcher": (1.11,1,.96,.77),
    "elder": (.87,.98,.99,.76), "trader": (1.25,1.05,1.02,.68),
    "embroiderer": (.90,1.01,1.06,.44),
}
# Wrist, cuff, bottom of shirt/skirt, trouser binding, ankle centre and hand pitch.
LANDMARKS = {
    "shen-zhao": ((212,448),(183,441,41),(654,130),780,62,.57),
    "keeper": ((216,444),(193,397,42),(824,150),917,73,.48),
    "ferry-worker": ((211,445),(154,341,35),(574,114),769,73,.54),
    "paper-artisan": ((199,430),(175,407,32),(907,158),945,26,.65),
    "temple-keeper": ((215,448),(178,437,54),(831,135),895,66,.53),
    "scholar": ((208,435),(168,464,53),(946,132),949,53,.59),
    "physician": ((205,449),(159,376,32),(722,121),801,64,.58),
    "butcher": ((222,454),(168,338,45),(752,166),807,96,.36),
    "elder": ((203,452),(179,433,36),(897,145),931,46,.52),
    "trader": ((221,468),(196,460,47),(960,192),932,76,.37),
    "embroiderer": ((202,432),(176,413,34),(945,169),950,28,.62),
}


def profile(key,p):
    wrist,cuff,hem,pants,ankle,_=LANDMARKS[key]
    return p._replace(wrist=wrist,cuff=cuff,hem=hem,pants=pants,ankle=ankle)


def sculpt(a,q,k,key):
    jaw,cheek,temple,relief = FACES[key]
    x,y,z=a.T
    width=np.interp(z,[1.39,1.465,1.49,1.545,1.59,1.645,1.71],
                    [.8,.81,jaw,cheek,cheek,temple,temple])
    ear=np.clip((abs(x)-.067)/.016,0,1)*np.clip(1-abs(z-1.57)/.048,0,1)
    q[:,0]*=width + ear*(.04 if key=="temple-keeper" else -.045)
    # Retain the anatomical side profile; reduce the double shadows from painted eye sockets.
    mask=np.clip((-y-.086)/.043,0,1)*np.clip(1-abs(x)/.073,0,1)**.45
    mask*=np.clip((z-1.475)/.03,0,1)*np.clip((1.665-z)/.038,0,1)
    smooth=-.138 + .024*(x/.065)**2
    q[:,1]+=k*mask*(smooth-y)*(1-relief)
    q[:,1]+=k*.012*np.clip((z-1.45)/.075,0,1)
    return q


def sections(alpha,p):
    # Extract the contiguous centre panel below the separated sleeves. Ignore
    # the neighbouring rear view, hanging props, and the split below a short robe.
    rows=[]
    for y in range(p.waist[0]-25,p.hem[0]-15,3):
        strip=alpha[y,p.front-226:p.front+227]>.53
        runs=np.flatnonzero(np.diff(np.r_[0,strip,0])).reshape(-1,2)-226
        for left,right in runs:
            if left<0<right:
                rows.append((y,min(-left,right),max(-left,right)))
    return np.array(rows)


def cut(key,p,guide,y,rx):
    if y<p.waist[0]-17:
        return rx
    inner,outer=[np.interp(y,guide[:,0],guide[:,j]) for j in (1,2)]
    width=(inner*.66+outer*.34) if outer-inner<15 else inner
    if abs(width-rx)>rx*.24 or y>p.hem[0]-28:
        return rx
    strength=.8*min(1,(y-p.waist[0]+17)/21,(p.hem[0]-28-y)/25)
    if key in ("trader","physician","butcher","scholar") and y<p.waist[0]+185:
        strength*=.18
    return rx+(width-rx)*strength


def leg_section(alpha,p,side,y,axis,r):
    if y < p.hem[0]+8:
        return axis,r
    strip=alpha[int(y),p.front+side*np.arange(1,183)]>.52
    spans=np.flatnonzero(np.diff(np.r_[0,strip,0])).reshape(-1,2)+1
    viable=[(l,h) for l,h in spans if l>=2 and h-l>=14 and l-9<=axis<=h+9]
    if not viable:return axis,r
    l,h=max(viable,key=lambda s:s[1]-s[0])
    return .12*axis+.88*(l+h)/2, .12*r+.88*(h-l)/2


def collar(key,p,a,y,depth):
    # Slightly raised bias binding, overlapping sash and garment folds.
    waist=p.waist[0]
    front=max(0,cos(a))
    lift=0
    if p.neck<=y<waist-18 and key not in ("elder","butcher"):
        pos=sin(a)
        lapel=.39-.0061*(y-p.neck)
        lift=3.2*exp(-((pos-lapel)/.088)**2)*front
    if abs(y-waist)<21:
        lift+=3.2+1.6*sin(.37*(y-waist)+2*sin(a))
    return depth+lift


def headdress(key,p,point,tube):
    # Irregular folded hats, trailing ties and cloth bands, measured from the sheets.
    shapes={
        "shen-zhao":[(16,32,46),(21,39,52),(31,43,58),(46,49,61),(64,51,65),(68,42,63),(77,41,60)],
        "scholar":[(14,34,44),(19,39,57),(38,41,62),(49,47,65),(57,41,61),(72,39,58)],
        "trader":[(6,15,30),(12,44,49),(22,57,57),(36,68,63),(49,70,68),(60,65,69),(68,56,66),(86,55,66)],
        "elder":[(17,4,4),(20,23,23),(27,38,43),(38,49,56),(53,56,62),(73,60,66),(94,58,63),(109,55,56)],
        "butcher":[(46,39,57),(51,46,61),(61,49,64),(72,50,62),(77,48,59)]
    }
    if key not in shapes:return False
    rows=[]
    for y,r,d in shapes[key]:
        def layer(a,y=y,r=r,d=d):
            v=(y-shapes[key][0][0])/(shapes[key][-1][0]-shapes[key][0][0])
            lump=1+.046*sin(5*a+v*4)+.025*cos(7*a-3*v)
            center=cos(a)
            lift=(39 if key=="elder" else 7)*max(0,center)**2*v**2
            yy=y-lift+2.2*sin(3*a+v*3)
            if key=="elder":yy+=v*3
            if key=="shen-zhao":yy+=6*sin(a)*sin(6*v)
            return point(r*sin(a)*lump,yy,-14-d*center*lump),{5:1}
        rows.append(layer)
    rows.insert(0,lambda a:(point(.1*sin(a),shapes[key][0][0],-14-.1*cos(a)),{5:1}))
    tube("Cap",rows,48)
    if key in ("trader","butcher"):
        for side in ([-1,1] if key=="trader" else [1,2]):
            rows=[]
            for t in (0,.2,.45,.72,.9,1):
                def tail(a,t=t,side=side):
                    if key=="trader":
                        x=side*(39+18*t)
                        y=69+105*t+5*sin(a)*t
                        r=12+4*t
                    else:
                        x=39+side*27*t
                        y=65+(104-17*side)*t+6*sin(a)
                        r=8*(1-.7*t**6)
                    return point(x+r*sin(a),y,26+10*sin(t*4)-6*cos(a)),{5:1}
                rows.append(tail)
            tube("Kerchief tail",rows,20)
    return True


def details(key,p,point,tube,material):
    def strand(label,stations,mat=None,group=5,n=16):
        rows=[]
        for x,y,d,r,ry in stations:
            rows.append(lambda a,x=x,y=y,d=d,r=r,ry=ry:
                (point(x+r*sin(a),y,d-ry*cos(a)),{group:1}))
        tube(label,rows,n,mat)

    # Hair shell wraps the crown, leaving forehead and temples open.
    if key in ("paper-artisan","embroiderer","ferry-worker","keeper","physician","butcher"):
        radius,top,fringe={
            "paper-artisan":(48,28,56), "embroiderer":(49,40,77),
            "ferry-worker":(46,39,76), "keeper":(50,47,72),
            "physician":(46,39,74), "butcher":(48,29,54)
        }[key]
        rows=[]
        for t in (.001,.03,.075,.135,.22,.34,.49,.67,.8,.92,1,1.04):
            def hair(a,t=t):
                c=cos(a)
                sweep=1-max(0,c)**1.55
                end=fringe+(p.eye+12-fringe)*sweep+17*max(0,-c)
                if key in ("keeper","physician","ferry-worker","butcher"):
                    end-=11*max(0,c)*sin(a*2)**2+4
                r=sin(min(1,t**.54*1.22)*pi/2)*(1+.009*cos(12*a))
                r*=1-max(0,t-.76)*(.32+.18*sweep)
                if t>1:r*=.81
                return point(radius*sin(a)*r,top+(end-top)*t,-13-(58 if c>0 else 64)*r*c),{5:1}
            rows.append(hair)
        tube("Hair crown",rows,48)
    if key in ("paper-artisan","embroiderer","ferry-worker","physician","scholar","shen-zhao"):
        ink=material("Loose hair",(.034,.022,.018) if key!="physician" else (.092,.074,.063))
        for s in (-1,1):
            x=s*p.radius*.84
            strand("Temple lock",[(x,p.eye-22,-38,3.2,4),(x*1.04,p.eye,-43,2.1,2.5),
                (x,p.eye+16,-41,1.35,1.7),(x*.84,p.chin-20,-34,.2,.3)],ink)
            strand("Wisp",[(x,p.eye-13,-26,1.6,2),(x*1.09,p.eye+4,-27,.95,1.4),
                (x,p.eye+19,-22,.16,.18)],ink,n=8)
    if key=="shen-zhao":
        strand("Chin tuft",[(2,137,-68,10,8),(2,145,-74,12,9),(3,157,-73,7,7),(4,169,-68,.2,.2)])
    if key=="keeper":
        for side in (-1,1):
            strand("Whisker",[(side*9,134,-74,3,4),(side*18,144,-73,5,5),
                (side*24,155,-67,3.4,3),(side*23,168,-61,.2,.2)])
    if key=="elder":
        rows=[]
        for t in (0,.09,.27,.5,.72,.95,1,1.02):
            def cape(a,t=t):
                side=abs(sin(a))
                rx=np.interp(t,[0,.25,.6,1],[29,62,97,145])
                d=np.interp(t,[0,.25,.6,1],[38,69,90,102])
                hem=214+76*side**1.7+35*max(0,-cos(a))
                return point(rx*sin(a)*(1+.025*sin(11*a)*t),159+(hem-159)*t,
                             -d*cos(a)*(1+.014*cos(17*a))),{3:1}
            rows.append(cape)
        tube("Coat mantle",rows,64)
    if key=="temple-keeper":
        wood=material("Prayer beads",(.108,.047,.023))
        for i in range(23):
            t=(i-11)/11
            x=49*sin(1.47*t)
            y=319-155*(1-cos(1.47*t))
            d=-86+42*t*t
            strand("Bodhi",[(x,y+dy,d,r,r) for dy,r in
                    [(-7,.4),(-5,5),(0,7),(5,5),(7,.4)]],wood,3,12)


def painted_arms(body,p,unit,pixels,visible):
    # Smooth swatches sampled along each arm. Avoid discontinuous cross-finger
    # projection and any base-colour changes on the head.
    mesh=body.data
    layer=mesh.color_attributes.new(name="Skin",type="FLOAT_COLOR",domain="POINT")
    colors=np.ones((len(mesh.vertices),4),dtype="f")
    flesh=mesh.materials[1]
    tree=flesh.node_tree
    shader=tree.nodes.get("Principled BSDF")
    node=tree.nodes.new("ShaderNodeVertexColor")
    node.layer_name="Skin"
    tree.links.new(node.outputs[0],shader.inputs[0])
    for sign in (-1,1):
        xx=np.arange(130,min(254,p.front-1))
        bands=[]
        for y in range(p.cuff[1]-8,p.wrist[1]+82,2):
            rgb=pixels[y,p.front+sign*xx]
            r,g,b,a=rgb.T
            center=np.interp(y,[p.cuff[1],p.wrist[1],p.wrist[1]+77],
                             [p.cuff[0]+6,p.wrist[0],p.wrist[0]+26])
            clean=(a>.95)&(r>g*1.18)&(g>b*1.09)&(g>r*.25)&(r>.106)&(b>.025)&(abs(xx-center)<23)
            if clean.sum()>6:
                bands.append([y,*np.median(rgb[clean,:3],axis=0)])
        if not bands:
            raise ValueError("Missing skin samples")
        samples=np.asarray(bands)
        base=np.median(samples[:,1:],axis=0)
        for i in visible:
            v=mesh.vertices[i].co
            if sign*v.x<.18:continue
            y=p.sole-v.z/unit
            influence=np.exp(-((samples[:,0]-y)/15)**2)
            tint=(influence@samples[:,1:])/max(1e-12,influence.sum())
            shade=.93+.065*cos(v.y/unit*.17)+.025*sin(y*.24+v.x/unit*.10)
            colors[i,:3]=np.clip((base*.68+tint*.32)*shade,0,1)
    colors[:,:3]=np.power(colors[:,:3],1.84)
    layer.data.foreach_set("color",colors.ravel())


def shoulder_line(obj,alpha,p,unit):
    # Fit outer shoulder slope to the painted outline, without cutting the armhole.
    top=p.shoulder[1]-36
    end=p.cuff[1]-48
    if end<=top:return
    vs=obj.data.vertices
    for sg in (-1,1):
        edges=[]
        for y in range(top-16,end+28):
            row=alpha[y,p.front+sg*np.arange(235)]>.53
            idx=np.flatnonzero(row)
            edges.append(idx[-1] if len(idx) else 0)
        grid=np.arange(top-16,end+28)
        pts=np.array([[sg*v.co.x/unit,p.sole-v.co.z/unit] for v in vs])
        bound=np.zeros_like(grid,dtype=float)
        for e in obj.data.edges:
            (x,y),(u,z)=pts[list(e.vertices)]
            if max(x,u)<32 or max(y,z)<top-16 or min(y,z)>end+27 or abs(z-y)<.001:continue
            a=max(0,int(np.ceil(min(y,z)-grid[0])))
            b=min(len(grid),int(np.floor(max(y,z)-grid[0]))+1)
            if b>a:
                bound[a:b]=np.maximum(bound[a:b],x+(u-x)*(grid[a:b]-y)/(z-y))
        delta=np.convolve(np.clip(np.array(edges)-bound,-15,12),np.ones(17)/17,mode="same")
        for v,(x,y) in zip(vs,pts):
            if top<y<end and x>30:
                outer=np.interp(y,grid,bound)
                weight=np.clip((x-outer+46)/46,0,1)*min(1,(y-top)/21,(end-y)/26)
                v.co.x+=sg*unit*weight*np.interp(y,grid,delta)*.85
    obj.data.update()
