"""Build the east-bank route, bamboo ravine and retaining terrace for Gui Deng Town."""
import math
from pathlib import Path
import random
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from temple_hillside_vegetation import PALETTE as DETAIL_PALETTE, build_natural_detail


assets, source = map(Path, sys.argv[sys.argv.index("--") + 1:])
assets.mkdir(parents=True, exist_ok=True)
source.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.name = "归灯镇 · 寺院山径"
scene.unit_settings.system = "METRIC"
rng = random.Random(16221)
palette = {
    "earth": "686147 756953 6c614b 7d7059 645b46",
    "moss": "535d3e 64694a 585e41 77734e",
    "trail": "99856a 8b785e 938066 9c886c",
    "bed": "555a50 53544b 616153 696657",
    "rock": "626a68 555c58 6d7067 777a71 505958",
    "stone": "777b71 686f66 888579 807e6f",
    "wood": "695344 58483a 78604a 5a4d3d",
    "bamboo": "547045 6a8052 637949 495d38",
    "node": "859363 73845a 9a9b6c",
    "leaf": "455b39 526944 627951 6d8156 526c45",
    "water": "304e55",
}
materials = {}
for key,codes in (palette | DETAIL_PALETTE).items():
    materials[key] = []
    for i,code in enumerate(codes.split()):
        values = [int(code[j:j+2],16)/255 for j in (0,2,4)]
        rgb = tuple(v/12.92 if v<.04045 else ((v+.055)/1.055)**2.4 for v in values)
        mat = bpy.data.materials.new(f"{key}_{i}")
        mat.diffuse_color = (*rgb,1)
        mat.roughness = .85 if key != "water" else .23
        materials[key].append(mat)


class Surface:
    def __init__(self):
        self.verts = []
        self.faces = []
        self.style = []

    def add(self, points, faces, key):
        start = len(self.verts)
        self.verts.extend(points)
        self.faces.extend(tuple(start+i for i in face) for face in faces)
        self.style.extend([rng.choice(materials[key])]*len(faces))

    def flat(self, points, key):
        order = list(range(len(points)))
        a,b,c = map(Vector,points[:3])
        if (b-a).cross(c-a).z < 0:
            order.reverse()
        self.add(points,[order],key)

    def box(self, center, sizes, key, chamfer=0, angle=0):
        x,y,z = center
        a,b,h = (v/2 for v in sizes)
        bevel = min(chamfer,a*.9,b*.9)
        contour = [(-a,-b),(a,-b),(a,b),(-a,b)]
        if bevel:
            contour = [(-a+bevel,-b),(a-bevel,-b),(a,-b+bevel),(a,b-bevel),
                       (a-bevel,b),(-a+bevel,b),(-a,b-bevel),(-a,-b+bevel)]
        c,s = math.cos(angle),math.sin(angle)
        ring = [(x+c*u-s*v,y+s*u+c*v) for u,v in contour]
        n = len(ring)
        self.add([(x,y,level) for level in (z-h,z+h) for x,y in ring],
                 [list(range(n))[::-1],list(range(n,n*2))] +
                 [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],key)

    def rod(self,start,end,r0,r1,key,sides=6):
        a,b = Vector(start),Vector(end)
        axis = (b-a).normalized()
        ref = Vector((0,0,1)) if abs(axis.z)<.92 else Vector((0,1,0))
        u = axis.cross(ref).normalized()
        v = axis.cross(u)
        points = [p+r*(u*math.cos(i*math.tau/sides)+v*math.sin(i*math.tau/sides))
                  for p,r in ((a,r0),(b,r1)) for i in range(sides)]
        self.add(points,[list(range(sides))[::-1],list(range(sides,2*sides))]+
                 [(j,(j+1)%sides,(j+1)%sides+sides,j+sides) for j in range(sides)],key)

    def object(self,name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts,[],self.faces)
        slots = {m:i for i,m in enumerate(dict.fromkeys(self.style))}
        for mat in slots:
            mesh.materials.append(mat)
        for poly,mat in zip(mesh.polygons,self.style,strict=True):
            poly.material_index = slots[mat]
        if mesh.validate():
            raise ValueError(f"Invalid shape {name}")
        mesh.update()
        obj = bpy.data.objects.new(name,mesh)
        scene.collection.objects.link(obj)
        return obj


# Blender world XY maps to Godot X,-Z. Keep the existing stone bridge and town layout.
stations = [(18.5,13.12,-.015),(23,13.12,-.01),(27,13.12,.04),(32,13.27,.12),
            (35,14.06,.18),(36.72,15.70,.22),(43.95,15.70,.25),
            (48,17.55,.77),(52,19.63,1.53),(56.5,22.36,2.28),(61.25,24.45,3.29),
            (65,25.53,4.16),(68.50,27,4.80),(74,27,4.80)]


def interpolate(x, keys):
    for (x0,v0),(x1,v1) in zip(keys, keys[1:]):
        if x <= x1:
            return v0 + (v1-v0)*max(0,(x-x0)/(x1-x0))
    return keys[-1][1]


route_y = [(x,y) for x,y,z in stations]
route_h = [(x,z) for x,y,z in stations]


def creek(y):
    return 39.90 + 1.46*math.sin(y*.20) + .66*math.sin(y*.39+1.5)


def west_border(y):
    return 24.2 - 5.65*max(0,1-abs(y-13.15)/5.5)


def terrain_height(x,y):
    center = interpolate(x,route_y)
    distance = abs(y-center)
    rolling = max(0,min(1,(distance-1.40)/7.1))
    shelf = interpolate(x,[(18,0),(24,.065),(43,.25),(53,1.02),(62,1.97),(68.45,2.81)])
    base = interpolate(x,route_h)
    rough = (.17*math.sin(x*.44+y*.55) + .18*math.cos(y*.39-x*.19))
    height = base*(1-rolling*.84) + shelf*rolling*.84 + rolling*rough
    height *= min(1,max(0,(x-west_border(y))*.56)) if x<26 else 1
    river_distance = abs(x-creek(y))
    if river_distance < 1.41:
        return -.92+.16*(river_distance/1.41)**2
    if river_distance < 2.75:
        t = (river_distance-1.41)/1.34
        return -.76+(height+.76)*t
    return height


# Conform overlays and plants to the exact piecewise-linear terrain triangles.
x_count,y_count = 81,96
ys = [-7+64*j/y_count for j in range(y_count+1)]
coords = []
for y in ys:
    x0=west_border(y)
    xs = [x0+(68.50-x0)*i/x_count for i in range(x_count+1)]
    coords.append([(x,y,terrain_height(x,y)) for x in xs])


def height_on_mesh(x,y):
    j=max(0,min(y_count-1,int((y+7)*y_count/64)))
    b=(y-ys[j])/(ys[j+1]-ys[j])
    x0=(1-b)*coords[j][0][0]+b*coords[j+1][0][0]
    u=(x-x0)/(68.50-x0)*x_count
    i=max(0,min(x_count-1,math.floor(u)))
    a=max(0,min(1,u-i))
    p,q,r,s = coords[j][i][2],coords[j][i+1][2],coords[j+1][i+1][2],coords[j+1][i][2]
    if a>=b:
        return p*(1-a)+q*(a-b)+r*b
    return p*(1-b)+s*(b-a)+r*a


for band in range(0,y_count,12):
    geom = Surface()
    for j in range(band,min(y_count,band+12)):
        for i in range(x_count):
            a,b,c,d=coords[j][i],coords[j][i+1],coords[j+1][i+1],coords[j+1][i]
            x,y,z = [(a[k]+b[k]+c[k]+d[k])/4 for k in range(3)]
            disturbed = abs(y-interpolate(x,route_y)) < 1.63
            color = "bed" if z<-.29 else ("trail" if disturbed else ("moss" if rng.random()<.28 else "earth"))
            geom.add([a,b,c,d],[(0,1,2),(0,2,3)],color)
        if band in (0,84):
            edge = j == 0 or j == y_count-1
            if edge:
                row = coords[0 if j == 0 else y_count]
                for a,b in zip(row,row[1:]):
                    geom.add([a,b,(b[0],b[1],-1.12),(a[0],a[1],-1.12)],[(0,1,2,3)],"earth")
    geom.object(f"Ground_{band//12:02d}")

trail = Surface()
for start,end in ((19.15,36.72),(43.95,68.50)):
    n=math.ceil((end-start)/.42)
    surface = []
    for i in range(n+1):
        x=start+(end-start)*i/n
        y=interpolate(x,route_y)
        width=1.25+.21*math.sin(x*1.34)+.11*math.sin(x*2.92)
        surface.append([(x,v,height_on_mesh(x,v)+.027) for v in (y-width,y,y+width)])
    for row,nxt in zip(surface,surface[1:]):
        for i in range(2):
            a,b,c,d=row[i],nxt[i],nxt[i+1],row[i+1]
            trail.add([a,b,c,d],[(0,1,2),(0,2,3)],"trail")
trail.object("HillsideTrail")

water = Surface()
for index in range(112):
    y0,y1 = -7+64*index/112, -7+64*(index+1)/112
    water.flat([(creek(y0)-2.12,y0,-.36),(creek(y0)+2.12,y0,-.36),
                (creek(y1)+2.12,y1,-.36),(creek(y1)-2.12,y1,-.36)],"water")
water.object("CreekWater")

bridge = Surface()
bridge_floor = Surface()
bridge_y = 15.70
bounds=(36.65,37.50,43.08,44.10)
heights=(.22,.44,.44,.26)
for a,b,ha,hb in zip(bounds,bounds[1:],heights,heights[1:]):
    bridge_floor.flat([(a,bridge_y-1.31,ha),(b,bridge_y-1.31,hb),
                       (b,bridge_y+1.31,hb),(a,bridge_y+1.31,ha)],"wood")
    count=math.ceil((b-a)/.23)
    for i in range(count):
        x=a+(b-a)*(i+.5)/count
        h=ha+(hb-ha)*(x-a)/(b-a)
        bridge.box((x,bridge_y,h-.045),((b-a)/count-.012,2.72,.09),"wood",.025)
for side in (-1,1):
    y=bridge_y+side*1.24
    for x in (37.38,39.05,41.20,43.26):
        h=interpolate(x,list(zip(bounds,heights)))
        bridge.box((x,y,h+.40),(.14,.16,.84),"wood",.025)
        bridge.box((x,y,h+.84),(.23,.25,.10),"stone",.019)
    bridge.rod((37.35,y,1.12),(43.29,y,1.10),.066,.066,"wood",5)
    bridge.rod((37.35,y,.82),(43.29,y,.81),.05,.05,"wood",5)
    bridge_floor.add([(37.25,y,.4),(43.38,y,.4),(43.38,y,1.20),(37.25,y,1.20)],[(0,1,2,3)],"wood")
for x in (37.05,43.69):
    for i in range(3):
        bridge.box((x,bridge_y,-.52+i*.28),(.80,2.87,.28),"stone",.08)
bridge.object("CreekFootbridge")
bridge_floor.object("Collision_Footbridge")

stone = Surface()
wall_collision = Surface()
# The raised floor of the rotated temple occupies x=68.50..131.50, y=3..51.
stone.box((99.98,27,4.31),(63.02,48.16,.54),"rock",.28)
for side in (-1,1):
    west_end = 24.98 if side < 0 else 51
    west_start=3 if side<0 else 29.02
    for i in range(14):
        y=west_start+(west_end-west_start)*(i+.5)/14
        toe=terrain_height(68.08,y)-.12
        top=4.63
        stone.box((68.39,y,(toe+top)/2),(.82,(west_end-west_start)/14,top-toe),"rock",.083)
        blocks=max(2,math.ceil((top-toe)/.38))
        for j in range(blocks):
            z=toe+(top-toe)*(j+.5)/blocks
            stone.box((67.99+.045*j,y+.07*(j%2),z),(.28,(west_end-west_start)/14-.044,(top-toe)/blocks-.019),
                      "stone",.048)
    wall_collision.add([(68.02,west_start,-1),(68.02,west_end,-1),
                        (68.02,west_end,4.81),(68.02,west_start,4.81)],[(0,1,2,3)],"rock")
for x in (68.28,69.13,70.35,71.65,72.90):
    for i in range(4):
        y=25.47+i*1.02
        stone.box((x,y,4.793),(1.05,.98,.067),"stone",.06)
for y,sign in ((2.87,-1),(51.13,1)):
    for i in range(23):
        x=68.95+i*2.72
        stone.box((x,y,2.51),(2.7,1.04,4.45),"rock",.20)
        for row in range(7):
            stone.box((x+(row%2)*.05,y+sign*.49,.63+row*.60),(2.57,.27,.57),"stone",.07)
for i in range(18):
    y=3.6+i*2.67
    stone.box((131.49,y,2.62),(.91,2.65,4.19),"rock",.11)
stone.object("RaisedStoneTerrace")
wall_collision.object("Collision_RetainingWalls")

# Transition collision fills the small gap at the exact joint with the temple kit.
transition = Surface()
transition.flat([(68.47,25,4.80),(75.6,25,4.80),(75.6,29,4.80),(68.47,29,4.80)],"stone")
transition.object("Collision_TerraceEntry")

stones = Surface()
grass = Surface()
for i in range(530):
    x,y=rng.uniform(23,67.8),rng.uniform(-5.5,55)
    if x < west_border(y)+.35:
        continue
    z=height_on_mesh(x,y)
    across=abs(y-interpolate(x,route_y))
    stream_dist=abs(x-creek(y))
    if across < 1.33 and rng.random() < .93:
        continue
    if stream_dist<3.6 or i%12 == 0:
        radius=rng.uniform(.08,.30 if across < 1.9 else .68)
        h=radius*rng.uniform(.46,.91)
        stones.box((x,y,z+h*.28),(2*radius,1.47*radius,h),"rock",radius*.33,rng.random()*math.tau)
    elif i%3:
        for blade in range(rng.randint(3,8)):
            a,b=x+rng.uniform(-.19,.19),y+rng.uniform(-.19,.19)
            w,h=rng.uniform(.015,.043),rng.uniform(.08,.33)
            grass.add([(a-w,b,z),(a+w,b,z),(a+rng.uniform(-.12,.12),b+.08,z+h)],[(0,1,2)],"leaf")
stones.object("CreekStones")
grass.object("BanksideGrass")

def bamboo_cluster(seed, name):
    local = random.Random(seed)
    g = Surface()
    for stalk in range(7):
        x,y=local.uniform(-.74,.74),local.uniform(-.65,.65)
        height=local.uniform(3.45,5.92)
        lean_x,lean_y=local.uniform(-.55,.68),local.uniform(-.42,.56)
        stem_r=local.uniform(.043,.073)
        def point(t):
            return x+lean_x*t*t,y+lean_y*t*t,height*t
        for step in range(9):
            a,b=step/9,(step+1)/9
            g.rod(point(a),point(b),stem_r*(1-a*.52),stem_r*(1-b*.52),"bamboo",6)
            if step:
                g.rod(point(a-.006),point(a+.008),stem_r*(1-a*.50)*1.11,stem_r*(1-a*.50)*1.07,"node",6)
        for branch in range(7):
            t=.53+.056*branch
            start=Vector(point(t))
            rad=local.uniform(.38,.93)
            angle=local.uniform(0,math.tau)
            delta=Vector((math.cos(angle)*rad,math.sin(angle)*rad,local.uniform(.12,.40)))
            g.rod(start,start+delta,.021,.009,"bamboo",5)
            for j in range(5):
                at=start+delta*(.28+j*.15)
                a=angle+(.57 if j%2 else -.68)
                reach=local.uniform(.17,.39)
                direction=Vector((math.cos(a),math.sin(a),.16 if j%2 else -.18))
                mid=at+direction*reach*.58
                cross=Vector((-direction.y,direction.x,.16))*.055
                tip=at+direction*reach
                g.add([at,mid-cross,tip,mid+cross,mid+Vector((0,0,.024))],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],"leaf")
    return g.object(name)

variants = [bamboo_cluster(618+i*83,f"BambooTemplate{i}") for i in range(3)]
clump_points = []
for x,y in ((26.7,10.29),(27.2,16.0),(29.4,10.25),(30.65,15.55),(32.2,10.93),(32.8,16.48),
            (34.6,12.12),(35.13,17.88),(44.6,12.47),(45.42,19.2),(46.93,13.18),(47.44,21.04),
            (49.65,15.30),(50.11,22.94),(52.13,16.65),(53.0,24.77),(55.0,18.6),(55.03,25.78),
            (57.55,19.33),(58.5,26.43),(60.39,21.26),(61.16,27.50),(63.0,22.63),(63.70,28.97),
            (65.39,23.52),(66.18,30.15)):
    clump_points.append((x,y))
for i in range(65):
    x,y=rng.uniform(26,66),rng.uniform(-1,51)
    if abs(y-interpolate(x,route_y))<4.4 or abs(x-creek(y))<2.9:
        continue
    if min((math.hypot(x-a,y-b) for a,b in clump_points),default=4.1)<2.55:
        continue
    clump_points.append((x,y))
for i,(x,y) in enumerate(clump_points):
    model=bpy.data.objects.new(f"BambooClump_{i:02d}",variants[i%3].data)
    scene.collection.objects.link(model)
    model.location=(x,y,height_on_mesh(x,y)-.10)
    model.rotation_euler.z=rng.random()*math.tau
    s=rng.uniform(.77,1.14)
    model.scale=(s,s,s)
for model in variants:
    bpy.data.objects.remove(model,do_unlink=True)

def scenery_height(x,y):
    return height_on_mesh(x,y) if x < 68.5 else 4.80


build_natural_detail(Surface, scenery_height, lambda x: interpolate(x,route_y), creek)

guides = Surface()
for x,y,z,h in ((20.75,11.66,0,2.10),(36.48,14.42,.23,1.64),(72.64,25.1,4.80,1.98),(13.55,13.62,0,1.75)):
    guides.box((x+.22,y,z+.08),(.33,.31,.16),"stone",.04)
    guides.box((x+.22,y,z+h/2),(.112,.115,h),"wood",.023)
    guides.box((x+.04,y,z+h-.065),(.53,.105,.11),"wood",.018)
guides.box((20.73,11.88,1.53),(.15,1.13,.39),"wood",.035)
guides.box((13.55,13.62,1.45),(1.10,.16,.40),"wood",.033)
guides.object("TrailSignsAndLampPosts")

for name,position in {
    "TownTurn": (12.25,13.11,.03), "EastbankTrailhead": (20.62,13.12,.04),
    "CreekWest": (35.6,15.13,.23), "CreekCrossing": (40.2,15.70,.44),
    "SlopeFoot": (46.45,16.88,.52), "UpperLanding": (68.70,27.0,4.81),
}.items():
    marker=bpy.data.objects.new(name,None)
    scene.collection.objects.link(marker)
    marker.location=position
    marker.empty_display_size=.3

bpy.ops.export_scene.gltf(filepath=str(assets/"temple-hillside.glb"),export_format="GLB",
                          export_animations=False,export_cameras=False,export_lights=False)
for obj in scene.objects:
    if obj.name.startswith("Collision_"):
        obj.hide_set(True)
        obj.hide_render = True
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(source),compress=True)
print(f"{len(clump_points)} bamboo clumps; temple entrance elevated 4.80 m")
