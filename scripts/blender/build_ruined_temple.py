"""Build an editable ruined temple courtyard, reusable GLB pieces and scene recipe."""
import argparse
import json
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ruined_temple_expansion import define_modules, layout


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("assets", type=Path)
parser.add_argument("delivery", type=Path)
parser.add_argument("--concept", type=Path)
parser.add_argument("--blockout", action="store_true")
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
args.assets.mkdir(exist_ok=True, parents=True)
args.delivery.mkdir(exist_ok=True, parents=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
rng = random.Random(8040)
palette = {
    "lime": "a29480 9d907b ac9e86 b5a68e",
    "plaster": "c8b79a d7c5a6 b8a687 c2b091",
    "damp": "746d5a 81755e 655e50",
    "brick": "66524a 786357 897464 745c50 574941",
    "red": "815044 9b5747 925043 74473c 63443a",
    "wood": "5b4634 644e3b 493a2e 725642",
    "tile": "515a60 596269 5e6569 555e65 4c555c 61696d",
    "stone": "848580 6b706d 747876 898883 5e655f",
    "earth": "827a64 847c67 89806b 807962 8c826e",
    "moss": "5b6745 645e40 767950 505d42",
    "grass": "656e45 525b3c 7a784a 898052",
    "bronze": "574835 685945 7e6947 484739",
    "verdigris": "4e685a 5b7868",
    "water": "334e4d 3c5550",
    "ash": "4c4844 696158",
}
materials = {}
for group, values in palette.items():
    materials[group] = []
    for index, code in enumerate(values.split()):
        color = [int(code[n:n+2], 16) / 255 for n in (0, 2, 4)]
        rgb = [v / 12.92 if v < .04045 else ((v + .055) / 1.055)**2.4 for v in color]
        mat = bpy.data.materials.new(f"{group}_{index}")
        mat.diffuse_color = (*rgb, 1)
        mat.roughness = .36 if group == "water" else .88
        mat.metallic = .28 if group in {"bronze", "verdigris"} else 0
        materials[group].append(mat)


class Geometry:
    def __init__(self):
        self.verts = []
        self.faces = []
        self.face_materials = []
        self.boxes = []
        self.ramps = []

    def solid(self, verts, faces, color):
        offset = len(self.verts)
        self.verts.extend(verts)
        self.faces.extend(tuple(i + offset for i in face) for face in faces)
        self.face_materials.extend([rng.choice(materials[color])] * len(faces))

    def prism(self, outline, z0, z1, color):
        n = len(outline)
        faces = [tuple(range(n-1, -1, -1)), tuple(range(n, n*2))]
        faces.extend((i, (i+1) % n, (i+1) % n + n, i + n) for i in range(n))
        self.solid([(x, y, z) for z in (z0, z1) for x, y in outline], faces, color)

    def box(self, center, size, color, bevel=0, yaw=0, collision=False):
        x, y, z = center
        a, b, h = (s / 2 for s in size)
        v = min(a*.98, b*.98, bevel)
        ring = [(-a+v,-b), (a-v,-b), (a,-b+v), (a,b-v), (a-v,b), (-a+v,b), (-a,b-v), (-a,-b+v)] if v else [(-a,-b), (a,-b), (a,b), (-a,b)]
        c, s = math.cos(yaw), math.sin(yaw)
        self.prism([(x + c*u - s*v, y + s*u + c*v) for u, v in ring], z-h, z+h, color)
        if collision:
            self.boxes.append({"center": center, "size": size, "yaw": yaw})

    def tube(self, path, color, sides=8):
        rings = []
        for i, (point, radius) in enumerate(path):
            tangent = (Vector(path[min(i+1,len(path)-1)][0]) - Vector(path[max(i-1,0)][0])).normalized()
            u = tangent.cross(Vector((0, 1, 0))).normalized()
            if not u.length:
                u = tangent.cross(Vector((0, 0, 1))).normalized()
            v = tangent.cross(u)
            rings.append([Vector(point) + radius * (math.cos(j*math.tau/sides)*u + math.sin(j*math.tau/sides)*v)
                          for j in range(sides)])
        faces = [tuple(range(sides-1, -1, -1)), tuple(range((len(path)-1)*sides, len(path)*sides))]
        faces.extend((i*sides+j, i*sides+(j+1)%sides, (i+1)*sides+(j+1)%sides, (i+1)*sides+j)
                     for i in range(len(path)-1) for j in range(sides))
        self.solid([tuple(vert) for ring in rings for vert in ring], faces, color)

    def beam(self, a, b, radius, color, sides=5):
        self.tube([(a, radius), (b, radius)], color, sides)

    def panel(self, corners, height, color):
        if (Vector(corners[1])-Vector(corners[0])).cross(Vector(corners[2])-Vector(corners[0])).z < 0:
            corners = corners[::-1]
        self.solid([(x, y, z-height) for x, y, z in corners] + list(corners),
                   [(3,2,1,0), (4,5,6,7), (0,1,5,4), (1,2,6,5), (2,3,7,6), (3,0,4,7)], color)

    def ring(self, profile, color, sides=12):
        verts = [(r*math.cos(j*math.tau/sides), r*math.sin(j*math.tau/sides), z)
                 for r, z in profile for j in range(sides)]
        faces = [(i*sides+j, i*sides+(j+1)%sides, ((i+1)%len(profile))*sides+(j+1)%sides,
                  ((i+1)%len(profile))*sides+j) for i in range(len(profile)) for j in range(sides)]
        self.solid(verts, faces, color)

    def mesh(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        slots = {mat: i for i, mat in enumerate(dict.fromkeys(self.face_materials))}
        for mat in slots:
            mesh.materials.append(mat)
        for face, mat in zip(mesh.polygons, self.face_materials, strict=True):
            face.material_index = slots[mat]
        if mesh.validate():
            raise ValueError(f"Invalid mesh {name}")
        mesh.update()
        mesh.calc_loop_triangles()
        if any(tri.area < 1e-10 for tri in mesh.loop_triangles):
            raise ValueError(f"Degenerate triangle in {name}")
        return mesh


def collection(name):
    group = bpy.data.collections.new(name)
    scene.collection.children.link(group)
    return group


library = collection("01 Kit modules")
courtyard = collection("02 Assembled courtyard")
studio = collection("03 Review cameras and lighting")
modules = {}
meshes = {}
placements = []


def add_module(name, geom):
    mesh = geom.mesh(name)
    obj = bpy.data.objects.new(name, mesh)
    library.objects.link(obj)
    modules[name] = {"boxes": geom.boxes, "ramps": geom.ramps, "triangles": len(mesh.loop_triangles)}
    meshes[name] = obj


def place(name, x, y, z=0, yaw=0):
    obj = bpy.data.objects.new(name, meshes[name].data)
    courtyard.objects.link(obj)
    obj.location = x, y, z
    obj.rotation_euler.z = yaw
    placements.append({"part": name, "p": [x, y, z], "yaw": yaw})


def rubble(g, origin, count, spread, color="stone"):
    x, y, z = origin
    for _ in range(count):
        a = rng.uniform(.11, .39)
        h = rng.uniform(.055, .18)
        g.box((x+rng.uniform(-spread,spread), y+rng.uniform(-spread,spread), z+h/2),
              (a, a*rng.uniform(.54,.9), h), color, min(.035,a/4), rng.uniform(0, math.tau))


def grass(g, x, y, z, count=8, size=.15):
    for _ in range(count):
        a, b = x+rng.uniform(-.16,.16), y+rng.uniform(-.16,.16)
        w, h = rng.uniform(.015,.036), rng.uniform(.08,size)
        g.solid([(a-w,b,z), (a+w,b,z), (a+rng.uniform(-.08,.08), b+rng.uniform(-.08,.08), z+h)],
                [(0,1,2)], "grass")


def wall(width, height, broken=False):
    g = Geometry()
    g.box((0,0,.18), (width,.53,.36), "stone", .045, collision=True)
    if broken:
        profile = [height, height-.06, height-.22, height-.75, height-.93, height-.85, height-.80]
    else:
        profile = [height] * 7
    segment = width / 6
    if not broken:
        g.box((0,0,(height+.35)/2),(width,.38,height-.35),"lime",collision=True)
    for i in range(6):
        x = (i-2.5)*segment
        h = min(profile[i:i+2])
        if broken:
            g.box((x,0,(h+.35)/2), (segment,.38,h-.35), "brick", collision=True)
        if args.blockout:
            continue
        for side in (-1,1):
            # Chipped edges and irregular brickwork exposed near the foot of the wall.
            for row in range(3 if broken and i >= 2 else 2):
                for j in range(3):
                    if rng.random() < .28:
                        continue
                    brick_x = x + (j-1)*segment*.28 + (.045 if row%2 else 0)
                    z = .415+row*.115
                    if broken:
                        g.box((brick_x,side*.198,z),(segment*.24,.035,.085),"brick")
                    else:
                        a = segment*.12
                        bricks = [(brick_x-a,side*.199,z-.0425),(brick_x+a,side*.199,z-.0425),
                                  (brick_x+a,side*.199,z+.0425),(brick_x-a,side*.199,z+.0425)]
                        g.solid(bricks,[list(range(4))[::-side]],"brick")
            if rng.random()<.8:
                z = min(h-.15,.91)
                # Surviving plaster has a fractured lower edge.
                patch = [(x-segment*.49, side*.193, z-.15), (x-segment*.31, side*.193, z-.24),
                         (x, side*.193, z-.19), (x+segment*.26, side*.193, z-.28),
                         (x+segment*.49, side*.193, z-.22), (x+segment*.49, side*.193, h-.053),
                         (x-segment*.49, side*.193, h-.053)]
                if h - .053 > z-.15:
                    g.solid(patch, [list(range(7))[::side]], "plaster")
        cap = h if not broken or i < 2 else h + rng.uniform(.015,.085)
        g.box((x,0,cap+.045), (segment+.009,.56 if not broken or i<2 else .43,.09), "tile" if not broken or i<2 else "brick", .018)
        if not broken:
            g.box((x,0,h+.115), (segment+.005,.13,.095), "tile", .025)
    return g


def column(height, width=.36):
    g = Geometry()
    g.box((0,0,.105), (width*1.44,width*1.44,.21), "stone", .055, collision=True)
    g.tube([((0,0,.19),width*.48), ((.015,0,height-.14),width*.42)], "red", 8)
    g.box((0,0,height-.045), (width*1.4,width*1.25,.17), "wood", .03)
    g.boxes.append({"center": [0,0,height/2], "size": [width*.92,width*.92,height], "yaw": 0})
    if not args.blockout:
        for i in range(7):
            a = rng.uniform(0, math.tau)
            r = width*.468
            x, y = r*math.cos(a), r*math.sin(a)
            z = rng.uniform(.32, height-.31)
            g.beam((x,y,z), (x*.97,y*.97,z+.17), .019, "wood", 4)
    return g


def roof(span, depth, base, rise, fractured=False):
    g = Geometry()
    half_x, half_y = span/2, depth/2
    ridge = half_x - min(.27*span, .39*depth)
    rows = 2 if args.blockout else min(13,max(4,round(depth/.63)))
    cols = 8 if args.blockout else max(9,round(span/.37))

    def face(u, t, side):
        x = u * (ridge + (half_x-ridge)*t)
        y = side * half_y*t
        z = base + rise*(1-t)**1.62 + .29*abs(u)**6*t**4
        return x,y,z

    def hip(v, t, side):
        y = half_y*t
        return side*(ridge+(half_x-ridge)*t), y*v, base + rise*(1-t)**1.62 + .29*abs(v)**6*t**4

    for side in (-1,1):
        for j in range(cols):
            u = -1 + 2*j/cols
            v = -1 + 2*(j+1)/cols
            center = (u+v)/2
            rib_runs = []
            run = []
            for i in range(rows):
                t0, t1 = i/rows, (i+1)/rows
                gap = fractured and side == -1 and (
                    (.20 < center < .63 and .23 < (t0+t1)/2 < .69)
                    or (.30 < center < .55 and .67 < (t0+t1)/2 < .80)
                    or (.34 < center < .51 and .09 < (t0+t1)/2 < .25)
                )
                if gap:
                    if run:
                        rib_runs.append(run)
                        run = []
                    continue
                g.panel([face(u,t0,side),face(v,t0,side),face(v,t1,side),face(u,t1,side)], .09, "tile")
                if not run:
                    run.append(t0)
                run.append(t1)
            if run:
                rib_runs.append(run)
            if not args.blockout:
                for times in rib_runs:
                    points = [Vector(face(u,t,side)) + Vector((0,0,.017)) for t in times]
                    g.tube([(p,.037) for p in points], "tile", 5)
        if not args.blockout:
            rafter_count = 25 if fractured else 11
            for j in range(rafter_count):
                u = -1 + 2*j/(rafter_count-1)
                points = [Vector(face(u,.06+k*.94/6,side)) - Vector((0,0,.107)) for k in range(7)]
                g.tube([(p,.061) for p in points], "wood", 5)
        if fractured and not args.blockout:
            for t in (.27, .55, .80):
                g.beam(Vector(face(-.98,t,side))-Vector((0,0,.18)),
                       Vector(face(.98,t,side))-Vector((0,0,.18)),.07,"wood", 5)
    hip_cols = 4 if args.blockout else max(5,round(depth/.46))
    for side in (-1,1):
        # A triangle fills the hip tip so the apex stays manifold.
        for j in range(hip_cols):
            v0, v1 = -1+2*j/hip_cols, -1+2*(j+1)/hip_cols
            apex = (side*ridge,0,base+rise)
            end1, end2 = hip(v0,1/rows,side), hip(v1,1/rows,side)
            points = [apex,end1,end2] if side == 1 else [apex,end2,end1]
            g.solid(points,[(0,1,2)],"tile")
            for i in range(1,rows):
                t0,t1 = i/rows,(i+1)/rows
                g.panel([hip(v0,t0,side),hip(v1,t0,side),hip(v1,t1,side),hip(v0,t1,side)],.08,"tile")
        for y_side in (-1,1):
            points = [(face(side,i/8,y_side),.105) for i in range(9)]
            g.tube([(Vector(p)+Vector((0,0,.045)),r) for p,r in points],"tile",6)
    for side in (-1,1):
        g.tube([((0,0,base+rise+.075),.135), ((side*ridge*.80,0,base+rise+.075),.137),
                ((side*ridge,0,base+rise+.18),.151), ((side*(ridge+.16),0,base+rise+.28),.06)], "tile", 7)
    return g


ground = Geometry()
ground.box((0,0,-.221),(48,63,.42),"earth")
if not args.blockout:
    columns, rows = 32, 42
    grid = [[(-24+1.5*i+(rng.uniform(-.57,.57) if 0<i<columns else 0),
              -31.5+1.5*j+(rng.uniform(-.55,.55) if 0<j<rows else 0),
              rng.uniform(-.004,.002)) for i in range(columns+1)] for j in range(rows+1)]
    for j in range(rows):
        for i in range(columns):
            a,b,c,d = grid[j][i],grid[j][i+1],grid[j+1][i+1],grid[j+1][i]
            ground.solid([a,b,c,d],[(0,1,2),(0,2,3)],"earth")
else:
    ground.box((0,0,-.015),(48,63,.03),"earth")
ground.boxes.append({"center": [0,0,-.21], "size": [48,63,.42], "yaw": 0})
add_module("temple_ground", ground)
add_module("temple_wall_3m", wall(3, 2.01))
add_module("temple_wall_pier", wall(1, 2.05))
add_module("temple_wall_broken_3m", wall(3, 1.78, True))
add_module("temple_gate_post", column(2.66,.33))
add_module("temple_hall_post", column(3.12,.41))

gate = Geometry()
for y in (-.89,.89):
    for z in (2.59,2.81):
        gate.box((0,y,z),(6.16,.22,.24),"red",.035)
for x in (-2.65,-1.55,1.55,2.65):
    gate.box((x,0,2.76),(.18,2.3,.26),"wood",.025)
    for y in (-1.0,1.0):
        for i in range(3):
            gate.box((x,y+(i*.08 if y>0 else -i*.08),2.35+i*.14),(.45-i*.08,.32,.17),"red",.018)
gate.box((0,-1.05,2.34),(1.48,.16,.32),"wood",.04)
gate.box((0,-1.145,2.34),(1.22,.037,.18),"damp",.014,.035)
add_module("temple_gate_beams", gate)
add_module("temple_gate_roof", roof(6.8,3.72,2.91,1.14))
gate_wing = Geometry()
for i in range(7):
    h = 1.86 - (.27 if i == 6 else .03*rng.random())
    x = -.56 + i*.185
    gate_wing.box((x,0,.16+h/2),(.175,.12,h),"red",.018)
    if not args.blockout:
        gate_wing.box((x,-.067,.49),(.052,.018,.07),"bronze",.01)
if not args.blockout:
    ring_center = (.39,-.105,1.02)
    ring_path = [((ring_center[0]+.072*math.cos(i*math.tau/12),ring_center[1],
                   ring_center[2]+.072*math.sin(i*math.tau/12)),.018) for i in range(13)]
    gate_wing.tube(ring_path,"bronze",6)
for z in (.52,1.66):
    gate_wing.box((0,.034,z),(1.28,.12,.135),"wood",.014)
gate_wing.boxes.append({"center": [0,0,1.08],"size": [1.30,.18,1.86],"yaw": 0})
add_module("temple_door_wing", gate_wing)

plinth = Geometry()
plinth.box((0,0,.235),(10.5,7,.47),"stone",.12,collision=True)
plinth.box((0,0,.492),(10.64,7.12,.055),"stone",.065,collision=True)
if not args.blockout:
    for x in range(-5,6):
        for y in (-3.51,3.51):
            for z in (.14,.35):
                plinth.box((x*.878,y,z),(.86,.08,.177),"stone",.035)
    for i in range(12):
        for j in range(8):
            plinth.box(((i-5.5)*.866,(j-3.5)*.851,.518),(.85,.827,.025),"stone",.045)
add_module("temple_hall_plinth", plinth)
steps = Geometry()
for i in range(3):
    top = (.175, .35, .52)[i]
    steps.box((0, -.38+i*.41, top/2), (3.13,.47,top), "stone", .055)
    for x in (-1.39, 1.39):
        steps.box((x,-.36+i*.41,top+.057),(.32,.49,.13),"stone",.04)
steps.ramps.append({"width": 2.65, "y0": -.64, "y1": .67, "z0": .02, "z1": .52})
add_module("temple_stairs", steps)

hall_frame = Geometry()
for x in (-4.15,4.15):
    hall_frame.box((x,0,3.04),(.25,6.24,.23),"wood",.035)
for y in (-2.83,.07,2.85):
    hall_frame.box((0,y,3.06),(9.43,.27,.23),"wood",.025)
for x in (-4.13,-1.48,1.48,4.13):
    for y in (-2.86,2.86):
        for i in range(3):
            hall_frame.box((x,y,2.58+.16*i),(.39+i*.12,.25+i*.16,.18),"red",.035)
hall_frame.box((0,-2.98,2.68),(1.89,.12,.35),"wood",.035)
hall_frame.box((.04,-3.05,2.68),(1.51,.035,.21),"damp",.012)
add_module("temple_hall_beams", hall_frame)
add_module("temple_hall_roof_ruined", roof(10.75,7.52,3.21,1.66,True))
add_module("temple_hall_wall_3m", wall(3, 2.56))
screen = Geometry()
screen.box((0,0,.13),(2.54,.37,.26),"stone",.055,collision=True)
screen.box((0,0,.69),(2.54,.22,.86),"red",.05)
screen.box((0,.085,1.83),(2.47,.08,1.49),"wood",.045)
screen.boxes.append({"center":[0,0,1.42],"size":[2.54,.22,2.32],"yaw":0})
if not args.blockout:
    for i in range(9):
        x = (i-4)*.245
        h = 1.04 if i not in (2,3,4) else .66
        screen.box((x,-.14,.42+h/2),(.14,.052,h),"wood",.018)
        if i not in (2,3,4):
            screen.box((x,-.145,1.88),(.065,.055,1.14),"red",.012)
            screen.box((x+.104,-.145,1.88),(.056,.055,1.14),"red",.012)
    for z in (.46,1.53,2.47):
        screen.box((0,-.16,z),(2.42,.09,.115),"wood",.018)
add_module("temple_closed_bay", screen)

altar = Geometry()
altar.box((0,0,.14),(2.32,1.14,.28),"stone",.085,collision=True)
for x in (-.99,.99):
    altar.box((x,0,.47),(.28,.84,.46),"red",.039,collision=True)
altar.box((0,0,.76),(2.37,.94,.22),"red",.041,collision=True)
altar.box((0,0,.93),(1.12,.66,.18),"stone",.095)
if not args.blockout:
    altar.tube([((.05,.15,1.02),.4),((.05,.15,1.13),.37),((.05,.15,1.27),.28)],"stone",8)
    altar.tube([((.05,.19,1.18),.25),((.05,.21,1.47),.24),((.05,.19,1.62),.16)],"stone",8)
    altar.tube([((.05,.18,1.57),.09),((.05,.14,1.68),.126),((.05,.135,1.83),.112),
                ((.05,.145,1.89),.066)],"stone",8)
    for side in (-1,1):
        altar.beam((.05+side*.20,.16,1.49),(.05+side*.28,-.02,1.26),.077,"stone",6)
        altar.beam((.05+side*.28,-.02,1.26),(.05+side*.056,-.15,1.26),.066,"stone",6)
    altar.box((-.68,-.11,.96),(.29,.28,.17),"bronze",.04)
    altar.beam((-.68,-.11,1.03),(-.68,-.11,1.24),.015,"ash",5)
add_module("temple_altar", altar)

censer = Geometry()
censer.box((0,0,.10),(1.72,1.66,.20),"stone",.091,collision=True)
censer.ring([(.62,.58),(.68,.68),(.64,.87),(.67,.91),(.57,.92),(.54,.71),(.48,.64)],"bronze")
censer.tube([((0,0,.57),.53),((0,0,.63),.55)],"bronze",12)
censer.tube([((0,0,.66),.48),((0,0,.68),.51)],"ash",12)
for j in range(3):
    a = j*math.tau/3
    censer.beam((.56*math.cos(a),.56*math.sin(a),.20),(.46*math.cos(a),.46*math.sin(a),.63),.124,"bronze",7)
for side in (-1,1):
    censer.tube([((side*.62,0,.77),.052),((side*.80,0,.83),.05),((side*.78,0,1.02),.055),((side*.58,0,1.02),.048)],"verdigris",6)
censer.boxes.append({"center": [0,0,.56],"size": [1.33,1.25,.91],"yaw": 0})
if not args.blockout:
    for x,y,z in ((-.13,-.24,.96),(.19,-.08,1.06),(.07,.05,1.13),(-.27,.13,.90),(.21,.28,1.03)):
        censer.beam((x,y,.68),(x+.045,y+.01,z),.013,"red",5)
add_module("temple_censer", censer)

well = Geometry()
well.ring([(.85,.02),(.85,.67),(.72,.82),(.55,.82),(.53,.07)],"stone")
well.tube([((0,0,.052),.54),((0,0,.067),.54)],"water",12)
for j in range(12):
    a=j*math.tau/12
    well.box((.688*math.cos(a),.688*math.sin(a),.775),(.37,.265,.15),"stone",.036,a+math.pi/2)
if not args.blockout:
    for side in (-1,1):
        well.box((side*.67,.055,1.12),(.13,.15,.77),"wood",.023)
    well.beam((-.80,.055,1.43),(.82,.055,1.43),.075,"wood",8)
    for i in range(8):
        x = -.23+i*.052
        well.beam((x,.055,1.43),(x+.035,.055,1.43),.106,"earth",8)
    well.beam((.03,-.052,1.42),(.03,-.052,.16),.025,"earth",5)
    well.beam((.80,.055,1.43),(.80,-.09,1.23),.045,"wood",6)
well.boxes.append({"center":[0,0,.37],"size":[1.56,1.56,.74],"yaw":0})
add_module("temple_well", well)

lantern = Geometry()
lantern.box((0,0,.075),(.55,.55,.15),"stone",.065,collision=True)
lantern.tube([((0,0,.12),.16),((0,0,.31),.143),((0,0,.72),.115)],"stone",6)
lantern.box((0,0,.76),(.40,.39,.13),"stone",.053)
for x in (-.143,.143):
    for y in (-.143,.143):
        lantern.box((x,y,.92),(.076,.078,.27),"stone",.01)
lantern.tube([((0,0,1.07),.31),((0,0,1.12),.24),((0,0,1.24),.07)],"stone",4)
lantern.boxes.append({"center":[0,0,.62],"size":[.44,.44,1.10],"yaw":0})
add_module("temple_stone_lantern", lantern)

tree = Geometry()
tree.tube([((0,0,-.08),.53),((.13,.06,.7),.37),((.34,.09,1.72),.30),
           ((.17,.07,2.75),.22),((.59,-.02,3.82),.14),((.57,-.24,4.60),.06),
           ((.88,-.26,5.23),.018)],"wood",8)
for path in [
    [((.27,.09,1.45),.22),((-.47,-.17,2.18),.17),((-1.38,-.23,2.66),.11),((-1.97,-.22,3.48),.046),((-2.63,-.42,3.64),.015)],
    [((.19,.07,2.74),.18),((1.18,.35,3.06),.14),((2.04,.38,3.11),.081),((2.72,.63,3.82),.028)],
    [((.56,0,3.68),.12),((.06,.69,4.25),.088),((-.65,1.22,4.31),.051),((-1.14,1.49,4.83),.012)],
    [((-1.33,-.21,2.64),.083),((-1.88,-.92,2.82),.058),((-2.35,-1.31,3.38),.012)],
    [((1.44,.36,3.07),.095),((1.91,-.28,3.63),.06),((2.09,-.68,4.04),.016)],
    [((.57,-.23,4.54),.052),((.01,-.74,4.75),.031),((-.39,-.83,5.00),.012)],
]:
    tree.tube(path,"wood",6)
for i in range(6):
    a = i*math.tau/6
    tree.tube([((0,0,.23),.21),((.45*math.cos(a),.45*math.sin(a),.12),.118),
               ((.93*math.cos(a),.93*math.sin(a),.015),.025)],"wood",5)
tree.boxes.append({"center":[.06,0,.95],"size":[.74,.70,1.90],"yaw":0})
add_module("temple_old_tree", tree)

for variant in range(3):
    paving = Geometry()
    for i in range(3):
        for j in range(3):
            if variant and rng.random() < .18:
                continue
            p = ((i-1)*1.06+rng.uniform(-.06,.06),(j-1)*.90+rng.uniform(-.06,.06),.031)
            paving.box(p,(rng.uniform(.82,1.03),rng.uniform(.65,.86),rng.uniform(.035,.055)),
                       "stone",.105,rng.uniform(-.13,.13))
            if not args.blockout and rng.random()<.36:
                grass(paving,p[0]+.45,p[1],.01,count=3)
    add_module(f"temple_paving_{variant+1}", paving)
debris = Geometry()
rubble(debris,(0,0,0),23,1.14,"brick")
rubble(debris,(0,-.18,.02),13,.79,"tile")
add_module("temple_rubble", debris)

weeds = Geometry()
for _ in range(14 if not args.blockout else 3):
    grass(weeds,rng.uniform(-.78,.78),rng.uniform(-.58,.58),.01,6,.26)
    x,y = rng.uniform(-.74,.74),rng.uniform(-.60,.60)
    a,b = rng.uniform(.095,.24),rng.uniform(.045,.13)
    weeds.solid([(x-a,y,.012),(x,y-b,.013),(x+a,y+.025,.012),(x,y+b,.012)],[(0,1,2,3)],"moss")
add_module("temple_weeds", weeds)

define_modules(Geometry, add_module, roof, args.blockout)

place("temple_ground",0,0)
for x in (-9,-3,0,3,9):
    place("temple_wall_3m",x,12.15)
for x in (-10.34,10.34):
    place("temple_wall_pier",x,12.15)
for side in (-1,1):
    for y in (-10.35,-7.35,-4.35,-1.35,1.65,4.65,7.65,10.65):
        if y in (-4.35, 7.65):
            continue
        broken = (side,y) in {(-1,1.65), (-1,4.65)}
        place("temple_wall_broken_3m" if broken else "temple_wall_3m", side*10.88,y,0,math.pi/2)
    for x in (4.36,7.36):
        place("temple_wall_3m",side*x,-11.84)
    for x in (9.36,10.36):
        place("temple_wall_pier",side*x,-11.84)
    for x in (1.48,2.70):
        for y in (-.96,.95):
            place("temple_gate_post",side*x,-11.84+y)
    place("temple_door_wing",side*1.096,-11.28,0,side*.96)
place("temple_gate_beams",0,-11.84)
place("temple_gate_roof",0,-11.84)

place("temple_hall_plinth",0,7.68)
place("temple_stairs",0,3.47)
for y in (4.81,7.69,10.53):
    for x in (-4.14,4.14):
        place("temple_hall_post",x,y,.52)
for y in (4.81,10.53):
    for x in (-1.48,1.48):
        place("temple_hall_post",x,y,.52)
for x in (-2.79,2.79):
    place("temple_closed_bay",x,4.86,.52)
for x in (-3,0,3):
    place("temple_hall_wall_3m",x,10.55,.52)
for x in (-4.14,4.14):
    for y in (6.27,9.27):
        place("temple_hall_wall_3m",x,y,.52,math.pi/2)
place("temple_hall_beams",0,7.68,.52)
place("temple_hall_roof_ruined",0,7.68,.52)
place("temple_altar",0,9.44,.54)
for x in (-2.32,2.32):
    place("temple_stone_lantern",x,3.69)
place("temple_censer",0,-1.35)
place("temple_well",7.94,-6.05)
place("temple_old_tree",7.50,1.05)
for x,y,yaw in ((-8.89,2.54,0),(-7.35,4.01,math.pi/2),(-8.89,5.46,math.pi)):
    place("temple_wall_broken_3m",x,y,0,yaw)
for x,y in ((-8.69,3.74),(-8.91,5.1),(-7.14,1.9),(7.9,-6.41),(3.1,4.78),(8.62,-7.17)):
    place("temple_rubble",x,y,0,rng.random()*math.tau)
for x,y in ((0,-14.02),(0,-11.02),(0,-8.02),(0,-5.02),(-1.27,-2.19),(1.31,-2.17),
            (0,.56),(0,3.08),(-3.09,-4.72),(2.94,-4.85),(5.76,-4.97),(-5.91,.53),(-4.33,.46),(4.71,.71),
            (-3.13,-7.80),(3.11,-8.15),(-5.92,-7.48),(6.08,-8.14),(-6.04,-4.6),
            (-3.17,-1.79),(3.18,-1.89),(5.93,-2.22),(-3.34,2.97),(3.17,3.42),
            (-6.13,-10.43),(5.98,-10.58),(6.17,3.99),(8.92,6.96),(-7.12,8.86)):
    place(f"temple_paving_{rng.randint(1,3)}",x,y,0,rng.uniform(-.1,.1))
for x,y in ((-9.85,-7.7),(-9.87,-4.2),(-9.87,-1.8),(-8.2,2.20),(-7.3,-4.2),(-6,5.7),
            (-5.86,8.9),(-4.68,2.9),(-3.79,-2.79),(-2.62,-7.39),(2.68,-8.43),(4.18,-2.14),(5.74,2.64),
            (6.9,1.17),(8.57,2.64),(9.76,4.3),(9.68,7.28),(8.3,-6.32),(9.75,-7.61),(-8.15,9.14)):
    place("temple_weeds",x,y,0,rng.random()*math.tau)

anchors = {"InnerGate": [0,-13.7,.04], "Incense": [0,-2.67,.04], "HallEntrance": [0,5.2,.55],
           "AltarApproach": [0,8.2,.55], "WellApproach": [7.94,-7.35,.04]}

anchors.update(layout(place))

# The kit uses a common origin at floor height. Blender +Y is toward the hall.
actual = {
    "modules": modules, "placements": placements, "anchors": anchors,
    "module_triangles": sum(part["triangles"] for part in modules.values()),
    "assembled_triangles": sum(modules[entry["part"]]["triangles"] for entry in placements),
}
if actual["assembled_triangles"] > 360_000:
    costs = sorted(((name, part["triangles"] * sum(p["part"] == name for p in placements))
                    for name, part in modules.items()), key=lambda item: item[1], reverse=True)
    raise ValueError(f'Triangle budget exceeded: {actual["assembled_triangles"]}; {costs[:8]}')
scene.name = "寺院庭院"
for name, point in anchors.items():
    marker = bpy.data.objects.new(name, None)
    marker.location = point
    marker.empty_display_size = .26
    courtyard.objects.link(marker)

if not args.blockout:
    for obj in library.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = next(iter(library.objects))
    bpy.ops.export_scene.gltf(filepath=str(args.assets / "ruined-temple-kit.glb"),
                              export_format="GLB", use_selection=True, export_animations=False)
    for obj in library.objects:
        obj.select_set(False)
    (args.assets / "ruined-temple-recipe.json").write_text(json.dumps(actual,indent=2)+"\n")
    gallery = bpy.data.scenes.new("模块库")
    gallery.unit_settings.system = "METRIC"
    gallery.collection.children.link(library)
    for i, obj in enumerate(library.objects):
        obj.location = (i % 5 * 17, i // 5 * 17, 0)
bpy.context.view_layer.layer_collection.children[library.name].exclude = True

if args.concept and not args.blockout:
    image = bpy.data.images.load(str(args.concept.resolve()))
    image.pack()
    reference = bpy.data.objects.new("寺院概念图",None)
    reference.empty_display_type = "IMAGE"
    reference.data = image
    reference.empty_display_size = 12
    reference.location = (16,5,4)
    reference.rotation_euler.x = math.pi/2
    studio.objects.link(reference)
    reference.hide_render = True

world = bpy.data.worlds.new("Overcast limestone")
scene.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (.53,.61,.70,1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = .52
scene.render.engine = "CYCLES"
scene.cycles.samples = 12 if args.blockout else 26
scene.cycles.use_denoising = False
scene.view_settings.view_transform = "AgX"
scene.view_settings.exposure = .37
scene.render.threads_mode = "FIXED"
scene.render.threads = 8
scene.render.resolution_x = 960 if args.blockout else 1440
scene.render.resolution_y = 720 if args.blockout else 1080
scene.render.resolution_percentage = 100

def aim(obj, target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()

def camera(name, point, target, scale=None):
    data = bpy.data.cameras.new(name)
    obj = bpy.data.objects.new(name,data)
    studio.objects.link(obj)
    obj.location = point
    aim(obj,target)
    if scale:
        data.type = "ORTHO"
        data.ortho_scale = scale
    else:
        data.lens = 28
    return obj

sun_data = bpy.data.lights.new("Overcast sun","SUN")
sun_data.energy = 2.22
sun_data.angle = .31
sun_obj = bpy.data.objects.new("Overcast sun",sun_data)
studio.objects.link(sun_obj)
sun_obj.location = (-14,-15,24)
aim(sun_obj,(0,0,0))
view = camera("Overview", (16,-77,62),(0,-.8,.9),75)
approach = camera("From the courtyard", (3.75,-8.7,3.1),(0,4.36,1.72))
bell_view = camera("Bell courtyard", (12.62,-8.75,2.85),(17.0,3.30,1.9))
rear_view = camera("Archive courtyard", (-6.40,13.05,3.10),(0,22.36,2.83))
west_view = camera("Stelae courtyard", (-13.30,-8.85,2.72),(-17.33,2.15,1.46))
scene.camera = view
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            space = area.spaces.active
            space.shading.color_type = "MATERIAL"
            space.clip_end = 500
            space.region_3d.view_perspective = "CAMERA"
            space.overlay.show_overlays = False

bpy.context.preferences.filepaths.save_version = 0
name = "temple-blockout" if args.blockout else "ruined-temple"
bpy.ops.wm.save_as_mainfile(filepath=str(args.delivery / (name+".blend")), compress=True)
scene.render.image_settings.file_format = "PNG" if args.blockout else "JPEG"
scene.render.image_settings.quality = 94
shots = [(view,"overview"), (approach,"courtyard"), (bell_view,"east"),
         (rear_view,"rear"), (west_view,"west")]
for cam, filename in shots[:2] if args.blockout else shots:
    scene.camera = cam
    scene.render.filepath = str(args.delivery / f"{name}-{filename}.{'png' if args.blockout else 'jpg'}")
    bpy.ops.render.render(write_still=True)
print(f"{len(modules)} modules, {len(placements)} instances, {actual['assembled_triangles']} courtyard triangles")
