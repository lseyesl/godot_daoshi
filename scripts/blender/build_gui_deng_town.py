"""Build editable town geometry, modules, Godot scene recipes and review images."""
import bpy
import json
import math
import random
import sys
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(sys.argv[sys.argv.index("--") + 1])
REVIEW = Path(sys.argv[sys.argv.index("--") + 2])
OUT.mkdir(parents=True, exist_ok=True)
REVIEW.mkdir(parents=True, exist_ok=True)
EXPANSION = "--expansion" in sys.argv
if EXPANSION:
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import gui_deng_expansion

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
randomizer = random.Random(48017)
palette = {
    "lime": ["a69c86","b2a791","a49b85","bdb19d"], "lime_dark": ["827b68","928773"],
    "timber": ["403029","4b362c","503d34","554134"], "wood": ["634e3e","554436","705947","5d4737"],
    "tile": ["373f49","48515b","4b525a","3f4752","515963","41494e"],
    "stone": ["61615b","666561","77746b","5c5d58","6e6b60"],
    "paving": ["5f6465","6c706e","64686a","777972","555b5d","686961","737774"],
    "soil": ["474637","504b38","595542"], "grass": ["474d31","545a39","666647","5c6442"],
    "moss": ["52583a","4c563c","666842"], "shadow": ["272625"],
    "glass": ["52473b","6c5a40","65533b"], "metal": ["765936","453e37"],
    "water": ["294452","304c57","294855"], "ripple": ["55717b","465f6a"],
    "paper": ["d6b980","c19255"], "fabric": ["706254","837460","6a5e59"],
    "amber": ["e6a34e"],
}

if EXPANSION:
    palette.update(gui_deng_expansion.PALETTE)


def linear(s):
    u = int(s, 16)/255
    return u/12.92 if u < .04045 else ((u+.055)/1.055)**2.4

materials = {}
for key, colors in palette.items():
    for index, color in enumerate(colors):
        name = f"{key}_{index}"
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        mat.use_backface_culling = False
        rgba = tuple(linear(color[i:i+2]) for i in (0,2,4)) + (1,)
        mat.diffuse_color = rgba
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = rgba
        shader.inputs["Roughness"].default_value = .28 if key == "water" else .91
        if key == "amber":
            shader.inputs["Emission Color"].default_value = rgba
            shader.inputs["Emission Strength"].default_value = 1.3
        materials[name] = mat

class Geometry:
    def __init__(self):
        self.vertices, self.faces, self.colors, self.bounds = [], [], [], []

    def solid(self, nodes, faces, color):
        offset = len(self.vertices)
        self.vertices.extend(nodes)
        self.faces.extend(tuple(offset+i for i in face) for face in faces)
        variant = f"{color}_{randomizer.randrange(len(palette[color]))}"
        self.colors.extend([variant] * len(faces))

    def prism(self, outline, bottom, top, color):
        count = len(outline)
        nodes = [(x,y,h) for h in (bottom,top) for x,y in outline]
        self.solid(nodes, [tuple(reversed(range(count))), tuple(range(count,2*count))] +
                   [(i,(i+1)%count,(i+1)%count+count,i+count) for i in range(count)], color)

    def box(self, center, size, color, bevel=0, angle=0, collision=False):
        x,y,z = center
        w,d,h = (s/2 for s in size)
        b = min(w,d,bevel)
        outline = [(-w+b,-d),(w-b,-d),(w,-d+b),(w,d-b),(w-b,d),(-w+b,d),(-w,d-b),(-w,-d+b)] if b else [(-w,-d),(w,-d),(w,d),(-w,d)]
        c,s = math.cos(angle),math.sin(angle)
        self.prism([(x+a*c-b*s,y+a*s+b*c) for a,b in outline],z-h,z+h,color)
        if collision:
            self.bounds.append({"center":center,"size":size,"yaw":angle})

    def cylinder(self, center, radii, depth, color, sides=10):
        x,y,z = center
        w,d = radii
        self.prism([(x+w*math.cos(i*math.tau/sides),y+d*math.sin(i*math.tau/sides))
                    for i in range(sides)],z-depth/2,z+depth/2,color)

    def sheet(self, x0, x1, y0, y1, height, thickness, color):
        top = [(x0,y0,height(x0,y0)), (x1,y0,height(x1,y0)), (x1,y1,height(x1,y1)), (x0,y1,height(x0,y1))]
        self.solid([(x,y,z-thickness) for x,y,z in top]+top,
                   [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],color)

    def mesh(self,name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices,[],self.faces)
        indices = {key:i for i,key in enumerate(dict.fromkeys(self.colors))}
        for key in indices:
            mesh.materials.append(materials[key])
        for poly,key in zip(mesh.polygons,self.colors):
            poly.material_index = indices[key]
        mesh.update()
        if mesh.validate(verbose=False):
            raise RuntimeError(f"{name} has invalid mesh geometry")
        return mesh

def collection(name,parent):
    result = bpy.data.collections.new(name)
    parent.children.link(result)
    return result

library = collection("Module library",scene.collection)
town = collection("Town assembly",scene.collection)
studio = collection("Lighting and review",scene.collection)
refs = collection("Concept references (perspective)",scene.collection)
modules = {}
placements = []
anchors = {}
geometries = {}

def register(name,g,*,slope=None,moving=False):
    geometries[name]=g
    modules[name]={"boxes":g.bounds,"slope":slope,"moving":moving}
    return g

def put(name,x,y,z=0,yaw=0,**extra):
    placements.append({"part":name,"p":[x,y,z],"yaw":yaw,**extra})

def marker(name,x,y,z=0):
    anchors[name]=[x,y,z]

def beam(g,a,b,thickness,color):
    x,y,z = a
    dx,dy,dz = (v-u for u,v in zip(a,b))
    if abs(dz)<1e-6:
        g.box((x+dx/2,y+dy/2,z),(math.hypot(dx,dy),thickness,thickness),color,.012,math.atan2(dy,dx))
        return
    direction = Vector((dx,dy,dz))
    axis = direction.cross(Vector((0,1,0)))
    if axis.length < .0001:
        axis = direction.cross(Vector((1,0,0)))
    axis = axis.normalized()*thickness/2
    up = direction.cross(axis).normalized()*thickness/2
    vectors = [Vector(a)+h+v for h,v in ((-axis,-up),(axis,-up),(axis,up),(-axis,up))]
    g.solid([tuple(v) for v in vectors+[v+direction for v in vectors]],
            [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],color)

def stone_band(g,w,height,depth=.24):
    count=max(1,round(w/.44))
    for i in range(count):
        x=(i+.5)*w/count
        g.box((x,0,height/2),(w/count-.013,depth,height-.012),"stone",.025)

def plaster(g,x0,x1,z0,z1):
    if x1-x0 < .01 or z1-z0 < .01:
        return
    g.box(((x0+x1)/2,0,(z0+z1)/2),(x1-x0,.18,z1-z0),"lime",.014,collision=True)
    if z0 < .5:
        # Irregular weathering patches share the wall surface and leave the opening clear.
        for i in range(max(1,round((x1-x0)*2.65))):
            x=x0+randomizer.uniform(.08,.92)*(x1-x0)
            width=min(randomizer.uniform(.075,.28),(x-x0)*.94,(x1-x)*.94)
            h=randomizer.uniform(.07,.32)
            bottom=z0+randomizer.uniform(.024,.075)
            g.solid([(x-width,-.092,bottom),(x+width,-.092,bottom+.014),
                     (x+width*.81,-.092,bottom+h*.53),(x+width*.19,-.092,bottom+h),
                     (x-width*.61,-.092,bottom+h*.72)],[(0,1,2,3,4)],"lime_dark")
    if z1-z0 > 1.4 and x1-x0 > .35:
        for i in range(3):
            x=randomizer.uniform(x0+.10,x1-.10)
            y=-.093
            z=randomizer.uniform(z0+.33,z1-.37)
            g.solid([(x,y,z),(x+.015,y,z-.035),(x-.028,y,z-.13),
                     (x-.018,y,z-.21),(x-.04,y,z-.148)],[(0,1,2,3,4)],"lime_dark")

def opening_frame(g,x0,x1,z0,z1):
    for x in (x0,x1):
        g.box((x,-.012,(z0+z1)/2),(.115,.24,z1-z0+.12),"timber",.012)
    for z in (z0,z1):
        g.box(((x0+x1)/2,-.012,z),(x1-x0+.12,.24,.115),"timber",.012)

def lattice(g,x0,x1,z0,z1,y=-.087,opaque=True):
    g.box(((x0+x1)/2,y+.028,(z0+z1)/2),(x1-x0,.045,z1-z0),"glass" if opaque else "shadow")
    for i in range(1,8):
        g.box((x0+(x1-x0)*i/8,y,(z0+z1)/2),(.024,.036,z1-z0),"wood")
    for i in range(1,6):
        g.box(((x0+x1)/2,y,z0+(z1-z0)*i/6),(x1-x0,.036,.027),"timber")
    for f in (.35,.65):
        g.box((x0+(x1-x0)*f,y-.02,(z0+z1)/2),(.035,.05,z1-z0),"timber")

for width,suffix in [(3,"3m"),(1.5,"1_5m")]:
    g=register("foundation_"+suffix,Geometry())
    stone_band(g,width,.32)
    g.bounds.append({"center":(width/2,0,.16),"size":(width,.24,.32),"yaw":0})
    if width==3:
        g=register("foundation_open_3m",Geometry())
        stone_band(g,.61,.32)
        for i in range(2):
            g.box((2.47+i*.35,0,.16),(.33,.24,.31),"stone",.02)
        g.box((1.5,-.013,.035),(1.76,.33,.07),"stone",.025)
    g=register("header_"+suffix,Geometry())
    g.box((width/2,0,2.89),(width,.28,.22),"timber",.02)
    g.box((width/2,-.147,2.97),(width,.045,.055),"wood",.006)
    g=register("floor_"+suffix,Geometry())
    for i in range(12):
        g.box((width/2,.125+i*.25,-.055),(width,.247,.11),"wood",.004)
    g.bounds.append({"center":(width/2,1.5,-.055),"size":(width,3,.11),"yaw":0})
    g=register("wall_solid_"+suffix,Geometry())
    plaster(g,.035,width-.035,.32,2.79)

for name in ("post","post_corner"):
    g=register(name,Geometry())
    w=.24 if name=="post" else .30
    g.box((0,0,1.59),(w,w,2.82),"timber",.018,collision=True)
    g.box((0,0,.16),(w+.09,w+.09,.32),"stone",.022)
    for x in (-w/5,w/5):
        g.box((x,-w/2-.001,1.55),(.022,.012,2.54),"wood",.004)

for name, width, sill, top, style in (
    ("wall_window",1.40,1.0,2.23,"lattice"),("wall_upper",1.62,1.06,2.33,"lattice"),
    ("wall_door",1.37,0,2.30,"door"),("wall_inn",1.85,0,2.40,"door"),
    ("wall_shop",2.40,.64,2.44,"shop"),
):
    g=register(name,Geometry())
    x0,x1=(3-width)/2,(3+width)/2
    plaster(g,.03,x0,.32,2.79)
    plaster(g,x1,2.97,.32,2.79)
    plaster(g,x0,x1,.32,sill)
    plaster(g,x0,x1,top,2.79)
    opening_frame(g,x0,x1,sill if sill else .073,top)
    if style=="lattice":
        lattice(g,x0+.055,x1-.055,sill+.052,top-.05)
        g.box((1.5,-.16,sill-.015),(width+.28,.37,.12),"wood",.023)
    elif style=="shop":
        for i in range(10):
            g.box((x0+(i+.5)*width/10,-.12,(sill+top)/2),(width/10-.013,.11,top-sill-.06),"wood",.012)
        for high in (sill+.32,top-.35):
            g.box((1.5,-.21,high),(width-.1,.09,.075),"timber",.012)
        g.box((1.5,-.21,sill),(width+.17,.48,.13),"wood",.022)

g=register("door_leaf",Geometry(),moving=True)
for i in range(5):
    g.box(((i+.5)*.17,0,.45),(.165,.09,.86),"wood",.009)
opening_frame(g,.06,.82,.89,2.14)
lattice(g,.083,.797,.925,2.11,y=-.04)
for x in (.025,.855):
    g.box((x,0,1.09),(.065,.15,2.17),"timber",.012)
g.box((.74,-.093,1.01),(.075,.07,.090),"metal",.01)
g.bounds.append({"center":(.43,0,1.1),"size":(.88,.15,2.2),"yaw":0})

def roof_height(y):
    return 1.38*(max(0,1+y/3.54)**1.32)

for w,suffix in [(3,"3m"),(1.5,"1_5m")]:
    g=register("roof_slope_"+suffix,Geometry())
    for i in range(10):
        y0=-3.55+i*.355
        g.sheet(0,w,y0,y0+.355,lambda x,y:roof_height(y),.16,"tile")
    n=round(w/.25)
    for ix in range(n):
        x=ix*w/n
        for iy in range(10):
            y=-3.55+iy*.355
            hi=min(0,y+.347)
            g.sheet(x+.009,x+w/n*.65,y,hi,lambda a,b:roof_height(b)+.046,.053,"tile")
            g.sheet(x+w/n*.65,x+w/n-.006,y,hi,lambda a,b:roof_height(b)+.092,.092,"tile")
    g=register("ridge_"+suffix,Geometry())
    for i in range(round(w/.25)):
        x=.125+i*.25
        g.box((x,0,1.43),(.244,.34,.16),"tile",.03)
        g.box((x,0,1.54),(.247,.19,.085),"tile",.022)
    g=register("eave_"+suffix,Geometry())
    g.box((w/2,-3.42,-.14),(w,.16,.22),"timber",.018)
    for i in range(round(w/.25)):
        x=.125+i*.25
        beam(g,(x,-3.61,-.165),(x,-2.92,.015),.09,"wood")

g=register("ridge_cap",Geometry())
g.box((.06,0,1.54),(.23,.34,.22),"tile",.035)
beam(g,(.08,0,1.58),(.37,0,1.72),.17,"tile")
beam(g,(.34,0,1.71),(.49,0,1.88),.14,"tile")
g=register("gable",Geometry())
# The stepped sampling follows the curve of both opposing pitches.
profile=[(-3+i*.3,roof_height(-abs(-3+i*.3))-.04) for i in range(21)]
for (a,h0),(b,h1) in zip(profile,profile[1:]):
    g.sheet(-.09,.09,a,b,lambda x,y:h0+(h1-h0)*(y-a)/(b-a),.065,"timber")
    g.solid([(-.086,a,0),(-.086,a,h0),(-.086,b,h1),(-.086,b,0),
             (.086,a,0),(.086,b,0),(.086,b,h1),(.086,a,h0)],[(0,1,2,3),(4,5,6,7)],"lime")
g.box((0,0,.044),(.24,6.03,.105),"timber",.014)
g.box((0,0,.57),(.20,.12,1.14),"timber",.014)
g=register("awning",Geometry())
g.sheet(0,3,-1.11,0,lambda x,y:.30*y,.125,"tile")
for i in range(12):
    x=.24*i
    for y in (-1.125,-.735,-.365):
        g.sheet(x,x+.20,y,min(y+.44,0),lambda a,b:.30*b+.075,.07,"tile")
    beam(g,(x,-1.14,-.39),(x,0,-.06),.066,"wood")
g.box((1.5,-1.02,-.37),(3,.14,.19),"timber",.015)
g=register("step",Geometry())
for i in range(4):
    g.box((.23+i*.47,0,.039),(.455,.44,.08),"stone",.026)

def stones(g,w,d):
    for row in range(round(d/.50)):
        y=(row+.5)*.50
        xs=[0]
        offset=.27 if row%2 else .47
        while offset<w-.13:
            xs.append(offset)
            offset+=randomizer.uniform(.44,.64)
        xs.append(w)
        for a,b in zip(xs,xs[1:]):
            g.box(((a+b)/2,y,-.046+randomizer.uniform(-.012,.012)),(b-a-.015,.484,.09),"paving",.052)
    g.bounds.append({"center":(w/2,d/2,-.13),"size":(w,d,.24),"yaw":0})

for name,w in (("street",4.5),("alley",2.25),("paving_half",1.5),("court_paving",3)):
    g=register(name,Geometry())
    g.box((w/2,1.5,-.12),(w,3,.12),"soil")
    stones(g,w,3)
g=register("earth",Geometry())
g.box((1.5,1.5,-.085),(3,3,.155),"soil",collision=True)
g=register("river",Geometry())
for i in range(7):
    g.box(((i+.5),1.5,-.90),(1,3,.065),"water")
for i in range(25):
    x,y=randomizer.uniform(.15,6.85),randomizer.uniform(.1,2.9)
    g.box((x,y,-.864),(randomizer.uniform(.12,.70),.022,.004),"ripple",.007)

g=register("bank",Geometry())
g.box((.16,1.5,-.53),(.36,3,1.16),"stone")
for j in range(3):
    for i in range(6):
        g.box((.34,(i+.5)*.5,-.90+j*.34),(.16,.485,.32),"stone",.016)
for y in (.09,1.52):
    g.box((.02,y,.34),(.22,.23,.83),"stone",.026)
    g.box((.02,y,.79),(.27,.27,.13),"stone",.022)
for z in (.24,.57):
    g.box((.02,1.5,z),(.12,3,.11),"stone")
g.bounds.append({"center":(.02,1.5,.37),"size":(.22,3,.89),"yaw":0})

bridge_length=7
bridge_width=2.5
def bridge_top(x):
    return .045 + .88*min(x/2.8,1,(7-x)/2.8)
def bridge_bottom(x):
    return -.97+1.51*math.sin(math.pi*x/7)**.85
g=register("bridge_span",Geometry(),slope=[[0,.045],[2.8,.925],[4.2,.925],[7,.045]])
bridge_breaks=sorted([*map(lambda i:i*7/18,range(19)),2.8,4.2])
for a,b in zip(bridge_breaks,bridge_breaks[1:]):
    g.sheet(a,b,0,2.5,lambda x,y:bridge_top(x)-.047,.11,"stone")
    for j in range(5):
        y=j*.5
        g.sheet(a+.009,b-.009,y+.01,y+.49,lambda x,y:bridge_top(x),.12,"paving")
    for y in (.075,2.425):
        g.solid([(a,y-.07,bridge_bottom(a)),(b,y-.07,bridge_bottom(b)),(b,y+.07,bridge_bottom(b)),(a,y+.07,bridge_bottom(a)),
                 (a,y-.07,bridge_top(a)),(b,y-.07,bridge_top(b)),(b,y+.07,bridge_top(b)),(a,y+.07,bridge_top(a))],
                [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],"stone")
g=register("bridge_rail",Geometry())
for y in (0,):
    for i in range(8):
        x=i
        g.box((x,y,bridge_top(x)+.34),(.19,.21,.68),"stone",.025)
        g.box((x,y,bridge_top(x)+.71),(.27,.25,.11),"stone",.024)
    for a,b in ((0,2.8),(2.8,4.2),(4.2,7)):
        for z in (.23,.56):
            beam(g,(a,y,bridge_top(a)+z),(b,y,bridge_top(b)+z),.10,"stone")
        angle=math.atan2(bridge_top(b)-bridge_top(a),b-a)
        modules["bridge_rail"].setdefault("rail",[]).append({
            "center":((a+b)/2,y,(bridge_top(a)+bridge_top(b))/2+.34),
            "size":(math.hypot(b-a,bridge_top(b)-bridge_top(a)),.17,.67),"pitch":angle})

g=register("bridge_abutment",Geometry())
for i in range(5):
    for j in range(3):
        g.box((-.12,(i+.5)*.5,-.17-j*.31),(.25,.49,.306),"stone",.021)
g=register("paving_corner",Geometry())
g.box((1.5,1.5,-.12),(3,3,.12),"soil")
stones(g,3,3)
for i in range(6):
    g.box(((i+.5)*.5,.11,.027),(.485,.19,.13),"stone",.027)
    if i>0:
        g.box((.11,(i+.5)*.5,.027),(.19,.485,.13),"stone",.027)
g=register("court_wall",Geometry())
stone_band(g,3,.34)
plaster(g,0,3,.32,1.58)
for x in (.045,2.96):
    g.box((x,0,.85),(.17,.30,1.70),"timber",.015)
for i in range(12):
    g.box((.125+i*.25,0,1.64),(.245,.37,.15),"tile",.028)
g=register("court_gate",Geometry())
for x in (.16,2.84):
    g.box((x,0,.95),(.26,.32,1.9),"timber",.025,collision=True)
g.box((1.5,0,1.96),(3,.33,.20),"timber",.02)
for i in range(12):
    g.box((.125+i*.25,0,2.13),(.248,.61,.17),"tile",.033)
g=register("well",Geometry())
for row in range(3):
    for i in range(12):
        t=(i+row*.35)*math.tau/12
        g.box((.61*math.cos(t),.61*math.sin(t),.13+.215*row),(.21,.305,.21),"stone",.028,t)
g.cylinder((0,0,.11),(.49,.49),.12,"water",12)
for x in (-.8,.8):
    g.box((x,0,1.07),(.14,.15,2.14),"timber",.013)
beam(g,(-.94,0,1.94),(.94,0,1.94),.12,"wood")
g.box((0,0,1.22),(.028,.036,1.40),"fabric")
g.bounds.append({"center":(0,0,.35),"size":(1.42,1.42,.78),"yaw":0})

g=register("shed",Geometry())
for x,y in ((0,0),(2.9,0),(0,1.7),(2.9,1.7)):
    g.box((x,y,1.0),(0.16,.16,2),"timber",.015)
for i in range(13):
    x=i*.233-.09
    g.sheet(x,x+.22,-.25,1.98,lambda a,b:2.13+.24*b,.13,"tile")
g.box((1.45,1.7,1.0),(2.9,.14,2),"wood",collision=True)
def furniture(name, width, depth, height):
    g=register(name,Geometry())
    g.box((0,0,height-.04),(width,depth,.08),"wood",.023)
    for x in (-width*.39,width*.39):
        for y in (-depth*.38,depth*.38):
            g.box((x,y,(height-.11)/2),(.09,.09,height-.11),"timber",.012)
    g.bounds.append({"center":(0,0,height*.5),"size":(width,depth,height),"yaw":0})
    return g

furniture("table",1.32,.79,.79)
furniture("stool",.42,.38,.46)
g=furniture("counter",1.65,.70,1.08)
g.box((0,-.29,.66),(1.54,.09,.65),"wood",.015)
g=register("shelf",Geometry())
for x in (-.69,.69):
    g.box((x,0,.95),(.10,.38,1.90),"timber",.014)
for z in (.25,.79,1.30,1.88):
    g.box((0,0,z),(1.48,.39,.085),"wood",.015)
g.bounds.append({"center":(0,0,.95),"size":(1.48,.39,1.90),"yaw":0})
g=register("crate",Geometry())
g.box((0,0,.29),(.60,.54,.58),"wood",.028,collision=True)
for y in (-.23,.23):
    g.box((0,y,.31),(.63,.062,.62),"timber",.014)
g=register("barrel",Geometry())
for z,r,h in ((.12,.245,.23),(.27,.28,.12),(.42,.26,.18)):
    g.cylinder((0,0,z),(r,r),h,"wood",10)
for z in (.095,.37):
    g.cylinder((0,0,z),(.281,.281),.055,"metal",10)
g.bounds.append({"center":(0,0,.26),"size":(.55,.55,.52),"yaw":0})
g=register("vase",Geometry())
for z,r,h in ((.08,.24,.145),(.23,.30,.16),(.38,.245,.145),(.49,.16,.12)):
    g.cylinder((0,0,z),(r,r),h,"stone",9)
g=register("ledger",Geometry())
g.box((0,0,.035),(.38,.29,.065),"paper",.014)
for z in (.012,.066):
    g.box((-.016,0,z),(.39,.31,.014),"wood",.012)
g=register("letter",Geometry())
g.box((0,0,.008),(.24,.18,.014),"paper",.013,.29)
g=register("lantern",Geometry())
g.cylinder((0,0,-.19),(.145,.145),.32,"amber",8)
for z in (-.35,-.027):
    g.cylinder((0,0,z),(.179,.179),.046,"timber",8)
for i in range(8):
    t=i*math.tau/8
    g.box((.14*math.sin(t),.14*math.cos(t),-.19),(.021,.021,.35),"timber",.004)
g.box((0,0,.07),(.025,.025,.16),"metal")
g=register("lamp_post",Geometry())
g.box((0,0,1.50),(.17,.18,3),"timber",.018,collision=True)
g.box((.36,0,2.92),(.86,.105,.12),"wood",.012)
beam(g,(.06,0,2.57),(.43,0,2.91),.074,"timber")
g.box((.76,0,2.78),(.036,.043,.27),"metal")
g=register("inn_sign",Geometry())
g.box((0,0,.15),(1.46,.105,.39),"timber",.028)
g.box((0,-.059,.15),(1.27,.018,.27),"wood",.02)
# Three strokes suggest flaked paint without baking lettering into reusable boards.
for x in (-.33,0,.34):
    beam(g,(x-.065,-.075,.19),(x+.053,-.075,.12),.029,"paper")

g=register("grass",Geometry())
for i in range(13):
    x,y=randomizer.uniform(-.34,.34),randomizer.uniform(-.25,.25)
    z=randomizer.uniform(.11,.35)
    g.solid([(x-.016,y,0),(x+.016,y,0),(x+randomizer.uniform(-.15,.15),y+.02,z)],[(0,1,2)],"grass")
g=register("rubble",Geometry())
for i in range(6):
    g.box((randomizer.uniform(-.45,.45),randomizer.uniform(-.38,.38),.035),
          (randomizer.uniform(.08,.23),.13,.08),"stone",.024,randomizer.random()*6)
g=register("tree",Geometry())
base=[(0,0,0),(.115,-.054,1.58),(-.15,.10,3.1),(-.21,.19,4.8),(-.05,.22,5.70)]
for i,(a,b) in enumerate(zip(base,base[1:])):
    beam(g,a,b,.40-i*.078,"timber")
for a,b,c in (
    (base[1],(-.92,.22,3.04),(-1.85,.61,4.20)),
    (base[2],(.98,.24,4.29),(1.69,.42,5.33)),
    (base[2],(.18,-.94,4.14),(.39,-1.99,4.81)),
    (base[3],(-.94,.47,5.37),(-1.69,.57,5.77)),
):
    beam(g,a,b,.15,"timber")
    beam(g,b,c,.080,"wood")
    cc=Vector(c)
    point=Vector(b).lerp(cc,.65)
    beam(g,point,cc+Vector((.32,.74,.04)),.053,"wood")
g.bounds.append({"center":(0,0,.8),"size":(.39,.38,1.6),"yaw":0})
g=register("puddle",Geometry())
g.prism([(-.48,-.17),(-.1,-.32),(.47,-.25),(.54,.06),(.17,.24),(-.48,.12)],.017,.018,"water")

def make_house(origin, front, levels, side_entry=False, furnish=False):
    x0,y0=origin
    length=len(front)*3
    def local(name,u,v,z=0,yaw=0,**extra):
        put(name,x0-v,y0+u,z,math.pi/2+yaw,**extra)
    for level in range(levels):
        z=3*level
        for i in range(len(front)):
            for v in (0,3):
                local("floor_3m",3*i,v,z)
        sides=[
            ((0,0),0,front if level==0 else ["wall_upper"]*len(front)),
            ((length,0),math.pi/2,["wall_solid_3m"]*2),
            ((length,6),math.pi,["wall_window"]*len(front) if level else
             (["wall_solid_3m","wall_door","wall_solid_3m"] if side_entry else ["wall_solid_3m"]*len(front))),
            ((0,6),-math.pi/2,["wall_window","wall_solid_3m"]),
        ]
        for (u,v),yaw,panels in sides:
            c,s=math.cos(yaw),math.sin(yaw)
            for i,part in enumerate(panels):
                q,r=u+i*3*c,v+i*3*s
                local("post_corner" if i==0 else "post",q,r,z,yaw)
                local("header_3m",q,r,z,yaw)
                local("foundation_open_3m" if part in ("wall_door","wall_inn") else "foundation_3m",q,r,z,yaw)
                local(part,q,r,z,yaw)
                if part in ("wall_door","wall_inn") and (furnish or not side_entry):
                    width=1.85 if part=="wall_inn" else 1.37
                    frame_left=(3-width)/2+.058
                    def hinge(a,b):
                        return q+a*c-b*s,r+a*s+b*c
                    a,b=hinge(frame_left,0)
                    local("door_leaf",a,b,z+.07,yaw+1.52 if furnish else yaw,door="inn_front" if furnish else "")
                    if part=="wall_inn":
                        a,b=hinge(3-frame_left,0)
                        local("door_leaf",a,b,z+.07,yaw+1.62,door="inn_front")
    for i in range(len(front)):
        u=i*3
        local("roof_slope_3m",u,3,levels*3)
        local("roof_slope_3m",u+3,3,levels*3,math.pi)
        local("eave_3m",u,3,levels*3)
        local("eave_3m",u+3,3,levels*3,math.pi)
        local("ridge_3m",u,3,levels*3)
        if furnish or "wall_shop" in front:
            local("awning",u,-.065,2.76)
    local("gable",0,3,levels*3)
    local("gable",length,3,levels*3)
    local("ridge_cap",0,3,levels*3,math.pi)
    local("ridge_cap",length,3,levels*3)
    if furnish:
        local("inn_sign",4.5,-1.06,2.72)
        local("lantern",4.5,-1.14,2.43)
        local("counter",6.35,2.03,0,math.pi/2)
        local("table",3.68,3.63)
        local("stool",2.83,3.66)
        local("shelf",6.75,5.68,0,math.pi/2)
        local("crate",.55,4.65)
        local("vase",7.88,1.1)
        local("ledger",3.67,3.62,.80,0,collect="ledger")

make_house((0,-4.25),["wall_window","wall_door"],1)
make_house((0,4),["wall_window","wall_inn","wall_window"],2,True,True)
make_house((0,13),["wall_shop","wall_shop"],1)
make_house((0,19),["wall_window","wall_door"],1)
make_house((-.5,26),["wall_window","wall_window"],1)
make_house((19.2,18),["wall_window","wall_door"],1)
make_house((18,25),["wall_shop","wall_shop"],1)
make_house((-.70,-11.25),["wall_window","wall_solid_3m"],1)

for i in range(-5,17):
    y=i*3
    put("street",0,y)
    put("river",4.5,y)
    put("street",11.5,y)
    put("earth",16,y)
    if i!=7:
        put("bank",11.5,y)
        put("bank",4.5,y)
    for j in range(3):
        put("grass",randomizer.choice((.12,4.25,11.73,15.43)),
            y+randomizer.uniform(.03,2.95),0,randomizer.random()*6)
    if i%2==0:
        put("rubble",randomizer.choice((.39,4.15,15.7)),y+.6,0,randomizer.random()*6)
        put("puddle",randomizer.uniform(.5,3.9),y+1.8)
put("bridge_span",4.5,21.25)
put("bridge_rail",4.5,21.335)
put("bridge_rail",4.5,23.665)
put("bridge_abutment",4.5,21.25)
put("bridge_abutment",11.5,23.75,0,math.pi)
put("lamp_post",3.22,23.58,0,0,hook="ritual")
marker("ritual_hook",3.98,23.58,2.65)
marker("spawn",2.25,-5.5,.055)
marker("sample_inn_door",.65,8.5,.035)
marker("sample_inn_inside",-1.68,8.5,.035)
marker("sample_alley",.5,2.875,.035)
marker("sample_alley_end",-8.2,2.875,.035)
marker("sample_court",-8.2,6.35,.035)
marker("sample_court_door",-6.55,8.5,.035)
marker("sample_back_inside",-5.1,8.5,.035)
marker("sample_bridge_near",3.8,22.50,.035)
marker("sample_bridge_far",12.1,22.5,.035)
for i in range(4):
    put("alley",-3*i,1.75,0,math.pi/2)
for x in (-12,-9):
    for y in (4,7,10):
        put("court_paving",x,y)
for y in (4,7,10):
    put("court_wall",-12,y,0,math.pi/2)
for x in (-12,-9):
    put("court_wall",x,13)
# The night quarter installs a pair of shorter walls around the workshop entrance.
put("court_gate",-12,4,0)
put("well",-10.15,7.72)
put("shed",-10.5,10.1)
put("crate",-9.8,11.12)
put("letter",-9.8,11.12,.588,0,collect="letter")
put("lantern",-8.26,11.48,1.72,0,collect="old_lantern")
put("barrel",-8.83,11.16)
put("barrel",.64,11.56)
put("crate",.55,14.18)
put("vase",.40,17.72)
put("tree",-11.43,9.0)
put("tree",-2,-10.5)
put("tree",16,14)
put("tree",17.5,28)
for x,y in ((-10,4.1),(-11.3,9.9),(-11.8,12.1),(-7.05,12),(.25,4.11),(.2,12.88)):
    put("grass",x,y)
for i in range(-3,11):
    for j in range(2):
        y=i*3
        put("earth",-18+j*3,y)
for x in list(range(-15,5,3))+list(range(11,26,3)):
    for y in (-18,51):
        put("earth",x,y)
# Near background closes the horizon while keeping the bridge and dock readable.
make_house((-.5,33),["wall_window","wall_window","wall_solid_3m"],2)
make_house((17.7,32),["wall_window","wall_door"],2)
make_house((19,40),["wall_window","wall_window","wall_solid_3m"],1)
make_house((.0,43),["wall_window","wall_window"],1)
for x,y in ((-7,35),(-5,44),(15.9,39),(16,47)):
    put("tree",x,y)

g=register("ivy",Geometry())
for i in range(24):
    a=i/23
    z=a*2.6
    x=.09*math.sin(i*.42)+randomizer.uniform(-.13,.13)
    w=randomizer.uniform(.065,.19)
    y=-.20-randomizer.uniform(.00,.06)
    g.solid([(x-w,y,z),(x,y-.055,z-.12),(x+w,y,z+.023),
             (x+w*.35,y,z+.11)],[(0,1,2,3)],"grass")
for x,y,z,yaw in ((.0,4.24,.12,math.pi/2),(.0,4.15,3.15,math.pi/2),(.0,12.81,.10,math.pi/2),
                  (-5.98,11.68,3.11,-math.pi/2),(0,15.96,.08,math.pi/2),(-11.86,6.3,.03,math.pi/2)):
    put("ivy",x,y,z,yaw)

g=register("gutter_3m",Geometry())
for x in (-.16,.16):
    g.box((x,1.5,-.022),(.095,3,.12),"stone",.013)
g.box((0,1.5,-.031),(.24,3,.067),"shadow")
for y in (.42,2.60):
    g.box((0,y,.005),(.34,.115,.060),"stone",.006)
for y in range(16,37,3):
    put("gutter_3m",.46,y)

expansion = None
expansion_collection = None
if EXPANSION:
    module_names = set(geometries)
    expansion = gui_deng_expansion.build_expansion(Geometry, register, beam, plaster, opening_frame)
    expansion["modules"] = {
        name: definition for name, definition in modules.items() if name not in module_names
    }
    expansion_collection = collection("East bank expansion", town)


def new_object(name,mesh,group):
    ob=bpy.data.objects.new(name,mesh)
    group.objects.link(ob)
    return ob

meshes={name:g.mesh(name) for name,g in geometries.items()}
catalog_objects=[]
for index,(name,mesh) in enumerate(meshes.items()):
    ob=new_object(name,mesh,library)
    ob.location=((index%8)*10,(index//8)*10,0)
    ob["module_id"]=name
    catalog_objects.append(ob)

for index, instance in enumerate(placements):
    name=instance["part"]
    ob=new_object(f"{name}_{index:03d}",meshes[name],town)
    ob.location=instance["p"]
    ob.rotation_euler.z=instance["yaw"]
    ob["module_id"]=name

if expansion:
    for placement in expansion["placements"]:
        ob = new_object(placement["part"], meshes[placement["part"]], expansion_collection)
        ob.location = placement["p"]
        ob.rotation_euler.z = placement["yaw"]
    for instance in expansion["buildings"]:
        name = instance["assembly"]
        building = collection(name, expansion_collection)
        origin = Vector(instance["p"])
        yaw = instance["yaw"]
        c, sn = math.cos(yaw), math.sin(yaw)
        for placement in expansion["assemblies"][name]:
            ob = new_object(placement["part"], meshes[placement["part"]], building)
            x, y, z = placement["p"]
            ob.location = origin + Vector((x*c-y*sn, x*sn+y*c, z))
            ob.rotation_euler.z = yaw + placement["yaw"]

# Perspective concepts are packed as reference images. Construction uses the approved metric kit.
for i,name in enumerate(("town-overview","town-building-kit")):
    ref_path=ROOT/"art/environment/gui_deng_town/concept_v01"/f"{name}.png"
    if ref_path.exists():
        ob=new_object(name,None,refs)
        ob.empty_display_type="IMAGE"
        ob.data=bpy.data.images.load(str(ref_path),check_existing=True)
        ob.data.pack()
        ob.empty_display_size=12
        ob.location=(51,i*16,5)
        ob.rotation_euler.x=math.pi/2
        ob.hide_select=True
refs.hide_render=True
refs.hide_viewport=True

def camera(name,location,target,ortho=0):
    data=bpy.data.cameras.new(name)
    ob=new_object(name,data,studio)
    ob.location=location
    ob.rotation_euler=(Vector(target)-ob.location).to_track_quat("-Z","Y").to_euler()
    if ortho:
        data.type="ORTHO"
        data.ortho_scale=ortho
    else:
        data.lens=44
    return ob

def light(name,kind,power,color,location,direction=None,radius=4):
    data=bpy.data.lights.new(name,kind)
    data.color=color
    data.energy=power
    ob=new_object(name,data,studio)
    ob.location=location
    if direction is not None:
        ob.rotation_euler=(Vector(direction)-ob.location).to_track_quat("-Z","Y").to_euler()
    if kind=="AREA":
        data.shape="DISK"
        data.size=radius
    elif kind=="POINT":
        data.shadow_soft_size=radius
    return ob

world=bpy.data.worlds.new("Clouded blue dusk")
scene.world=world
world.use_nodes=True
bg=world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value=(.21,.30,.46,1)
bg.inputs["Strength"].default_value=.58
sun=light("Dusk key","SUN",1.48,(.66,.78,1),(1,-3,8),(-4,10,0))
sun.data.angle=.14
warm=light("Inn lantern","POINT",105,(1,.46,.14),(.93,8.5,2.16),radius=.43)
light("Inside the inn","POINT",60,(1,.52,.23),(-2.35,8.5,2.5),radius=.52)
light("Bridge dusk fill","AREA",390,(.53,.67,1),(4,23,9),(6,22,0),radius=12)
main=camera("Main Street",(10.1,-10.2,6.65),(-.25,10.35,2.25))
main.data.lens=35
court=camera("Inn courtyard",(-8.95,3.10,4.25),(-9.45,9.9,.92))
court.data.lens=31
light("Courtyard sky","AREA",385,(.73,.82,1),(-9.5,7.7,7),(-9.5,8.5,0),radius=7)
bridge=camera("Stone bridge",(3.12,13.9,5.35),(8.4,23.65,.72))
bridge.data.lens=40
scene.camera=main
scene.render.engine="CYCLES"
scene.cycles.samples=36
scene.cycles.use_denoising=False
scene.render.resolution_x=1500
scene.render.resolution_y=910
scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG"
scene.view_settings.view_transform="AgX"
scene.render.threads_mode="FIXED"
scene.render.threads=10

library.hide_render=True
library.hide_viewport=True
scene["Module orientation"]="Blender +X along span, -Y outside, +Z up. Godot +X along span, +Z outside, +Y up."
scene["Module spacing"]="3 m full bay; 1.5 m half bay; 3 m floor-to-floor."
scene["Reference scope"]="Approved perspective overview and parts sheet. Exact construction dimensions are authored."
bpy.context.preferences.filepaths.save_version=0
blend_name = "gui-deng-town-east-bank.blend" if expansion else "gui-deng-town.blend"
bpy.ops.wm.save_as_mainfile(filepath=str(REVIEW / blend_name))

library.hide_viewport=False
library.hide_render=False
town.hide_viewport=True
export_objects = (
    [ob for ob in catalog_objects if ob["module_id"] in expansion["modules"]] if expansion else catalog_objects
)
for ob in export_objects:
    ob.location = (0, 0, 0)
    ob.select_set(True)
bpy.context.view_layer.objects.active = export_objects[0]
# One import library, with one individually named root child per module.
glb_name = "east-bank-kit.glb" if expansion else "town-kit.glb"
bpy.ops.export_scene.gltf(filepath=str(OUT / glb_name),export_format="GLB",
                          use_selection=True,export_animations=False,export_extras=True)
recipe={"modules":modules,"placements":placements,"anchors":anchors}
if expansion:
    (OUT / "east-bank-recipe.json").write_text(json.dumps(expansion, ensure_ascii=False, indent=2) + "\n")
else:
    (OUT / "town-recipe.json").write_text(json.dumps(recipe, ensure_ascii=False, indent=2) + "\n")
( REVIEW/"audit.json").write_text(json.dumps({
    "modules":len(meshes),
    "instances":len(placements),
    "kit_triangles":sum(len(m.loop_triangles) for m in meshes.values()),
    "town_triangles":sum(len(meshes[i["part"]].loop_triangles) for i in placements),
},indent=2)+"\n")
library.hide_viewport=True
library.hide_render=True
town.hide_viewport=False

if not expansion and "--no-render" not in sys.argv:
    for view,name in ((main,"town-street"),(court,"town-court"),(bridge,"town-bridge")):
        scene.camera=view
        scene.render.filepath=str(REVIEW/f"{name}.png")
        bpy.ops.render.render(write_still=True)
    town.hide_render=True
    gallery=collection("Assembly review",scene.collection)
    for i,name in enumerate(("foundation_3m","post","header_3m","wall_window","wall_inn",
                              "roof_slope_3m","ridge_3m","gable","awning")):
        ob=new_object(name,meshes[name],gallery)
        ob.location=(i%3*5,i//3*5,0)
    scene.camera=camera("Modules",(17,-22,24),(5.5,5,1),20)
    scene.render.resolution_y=1040
    scene.render.filepath=str(REVIEW/"town-kit-preview.png")
    bpy.ops.render.render(write_still=True)
