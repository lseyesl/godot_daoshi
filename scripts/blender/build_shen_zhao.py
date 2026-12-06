"""Build the editable static character refinement in a task-owned collection."""
from math import cos, sin, pi
from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/characters/shen_zhao"
scene = bpy.context.scene
for label in ("Shen Zhao", "Shen Zhao Studio"):
    previous = bpy.data.collections.get(label)
    if previous:
        for obj in list(previous.objects):
            bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.collections.remove(previous)
if set(scene.objects.keys()) == {"Cube", "Camera", "Light"}:
    for obj in list(scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)

character = bpy.data.collections.new("Shen Zhao")
studio = bpy.data.collections.new("Shen Zhao Studio")
scene.collection.children.link(character)
scene.collection.children.link(studio)

def material(name, rgba, roughness=.78, metal=0, fabric=False):
    m = bpy.data.materials.get(name+" | V3") or bpy.data.materials.new(name+" | V3")
    m.diffuse_color = (*rgba, 1)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = m.diffuse_color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metal
    if fabric and not nodes.get("Coarse cloth grain"):
        grain = nodes.new("ShaderNodeTexNoise")
        grain.name = "Coarse cloth grain"
        grain.inputs["Scale"].default_value = 155
        bump = nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = .34
        bump.inputs["Distance"].default_value = .0012
        m.node_tree.links.new(grain.outputs["Fac"], bump.inputs["Height"])
        m.node_tree.links.new(bump.outputs["Normal"], bsdf.inputs["Normal"])
    if fabric and not nodes.get("Uneven cloth fade"):
        variation = nodes.new("ShaderNodeTexNoise")
        variation.name = "Uneven cloth fade"
        variation.inputs["Scale"].default_value = 36
        ramp = nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position = .24
        ramp.color_ramp.elements[0].color = tuple(c*.71 for c in rgba)+(1,)
        ramp.color_ramp.elements[1].position = .78
        ramp.color_ramp.elements[1].color = tuple(c*1.48 for c in rgba)+(1,)
        weave_x = nodes.new("ShaderNodeTexWave")
        weave_y = nodes.new("ShaderNodeTexWave")
        weave_y.bands_direction = "Z"
        for wave in (weave_x,weave_y):
            wave.inputs["Scale"].default_value=172
            wave.inputs["Distortion"].default_value=1.8
        thread_mix=nodes.new("ShaderNodeMath")
        thread_mix.operation="MULTIPLY"
        m.node_tree.links.new(weave_x.outputs["Fac"],thread_mix.inputs[0])
        m.node_tree.links.new(weave_y.outputs["Fac"],thread_mix.inputs[1])
        m.node_tree.links.new(variation.outputs["Fac"], ramp.inputs["Fac"])
        fabric_relief=nodes.new("ShaderNodeBump")
        fabric_relief.inputs["Strength"].default_value=.15
        fabric_relief.inputs["Distance"].default_value=.0005
        m.node_tree.links.new(thread_mix.outputs[0],fabric_relief.inputs["Height"])
        m.node_tree.links.new(bsdf.inputs["Normal"].links[0].from_socket,fabric_relief.inputs["Normal"])
        m.node_tree.links.new(fabric_relief.outputs["Normal"],bsdf.inputs["Normal"])
        m.node_tree.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    return m

robe = material("Faded indigo hemp", (.032,.036,.043), fabric=True)
edge = material("Worn indigo edges", (.043,.044,.049), fabric=True)
linen = material("Ash linen", (.32,.27,.21), fabric=True)
patch = material("Pale shoulder patch", (.245,.204,.164), fabric=True)
sash = material("Brown waist cloth", (.057,.038,.028), fabric=True)
pants = material("Charcoal trousers", (.088,.076,.064), fabric=True)
black = material("Black headcloth and wraps", (.035,.031,.031), fabric=True)
hair = material("Black tied hair", (.029,.021,.018), .57)
stitch = material("Old linen thread", (.103,.077,.055))
wrap_cloth = material("Dusty flat leg bindings", (.063,.054,.046), fabric=True)
skin = material("Weathered warm skin", (.32,.157,.096), .69)
brass = material("Aged ritual brass", (.24,.132,.051), .53, .75)
iron = material("Dark hanging rings", (.08,.067,.052), .47, .66)
paper = material("Ochre charm paper", (.55,.337,.11))
red = material("Faded sash cord", (.22,.064,.043))
sole = material("Dust on boot soles", (.125,.106,.082))

def mesh(name, verts, faces, mat, collection=character, smooth=True):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    collection.objects.link(obj)
    data.materials.append(mat)
    for p in data.polygons:
        p.use_smooth = smooth
    return obj

def loft(name, rings, mat, sides=48, fold=.0, sector=None, wall=0, hem=0):
    # A ring is (center x, center y, height, radius x, radius y).
    start, end = sector or (0, 2*pi)
    count = sides + bool(sector)
    verts = []
    for j,(x,y,z,rx,ry) in enumerate(rings):
        for i in range(count):
            a = start + (end-start)*i/sides
            ripple = 1 + fold*(sin(7*a+.37*j)+.42*sin(12*a-.28*j))
            wear = hem * max(0, 1-j/3) * (sin(11*a)+.45*sin(23*a))
            verts.append((x+rx*cos(a)*ripple,y+ry*sin(a)*ripple,z+wear))
    faces=[]
    for j in range(len(rings)-1):
        for i in range(sides):
            n = (i+1)%count
            faces.append((j*count+i,j*count+n,(j+1)*count+n,(j+1)*count+i))
    if not sector and not wall:
        faces += [tuple(reversed(range(count))), tuple(range(len(verts)-count,len(verts)))]
    obj=mesh(name, verts, faces, mat)
    if wall:
        thick=obj.modifiers.new("Fabric thickness","SOLIDIFY")
        thick.thickness=wall
    return obj

def ellipsoid(name, location, scale, mat):
    rings = [(location[0],location[1],location[2]+scale[2]*sin(a),
              scale[0]*cos(a),scale[1]*cos(a))
             for a in [-pi/2+.002+i*(pi-.004)/20 for i in range(21)]]
    return loft(name,rings,mat,32)

def line(name, points, radius, mat):
    spl=bpy.data.curves.new(name,"CURVE")
    spl.dimensions="3D"
    spl.bevel_depth=radius
    spl.bevel_resolution=2
    curve=spl.splines.new("POLY")
    curve.points.add(len(points)-1)
    for point, xyz in zip(curve.points,points):
        point.co=(*xyz,1)
    obj=bpy.data.objects.new(name,spl)
    character.objects.link(obj)
    spl.materials.append(mat)
    return obj

def slab(name, center, size, mat, bevel=.004):
    x,y,z=center
    a,b,c=(k*.5 for k in size)
    verts=[(x+i*a,y+j*b,z+k*c) for k in (-1,1) for j in (-1,1) for i in (-1,1)]
    o=mesh(name,verts,[(2,3,1,0),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)],mat,smooth=False)
    mod=o.modifiers.new("Soft corners","BEVEL")
    mod.width=bevel
    mod.segments=3
    return o

base = ROOT / ".agents/skills/blender-python-modeling/assets/characters/Human-Base-Bodies.blend"
with bpy.data.libraries.load(str(base),link=False) as (source,target):
    target.objects=[n for n in source.objects if n.startswith("GEO-body_male_realistic")]
for obj in target.objects:
    character.objects.link(obj)
    obj.parent=None
    obj.location.x += 2.2643022537231445
    obj.animation_data_clear()
    if "eye" not in obj.name:
        obj.name="Body | connected human base"
        obj.data.materials.clear()
        obj.data.materials.append(skin)
        for poly in obj.data.polygons:
            poly.material_index=0
        for vertex in obj.data.vertices:
            x,y,z = vertex.co
            if 1.485 < z < 1.59:
                weight = sin(pi*(z-1.485)/.105)
                vertex.co.x = x*(1-.075*weight)
                if y < -.07:
                    vertex.co.y += .010*weight*max(0,1-abs(abs(x)-.056)/.025)
                    vertex.co.y -= .006*max(0,1-abs(x)/.023)*max(0,1-abs(z-1.536)/.035)
            if abs(x) > .22 and z < 1.25:
                inward = .036 * min(1, max(0,(1.26-z)/.29))
                inward *= min(1,(abs(x)-.22)/.06)
                vertex.co.x -= inward if x>0 else -inward
        obj.data.update()
        group=obj.vertex_groups.new(name="Covered by clothing")
        covered=[v.index for v in obj.data.vertices
                 if v.co.z < 1.427 and not (.68 < v.co.z < .997 and abs(v.co.x) > .255)]
        group.add(covered,1,"REPLACE")
        mask=obj.modifiers.new("Hide covered body • disable for limb review","MASK")
        mask.vertex_group=group.name
        mask.invert_vertex_group=True
    else:
        # Replace external material dependencies while preserving a directional iris.
        obj.data.materials.clear()
        obj.data.materials.append(material("Muted sclera",(.15,.108,.080),.56))
        obj.data.materials.append(material("Dark iris",(.041,.025,.018),.28))
        cy=min(v.co.y for v in obj.data.vertices)
        for poly in obj.data.polygons:
            poly.material_index=int(sum(obj.data.vertices[i].co.y for i in poly.vertices)/len(poly.vertices) < cy+.0055)

loft("Linen undercollar",[(0,0,1.25,.092,.104),(0,0,1.40,.089,.078),
                          (0,-.008,1.47,.066,.071)],linen,wall=.004)
loft("Coat body",[(0,.008,1.023,.143,.109),(0,.005,1.059,.151,.113),
                 (0,0,1.13,.175,.133),(0,0,1.24,.186,.122),
                 (0,.011,1.34,.207,.108),(0,.009,1.404,.148,.084),
                 (0,.005,1.437,.083,.074)],robe,fold=.060,wall=.006)
loft("Back standing collar",[(0,.004,1.413,.124,.091),(0,.002,1.437,.085,.082),
                            (0,-.004,1.474,.071,.078)],edge,sector=(.08,pi-.08),wall=.004)
def ribbon(name,points,width,mat):
    verts=[]
    for x,y,z in points:
        verts.extend([(x-width,y,z-width*.6),(x+width,y,z+width*.6)])
    obj=mesh(name,verts,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(points)-1)],mat)
    obj.modifiers.new("Fold thickness","SOLIDIFY").thickness=.006

# A short inside V and a single broad lapel define the crossover.
ribbon("Linen collar right",[(-.064,-.064,1.458),(-.096,-.097,1.407),(-.070,-.127,1.35),(-.027,-.145,1.306)],.009,linen)
ribbon("Linen collar left",[(.051,-.069,1.459),(.082,-.107,1.405),(.057,-.139,1.352),(-.027,-.145,1.306)],.010,linen)
ribbon("Crossed indigo facing",[(.079,-.085,1.453),(.108,-.115,1.401),(.081,-.134,1.343),(.012,-.144,1.275),(-.067,-.139,1.202),(-.121,-.123,1.137),(-.145,-.109,1.059)],.024,edge)

# The front and back panels span the middle. Narrow side vents open below the hip.
for name,sector in [("front",(pi+.075,2*pi-.075)),("back",(.075,pi-.075))]:
    skirt=[(0,.008,.423,.224,.171),(0,.009,.448,.230,.174),(0,.01,.50,.228,.178),
           (0,.01,.57,.227,.176),(0,.01,.64,.220,.167),(0,.01,.72,.213,.161),
           (0,.011,.82,.201,.146),(0,.011,.93,.181,.130),(0,.010,1.010,.159,.116),(0,.009,1.039,.145,.104)]
    loft("Split coat panel "+name,skirt,robe,sides=72,fold=.091,sector=sector,wall=.004,hem=.0035)

for s,label in [(-1,"R"),(1,"L")]:
    sleeve=[(s*.286,-.044,.948,.075,.074),(s*.282,-.039,.962,.079,.080),
            (s*.276,-.029,1.007,.078,.083),(s*.266,-.014,1.064,.072,.072),
            (s*.244,-.004,1.114,.076,.078),(s*.228,.003,1.155,.073,.077),
            (s*.208,.010,1.231,.076,.088),(s*.176,.012,1.314,.078,.088),
            (s*.153,.017,1.365,.068,.067)]
    loft("Wide sleeve "+label,sleeve,robe,sides=56,fold=.091,wall=.005,hem=.002)
    cuff=[(x,y,z,rx+.002,ry+.002) for x,y,z,rx,ry in sleeve[:2]]
    loft("Sleeve cuff binding "+label,cuff,edge,sides=56,fold=.091,wall=.006,hem=.002)
    leg=[(s*.134,.018,.22,.062,.065),(s*.137,.028,.285,.087,.081),
         (s*.138,.022,.37,.082,.08),(s*.125,.012,.51,.09,.087),
         (s*.105,.009,.68,.092,.084),(s*.093,.011,.84,.081,.075)]
    loft("Gathered trouser leg "+label,leg,pants,fold=.063)
    loft("Cloth boot "+label,[(s*.134,-.029,.015,.076,.14),(s*.134,-.031,.043,.075,.137),
         (s*.134,-.027,.068,.071,.133),(s*.134,.025,.115,.06,.076),
         (s*.134,.024,.172,.055,.064),(s*.134,.023,.25,.066,.074)],black,fold=.015)
    loft("Dusty sole "+label,[(s*.134,-.031,.001,.073,.138),(s*.134,-.031,.02,.076,.14)],sole)
    for direction in (-1,1):
        verts=[]
        for i in range(121):
            t=i/120
            angle=direction*2*pi*2.25*t + direction*.3
            lift=.0015 if direction==1 else .005
            rx=.060+.013*t+lift
            ry=.073+.010*t+lift
            z=.115+.145*t+(.004 if direction==1 else 0)
            for edge_sign in (-1,1):
                verts.append((s*.134+rx*cos(angle),.024+ry*sin(angle),
                              z+edge_sign*(.014+.0015*sin(angle*2))))
        band=mesh("Flat crossed gaiter "+label,verts,
                  [(2*i,2*i+1,2*i+3,2*i+2) for i in range(120)],wrap_cloth)
        band.modifiers.new("Cloth strip thickness","SOLIDIFY").thickness=.003

# Staggered, fully wrapped pieces with uneven top and bottom edges.
for index in range(4):
    verts=[]
    z=.994+.024*index
    for i in range(96):
        a=2*pi*i/96
        wave=.020*sin(a+1.35*index)+.003*sin(4*a-.4*index)
        rx=.186-.004*index+.002*cos(4*a)
        ry=.150-.003*index+.003*sin(3*a)
        verts.extend([(rx*cos(a),.010+ry*sin(a),z+wave),
                      ((rx+.0015)*cos(a),.010+(ry+.002)*sin(a),z+.019+wave),
                      ((rx-.002)*cos(a),.010+(ry-.002)*sin(a),z+.032+wave)])
    wrap=mesh("Wound waist cloth",verts,
              [(3*i+j,3*((i+1)%96)+j,3*((i+1)%96)+j+1,3*i+j+1)
               for i in range(96) for j in range(2)],sash)
    wrap.modifiers.new("Waist cloth thickness","SOLIDIFY").thickness=.003
ellipsoid("Sash knot",(.023,-.151,1.021),(.024,.021,.024),sash)
ribbon("Sash long tail",[(.023,-.169,1.019),(.022,-.177,.941),(.025,-.180,.835),(.035,-.185,.700),(.030,-.190,.564)],.027,sash)
ribbon("Sash short tail",[(.037,-.169,1.016),(.056,-.176,.953),(.060,-.176,.826),(.064,-.187,.648)],.021,sash)

# Project the repair onto the highest sampled surface of the right shoulder.
from mathutils.bvhtree import BVHTree
bpy.context.view_layer.update()
graph=bpy.context.evaluated_depsgraph_get()
wrap=[BVHTree.FromObject(character.objects[name],graph)
      for name in ("Wide sleeve R","Coat body")]
verts=[]
rows, cols=12, 25
for j in range(rows):
    t=j/(rows-1)
    for k in range(cols):
        arc=(k/(cols-1)*2-1)*(1.83-.13*t)
        x=-.108-(.130+.020*sin(arc))*t+.004*sin(2*k+j)
        center=Vector((x,.015,1.317-.035*t))
        direction=Vector((0,sin(arc),cos(arc)))
        start=center+direction*.33
        hits=[tree.ray_cast(start,-direction)[0] for tree in wrap]
        surface=min((hit for hit in hits if hit is not None),
                    key=lambda hit:(hit-start).length,default=center)
        verts.append(surface+direction*.005)
shoulder=mesh("Pale repaired right shoulder",verts,
              [(j*cols+k,(j+1)*cols+k,(j+1)*cols+k+1,j*cols+k+1)
               for j in range(rows-1) for k in range(cols-1)],patch)
shoulder.modifiers.new("Patch thickness","SOLIDIFY").thickness=.0025

edges=[[(k,k+cols) for k in range(1,cols-1,2)],
       [((rows-1)*cols+k,(rows-2)*cols+k) for k in range(1,cols-1,2)],
       [(j*cols,j*cols+1) for j in range(1,rows-1)],
       [(j*cols+cols-1,j*cols+cols-2) for j in range(1,rows-1)]]
for edge_pairs in edges:
    for outer, inner in edge_pairs:
        start=Vector(verts[outer])
        direction=Vector((0,start.y-.015,start.z-1.29)).normalized()
        lift=direction*.002
        line("Shoulder repair stitches",[start+lift,start.lerp(Vector(verts[inner]),.72)+lift],
             .0012,stitch)

loft("Black folded headcloth",[(0,-.021,1.596,.083,.086),(0,-.027,1.617,.088,.096),
    (0,-.029,1.653,.085,.097),(0,-.025,1.697,.079,.084),
    (-.003,-.024,1.713,.082,.067),(-.006,-.023,1.725,.079,.055),
    (-.009,-.020,1.732,.069,.044)],black,fold=.088)
ellipsoid("Low tied bun",(0,.055,1.582),(.049,.031,.039),hair)
ellipsoid("Headcloth rear knot",(0,.075,1.632),(.025,.020,.015),black)
for j in range(3):
    line("Diagonal headcloth fold",[(.086*cos(a),-.027+.091*sin(a),1.628+j*.017+.017*cos(a+.66))
       for a in [i*2*pi/96 for i in range(97)]],.0035,black)

# Small fitted facial lines read in the studio camera without adding heavy masses.
body=bpy.data.objects["Body | connected human base"]
bpy.context.view_layer.update()
tree=BVHTree.FromObject(body,bpy.context.evaluated_depsgraph_get())
def facial_strokes(name,coords,thickness):
    pts=[]
    for x,z in coords:
        hit,normal,_,_=tree.ray_cast((x,-.35,z),(0,1,0))
        if hit is not None:
            pts.append(hit+normal*.0009)
    if len(pts)>1:
        line(name,pts,thickness,hair)
for s in (-1,1):
    facial_strokes("Slender moustache",[(s*x,z) for x,z in [(.006,1.514),(.015,1.515),(.025,1.510),(.036,1.503)]],.0028)
    facial_strokes("Weathered brow",[(s*x,z) for x,z in [(.016,1.595),(.031,1.600),(.046,1.598),(.057,1.593)]],.0025)
for k in range(-3,4):
    facial_strokes("Short chin beard",[(k*.004,1.484),(k*.003,1.475),(k*.002,1.465)],.002)

slab("R | stiff talisman pouch",(-.177,-.037,.874),(.045,.083,.139),linen)
slab("R | pouch facing",(-.202,-.039,.879),(.009,.076,.125),patch)
for i in range(3):
    slab("R | ochre folded charm",(-.184-i*.006,-.037,.937+i*.004),(.004,.058,.067),paper,.0008)
for z in (.888,.903):
    line("R | pouch binding",[(-.207,-.08,z),(-.207,.001,z),(-.152,.004,z),(-.15,-.079,z),(-.207,-.08,z)],.0024,red)
line("R | belt loop",[(-.16,-.049,1.023),(-.188,-.049,.972),(-.193,-.049,.937)],.004,sash)
line("R | binding tails",[(-.208,-.044,.905),(-.21,-.044,.886),(-.212,-.035,.862)],.0024,red)
for i in range(3):
    line("L | bell suspension ring",[(.183+.011*cos(a),-.025+.006*sin(a)*(i%2),.997-i*.022+.013*sin(a))
        for a in [j*2*pi/40 for j in range(41)]],.0028,iron)
bell=[(.189,-.026,z,r,r) for z,r in [(.852,.038),(.859,.037),(.865,.027),
      (.885,.02),(.909,.016),(.926,.012),(.935,.007)]]
loft("L | bell body",bell,brass,wall=.003)
loft("L | bell rolled lip",bell[:2],brass,wall=.004)
ellipsoid("L | bell clapper",(.189,-.026,.85),(.008,.008,.011),iron)
line("L | clapper hanger",[(.189,-.026,.856),(.189,-.026,.914)],.0025,iron)

for obj in character.objects:
    if obj.name.startswith("R |"):
        obj.location.x -= .020
        obj.location.z += .042
    if obj.name.startswith("L |"):
        obj.location.x -= .007
        obj.location.z += .041

# Apply the front-view proportion correction without changing object editability.
for obj in character.objects:
    obj.location.x *= .92
    obj.scale.x *= .92

def look(obj,point):
    obj.rotation_euler=(Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()

for name,location in [("Front",(0,-4,1.03)),("Back",(0,4,1.03)),
                      ("Right",(-4,0,1.03)),("Rear three-quarter",(-2.8,3.45,1.08))]:
    data=bpy.data.cameras.new(name)
    camera=bpy.data.objects.new(name,data)
    studio.objects.link(camera)
    camera.location=location
    data.type="ORTHO"
    data.ortho_scale=2.02
    look(camera,(0,0,.89))

for name,location,power,size in [("Key",(-3,-4,4.5),420,4),
                                 ("Fill",(3,-1,2.6),240,3),
                                 ("Rim",(0,3.0,3.3),500,2.6)]:
    data=bpy.data.lights.new(name,"AREA")
    data.energy=power
    data.shape="DISK"
    data.size=size
    obj=bpy.data.objects.new(name,data)
    studio.objects.link(obj)
    obj.location=location
    look(obj,(0,0,.95))

scene.unit_settings.system="METRIC"
scene.camera=studio.objects["Rear three-quarter"]
scene.world.color=(.13,.13,.13)
scene.render.engine="CYCLES"
scene.cycles.samples=12
scene.cycles.use_denoising=False
scene.render.resolution_x=500
scene.render.resolution_y=750
scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG"
scene.render.filepath="//shen-zhao-v3-preview.png"
scene["Asset stage"]="Static character refinement"
reference = bpy.data.images.load(str(OUT/"shen-zhao-reference-regenerated.png"), check_existing=True)
reference.pack()
reference.use_fake_user = True
scene["Reference"]=reference.name
scene["Body source"]="Blender Studio Human Base Meshes (CC0), realistic male"
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=="VIEW_3D":
            view=area.spaces.active
            view.region_3d.view_distance=2.7
            view.region_3d.view_location=(0,0,.9)
            view.region_3d.view_rotation=scene.camera.rotation_euler.to_quaternion()
            view.shading.color_type="MATERIAL"
scene.render.film_transparent=False
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"shen-zhao-v3.blend"))
print(f"Saved static character refinement · {len(character.objects)} objects")
