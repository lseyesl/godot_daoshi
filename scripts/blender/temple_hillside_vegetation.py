"""Model trees, understory and rock groups along the temple approach."""
import math
import random

from mathutils import Vector


PALETTE = {
    "bark": "575142 625948 433f37",
    "canopy": "63734a 687b4e 758253",
    "canopy_shade": "475e42 4e6744 5c7049",
    "pine": "3e5649 4b6451 5a7158",
    "fern": "617b4f 6e8255 516e47",
    "grass_tip": "818554 8b8d61 6f804f",
    "aster": "e4ddba d0caac",
    "violet": "a79cb8 8f85a1",
    "ochre_flower": "c6a45f d2ae69",
    "pollen": "b48e4d",
    "granite": "686d69 73766f 606764",
    "granite_shade": "565f5c 626966",
    "lichen": "8b8865 727e57",
}


def faceted_volume(surface, center, size, angle, colors, rng, lichen=False, ridge=False):
    x,y,z = center
    a,b,h = size
    sides = 7
    ring_angles = [angle+math.tau*(i+rng.uniform(-.11,.11))/sides for i in range(sides)]
    rings = []
    for level,radius,shift in ((-.71,.64,-.08),(-.18,1,0),(.52,.75,.12)):
        rings.append([
            Vector((x+a*(radius*math.cos(t)*rng.uniform(.88,1.10)+shift),
                    y+b*radius*math.sin(t)*rng.uniform(.87,1.09),
                    z+h*(level+rng.uniform(-.09,.09))))
            for t in ring_angles
        ])

    def panel(points, color):
        surface.add(points, [(0,1,2)], color)

    foot = Vector((x,y,z-.80*h))
    crown = Vector((x+(.43 if ridge else .12)*a,y+.06*b,z+.90*h))
    for i in range(sides):
        j = (i+1)%sides
        panel([foot,rings[0][j],rings[0][i]],colors[1])
        for level, lower, upper in ((0,rings[0],rings[1]),(1,rings[1],rings[2])):
            panel([lower[i],lower[j],upper[i]],colors[level])
            panel([lower[j],upper[j],upper[i]],colors[0])
        tri = [rings[2][i],rings[2][j],crown]
        panel(tri,colors[0])
        if lichen and (i % 2 or i == 5):
            normal = (tri[1]-tri[0]).cross(tri[2]-tri[0]).normalized()
            center = sum(tri, Vector())/3
            chip = [center.lerp(point,rng.uniform(.27,.62))+normal*.009 for point in tri]
            panel(chip,"lichen")


def tree(surface, x, y, ground, height, kind, rng):
    origin = Vector((x,y,ground))
    offsets = [(0,0,-.14),(-.15,.05,.25),(.14,-.13,.47),(.31,.10,.69),
               (.12,.17,.87),(-.21,.38,1.0)]
    joints = [origin+Vector((a*height*.48,b*height*.48,z*height if z>=0 else z))
              for a,b,z in offsets]
    radii = [height*s for s in (.060,.037,.028,.019,.012,.004)]
    for i in range(len(joints)-1):
        surface.rod(joints[i],joints[i+1],radii[i],radii[i+1]+.015,"bark",8 if i<2 else 6)
    for i in range(5):
        angle = i*math.tau/5 + rng.uniform(-.2,.2)
        root = origin + Vector((math.cos(angle)*radii[0]*2.7,math.sin(angle)*radii[0]*2.2,.02))
        surface.rod(origin+Vector((0,0,.38)),root,radii[0]*.43,.035,"bark",5)
    for i in range(7):
        angle = i*2.40 + rng.uniform(-.29,.29)
        rank = min(4, 2+i//3)
        size = height*((.28-.022*i) if kind=="pine" else (.21+.013*(i%2)))
        direction = Vector((math.cos(angle),math.sin(angle),0))
        junction = joints[rank]+direction*size*.59+Vector((0,0,height*.042))
        end = junction+direction*size*.70+Vector((0,0,height*(.061 if kind=="pine" else .109)))
        surface.rod(joints[rank],junction,radii[rank]*.54,.077,"bark",6)
        surface.rod(junction,end,.081,.029,"bark",5)
        if kind=="dead":
            finish = end+direction*.57+Vector((-.12,.23,.72))
            surface.rod(end,finish,.029,.009,"bark",5)
            continue
        radius = size*(.78 if kind=="pine" else .88)
        vertical = radius*(.34 if kind=="pine" else .61)
        colors = ("pine","canopy_shade") if kind=="pine" else ("canopy","canopy_shade")
        faceted_volume(surface,end,(radius,radius*.79,vertical),angle,colors,rng,ridge=kind=="pine")
        if i < 4 and kind == "broadleaf":
            tuft = end+direction*.43+Vector((.1,-.25,vertical*.70))
            faceted_volume(surface,tuft,(radius*.61,radius*.60,vertical*.72),angle,colors,rng)
    if kind!="dead":
        color = "pine" if kind=="pine" else "canopy"
        center = joints[-1]-Vector((0,0,.14))
        faceted_volume(surface,center,(height*.104,height*.101,height*.10),.49,(color,"canopy_shade"),rng)


def ground_plants(mesh, point, stem_count, rng, kind):
    x,y,z = point
    for i in range(stem_count):
        angle = rng.uniform(0,math.tau)
        spread = rng.uniform(.025,.24)
        root = Vector((x+spread*math.cos(angle),y+spread*math.sin(angle),z-.025))
        h = rng.uniform(.16,.49) if kind != "reed" else rng.uniform(.31,.75)
        tilt = Vector((math.cos(angle)*h*.28,math.sin(angle)*h*.28,0))
        mid = root+tilt*.27+Vector((0,0,h*.51))
        tip = root+tilt+Vector((0,0,h))
        width = Vector((-math.sin(angle),math.cos(angle),0))*rng.uniform(.020,.041)
        blade = "grass_tip" if i%3 == 0 else "fern"
        mesh.add([root-width*.33,root+width*.33,mid+width,tip,mid-width],
                 [(0,1,2),(0,2,4),(4,2,3)],blade)
        if kind=="fern":
            for pair in range(3):
                t=.34+pair*.17
                at=root.lerp(tip,t)
                for side in (-1,1):
                    end=at+width*side*(3.1-pair*.47)+tilt*.41
                    mesh.add([at,end,at+Vector((.035,.018,.047))],[(0,1,2)],"fern")
        elif kind=="reed" and i%3==0:
            mesh.rod(tip-Vector((0,0,.042)),tip+Vector((0,0,.075)),.020,.011,"wood",5)


def bloom(mesh, x, y, ground, color, rng):
    height = rng.uniform(.17,.38)
    start = Vector((x,y,ground-.018))
    top = start+Vector((rng.uniform(-.09,.09),rng.uniform(-.08,.08),height))
    mesh.rod(start,top,.009,.006,"fern",4)
    for side in (-1,1):
        a = start.lerp(top,.44 if side==1 else .62)
        b = a+Vector((side*.088,side*.035,.05))
        mesh.add([a,b,a+Vector((.018,-.035,.009))],[(0,1,2)],"fern")
    angle = rng.uniform(0,math.tau)
    size = rng.uniform(.034,.057)
    petals = 6 if color=="aster" else 5
    for i in range(petals):
        a = angle+math.tau*i/petals
        direction = Vector((math.cos(a),math.sin(a),.15))
        cross = Vector((-math.sin(a),math.cos(a),.1))
        mesh.add([top,top+direction*size*.77-cross*size*.44,top+direction*size,top+direction*size*.72+cross*size*.45],
                 [(0,1,2),(0,2,3)],color)
    mesh.rod(top-Vector((0,0,.013)),top+Vector((0,0,.014)),size*.25,size*.23,"pollen",5)


def build_natural_detail(surface_type, ground_height, path_y, creek_x):
    rng = random.Random(60719)
    hard = surface_type()

    tree_sites = [
        (24.7,9.25,6.7,"broadleaf"), (26.8,17.4,8.1,"broadleaf"),
        (31.8,9.15,7.3,"broadleaf"), (32.1,18.35,8.6,"pine"),
        (35.8,10.0,7.4,"dead"), (35.1,22.4,8.6,"broadleaf"),
        (43.6,11.0,7.3,"broadleaf"), (45.3,20.3,8.8,"pine"),
        (47.5,11.4,8.1,"broadleaf"), (47.4,23.8,8.2,"pine"),
        (51.2,15.45,8.4,"broadleaf"), (52.6,23.9,8.7,"broadleaf"),
        (55.5,15.9,9.5,"pine"), (57.2,27.65,8.6,"pine"),
        (60.3,20.04,8.4,"broadleaf"), (62.2,29.95,9.2,"pine"),
        (66.3,21.9,7.6,"broadleaf"), (67.1,33.75,9.5,"pine"),
        (69.7,21.3,8.7,"broadleaf"), (70.25,34.1,8.8,"pine"),
        (52.0,32.7,8.4,"broadleaf"), (48.1,35.8,7.8,"pine"),
        (31.6,29.2,7.2,"broadleaf"), (40.9,29.4,7.9,"dead"),
        (46.2,4.8,7.5,"pine"), (60.5,10.4,8.6,"broadleaf"),
    ]
    for i,(x,y,scale,kind) in enumerate(tree_sites):
        ground = ground_height(x,y)
        model = surface_type()
        tree(model,x,y,ground,scale,kind,rng)
        model.object(f"HillsideTree_{kind}_{i:02d}")
        radius=scale*.067
        hard.rod((x,y,ground-.22),(x,y,ground+2.05),radius,radius*.67,"bark",8)

    rock_sites = [
        (27.8,15.58,1.36), (30.6,10.06,1.10), (34.0,18.19,1.52),
        (36.25,18.72,1.20), (37.16,11.65,1.44), (37.39,19.89,1.23),
        (41.41,19.77,1.02), (42.72,12.02,1.37), (44.28,19.70,1.64),
        (47.3,13.63,1.41), (49.3,21.95,1.24), (53.82,16.9,1.90),
        (55.9,25.46,1.37), (57.0,18.02,1.47), (59.9,28.11,2.09),
        (60.8,21.21,1.45), (63.25,29.49,1.83), (65.72,21.52,2.13),
        (67.03,30.95,1.61), (66.85,17.5,2.27), (67.42,36.7,2.26),
        (71.5,22.78,1.12), (71.8,31.9,1.23),
    ]
    rocks = surface_type()
    for i,(x,y,radius) in enumerate(rock_sites):
        for piece in range(3):
            angle = rng.uniform(0,math.tau)
            s=radius*(1 if piece==0 else rng.uniform(.32,.52))
            if piece:
                px,py=x+s*math.cos(angle)*1.18,y+s*math.sin(angle)*.93
            else:
                px,py=x,y
            z = ground_height(px,py)
            h = s*rng.uniform(.66,.96)
            faceted_volume(rocks,(px,py,z+h*.19),(s,s*rng.uniform(.60,.87),h),
                           angle,("granite","granite_shade"),rng,lichen=True,ridge=i%2==0)
            if piece==0:
                hard.rod((px,py,z-h*.32),(px+.1*s,py,z+h*.87),s*.59,s*.48,"granite",7)
    rocks.object("HillsideRockGroups")
    hard.object("Collision_LandscapeFeatures")

    for band in range(4):
        plants = surface_type()
        flowers = surface_type()
        for i in range(47):
            x = 22.5 + band*12 + rng.uniform(0,11.6)
            sign = -1 if rng.random()<.5 else 1
            y=path_y(x)+sign*rng.uniform(1.53,3.9)
            if abs(x-creek_x(y))<2.78 or (x<23.5 and x<18.7+abs(y-13.15)):
                continue
            ground=ground_height(x,y)
            ground_plants(plants,(x,y,ground),rng.randint(5,10),rng,"fern" if i%4==0 else "grass")
            if rng.random()<.69:
                flower_color=rng.choice(("aster","aster","violet","ochre_flower"))
                for stem in range(rng.randint(3,7)):
                    a,b=x+rng.uniform(-.31,.31),y+rng.uniform(-.28,.28)
                    bloom(flowers,a,b,ground_height(a,b),flower_color,rng)
        plants.object(f"HillsideUnderstory_{band}")
        flowers.object(f"HillsideWildflowers_{band}")

    reeds = surface_type()
    for i in range(58):
        y = rng.uniform(-3,53)
        if abs(y-15.70)<1.94:
            continue
        x=creek_x(y)+rng.choice((-1,1))*rng.uniform(1.90,3.11)
        z=ground_height(x,y)
        if z>-.43:
            ground_plants(reeds,(x,y,z),rng.randint(5,10),rng,"reed")
    reeds.object("CreekReeds")
    print(f"{len(tree_sites)} large trees, {len(rock_sites)} rock groups and 4 understory strips")
