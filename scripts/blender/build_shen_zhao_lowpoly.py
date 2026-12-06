"""Build an independent stylized Shen Zhao asset and static Godot export."""
from math import cos, pi, sin
from pathlib import Path
import json
import os
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/characters/shen_zhao_lowpoly"
REFERENCE = OUT / "shen-zhao-lowpoly-reference.png"
BUILD = Path(os.environ.get("SHEN_LOW_BUILD", "/workspace/work/shen-lowpoly"))
BUILD.mkdir(parents=True, exist_ok=True)
OUT.mkdir(parents=True, exist_ok=True)

scene = bpy.context.scene
for obj in list(scene.objects):
    bpy.data.objects.remove(obj, do_unlink=True)
asset = bpy.data.collections.new("Shen Zhao | low poly")
studio = bpy.data.collections.new("Studio")
scene.collection.children.link(asset)
scene.collection.children.link(studio)

def mat(name, hexcode, metal=0, rough=.78):
    rgb = [int(hexcode[i:i+2],16)/255 for i in (0,2,4)]
    rgb = [x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in rgb]
    material = bpy.data.materials.new(name)
    material.diffuse_color=(*rgb,1)
    material.use_nodes=True
    shader=material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(*rgb,1)
    shader.inputs["Metallic"].default_value=metal
    shader.inputs["Roughness"].default_value=rough
    return material

blue=mat("Robe • ink teal","405761")
blue_light=mat("Robe fold • pale slate","536C73")
blue_mid=mat("Robe fold • weathered petrol","485F67")
blue_dark=mat("Robe lining • deep blue","2A3C47")
edge=mat("Robe piping","6B7B7D")
tan=mat("Right shoulder repair","AD9674")
tan_shadow=mat("Tan edge shadow","8F785B")
thread=mat("Ochre stitches","D6B87B")
linen=mat("Crossed linen","C4B89A")
belt=mat("Walnut sash","655143")
belt_dark=mat("Sash recess","4E4038")
belt_light=mat("Sash fold","816552")
pants=mat("Charcoal trousers","34373A")
pants_light=mat("Charcoal fold","46484A")
wrap=mat("Cotton gaiter","655F52")
wrap_dark=mat("Cotton gaiter shadow","4D4B42")
black=mat("Travel boot • dark charcoal","252A2E")
sole=mat("Worn boot sole","393332")
hair=mat("Ink hair and beard","2C2827")
hair_edge=mat("Hair plane","3D3633")
hat=mat("Headcloth • graphite blue","293A46")
hat_fold=mat("Headcloth fold • slate","3E525E")
skin=mat("Skin • warm ochre","B08264")
skin_light=mat("Skin • lit facet","C29371")
skin_dark=mat("Skin • warm shadow","956A54")
skin_red=mat("Lips and ears","946451")
eye_white=mat("Eye • muted linen","C0A993",0,.55)
eye_black=mat("Eye • deep umber","302927",0,.43)
brass=mat("Ritual bell • old brass","A6824A",.64,.38)
brass_edge=mat("Copper wear","CFAC67",.68,.32)
paper=mat("Talisman paper","DAB964")
paper_dark=mat("Talisman ink","815744")
red=mat("Cinnabar cord","8B443C")
iron=mat("Dark copper fittings","534739",.54,.51)

def mesh(name, vertices, faces, material, *, group=asset, closed=False):
    data=bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],faces)
    data.validate()
    data.update()
    obj=bpy.data.objects.new(name,data)
    group.objects.link(obj)
    for item in material:
        data.materials.append(item)
    if closed:
        import bmesh
        bm=bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(data)
        bm.free()
    return obj

def surface(name, rows, materials, *, sides=12, sector=None, cap=True, color=None, crease=None):
    start,stop=sector if sector else (0,2*pi)
    width=sides+1 if sector else sides
    vertices=[]
    for j,(x,y,z,rx,ry) in enumerate(rows):
        for i in range(width):
            a=start+(stop-start)*i/sides
            d=crease(j,a) if crease else 0
            vertices.append((x+(rx+d)*sin(a),y-(ry+d)*cos(a),z))
    faces=[]
    slots=[]
    for j in range(len(rows)-1):
        for i in range(sides):
            n=(i+1)%width
            faces.append((j*width+i,j*width+n,(j+1)*width+n,(j+1)*width+i))
            slots.append(color(j,i) if color else 0)
    if cap and not sector:
        faces.extend((tuple(reversed(range(width))),tuple(range(len(vertices)-width,len(vertices)))))
        slots.extend((0,0))
    obj=mesh(name,vertices,faces,materials,closed=bool(cap and not sector))
    for face,slot in zip(obj.data.polygons,slots):
        face.material_index=slot
    return obj

def rim(obj, amount):
    modifier=obj.modifiers.new("Fabric thickness","SOLIDIFY")
    modifier.thickness=amount

def path(name, points, radius, material, sides=5):
    verts=[]
    pts=list(map(Vector,points))
    for i,p in enumerate(pts):
        t=pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]
        t.normalize()
        reference=Vector((0,0,1)) if abs(t.z)<.92 else Vector((0,1,0))
        u=t.cross(reference).normalized()
        v=t.cross(u)
        for j in range(sides):
            a=2*pi*j/sides
            verts.append(p+radius*(u*cos(a)+v*sin(a)))
    faces=[(i*sides+j,i*sides+(j+1)%sides,(i+1)*sides+(j+1)%sides,(i+1)*sides+j)
           for i in range(len(pts)-1) for j in range(sides)]
    faces.extend((tuple(reversed(range(sides))),tuple(range((len(pts)-1)*sides,len(pts)*sides))))
    return mesh(name,verts,faces,[material],closed=True)

def bevel_box(name, center, dims, material, bevel):
    x,y,z=center
    a,b,c=(v/2 for v in dims)
    coords=[(x+i*a,y+j*b,z+k*c) for k in (-1,1) for j in (-1,1) for i in (-1,1)]
    ob=mesh(name,coords,[(2,3,1,0),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)],[material],closed=True)
    mod=ob.modifiers.new("One-step bevel","BEVEL")
    mod.width=bevel
    mod.segments=1
    return ob

def cloth_tape(name, row_centers, material, width):
    vertices=[]
    for x,y,z in row_centers:
        vertices.extend(((x-width/2,y,z-.002),(x+width/2,y,z+.002)))
    tape=mesh(name,vertices,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(row_centers)-1)],[material])
    rim(tape,.0025)
    return tape

def elliptic(name, center, size, material):
    x,y,z=center
    u,v,w=size
    return surface(name, [(x,y,z+d*w,u*r,v*r) for d,r in [(-1,.22),(-.58,.82),(0,1),(.59,.82),(1,.22)]],
                   [material],sides=8)

def ring(name, center, radius, thickness, material, turn=0):
    x,y,z=center
    points=[]
    for i in range(13):
        a=i*2*pi/12
        points.append((x+radius*cos(a)*cos(turn),y+radius*cos(a)*sin(turn),z+radius*sin(a)))
    return path(name,points,thickness,material,4)

def face_color(row, i):
    if i % 12 in (2,9):
        return 2
    if (i+2*row)%11==0:
        return 1
    return 0

# Reference controls: 554 px/m, sole at sheet y=1001. Values from the
# orthographic sheet use the base plane and one common scale in all views.
def height(pixel):
    return (1001-pixel)/554

waist_top=height(349)
waist_bottom=height(419)
cuff_level=height(437)
hem_level=height(730)

# A slender inner vest and a full continuous supported arm per side.
vest=surface("Inner cross-collar tunic",[(0,.019,1.02,.106,.075),(0,.012,1.21,.122,.095),
    (0,.013,1.381,.160,.091),(0,.011,1.459,.113,.066),(0,.009,1.51,.066,.056)],
    [blue_dark,blue,blue_mid],color=face_color)
neck=surface("Neck",[(0,.011,1.428,.051,.050),(0,.012,1.483,.046,.053),
    (0,.012,1.54,.049,.050),(0,.016,1.574,.053,.049)],[skin,skin_dark],sides=10,
    color=lambda j,i: int(i in (3,7)))
coat=surface("Upper robe",[(0,.015,1.062,.117,.073),(0,.013,1.143,.128,.084),
    (0,.017,1.199,.131,.087),(0,.008,1.29,.146,.098),(0,.015,1.384,.178,.107),
    (0,.015,1.441,.145,.083),(0,.010,1.504,.065,.057)],
    [blue,blue_mid,blue_dark],color=face_color,
    crease=lambda j,a:(.007*sin(3*a+.31*j)+.005*cos(5*a-.23*j))*sin(pi*(j+1)/8))
bpy.context.view_layer.update()
coat_tree=BVHTree.FromObject(coat,bpy.context.evaluated_depsgraph_get())

def lapel(name,rows,material,offset):
    verts=[]
    for section in rows:
        for x,z in section:
            hit,_,_,_=coat_tree.ray_cast((x,-.40,z),(0,1,0))
            depth=hit.y if hit is not None else -.034
            verts.append((x,depth-offset,z))
    obj=mesh(name,verts,[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(rows)-1)],[material])
    rim(obj,.0024)

lapel("Under collar edge",[
    ((-.057,1.494),(-.040,1.498)),((-.081,1.465),(-.050,1.478)),
    ((-.074,1.433),(-.036,1.445)),((-.053,1.395),(-.018,1.415)),
    ((-.019,1.364),(.007,1.391))],blue_dark,.0048)
lapel("Crossing wide ink lapel",[
    ((.036,1.502),(.058,1.496)),((.030,1.475),(.081,1.455)),
    ((.015,1.440),(.073,1.414)),((-.004,1.407),(.058,1.376)),
    ((-.027,1.367),(.034,1.337)),((-.059,1.329),(.000,1.297)),
    ((-.086,1.290),(-.029,1.258)),((-.114,1.246),(-.069,1.219)),
    ((-.127,1.195),(-.094,1.171))],blue_dark,.006)
lapel("Cream linen underlap",[
    ((-.044,1.499),(-.026,1.505)),((-.057,1.471),(-.036,1.482)),
    ((-.050,1.449),(-.026,1.455)),((-.036,1.427),(-.015,1.437)),
    ((-.013,1.403),(.004,1.412))],linen,.0085)
lapel("Cream linen overlap",[
    ((.024,1.505),(.041,1.501)),((.020,1.477),(.040,1.467)),
    ((.007,1.446),(.027,1.434)),((-.008,1.418),(.012,1.407)),
    ((-.023,1.400),(-.004,1.390))],linen,.010)

sleeves={}
for side,label in [(-1,"R"),(1,"L")]:
    def side_rows(rows):
        return [(side*x,y,z,rx,ry) for x,y,z,rx,ry in rows]
    arm=surface("Arm and palm "+label,side_rows([
        (.346,-.022,.813,.032,.018),(.345,-.024,.848,.036,.023),
        (.329,-.020,.892,.024,.022),(.305,-.020,.963,.025,.027),
        (.280,-.008,1.028,.028,.031),(.233,.010,1.145,.033,.036),
        (.188,.025,1.28,.042,.045),(.155,.015,1.388,.044,.053)]),
        [skin,skin_light,skin_dark],sides=8,color=lambda j,i: 1 if i in (0,1) else (2 if i==4 else 0))
    # Low-poly fingers remain separate from the palm so they can be selected.
    for f in range(4):
        x=side*(.327+f*.013)
        z=.819+abs(f-1.6)*.006
        length=(.044,.055,.057,.045)[f]
        surface("Finger "+label+str(f+1),[(x-side*.008,-.029,z-length,.005,.006),
                (x,-.027,z-length*.59,.0067,.009),(x,-.024,z+.009,.007,.012)],
                [skin,skin_dark],sides=6,color=lambda r,i:int(i==3))
    surface("Thumb "+label,side_rows([(.306,-.047,.820,.008,.008),(.309,-.039,.846,.009,.010),
              (.324,-.030,.875,.013,.014)]),[skin,skin_light],sides=6,color=lambda j,i:int(i==1))
    sleeve_rows=side_rows([
        (.301,-.009,cuff_level-.022,.061,.057),(.291,-.008,cuff_level+.021,.071,.066),
        (.277,.001,1.085,.071,.075),(.230,.013,1.190,.070,.071),
        (.203,.016,1.275,.071,.085),(.170,.022,1.374,.066,.086),(.148,.019,1.414,.052,.066)])
    sleeve=surface("Angular robe sleeve "+label,sleeve_rows,[blue,blue_mid,blue_dark],sides=10,
        cap=False,crease=lambda j,a:.006*sin(3*a+.72*j)+.003*cos(4*a-j),color=face_color)
    sleeves[label]=sleeve
    # Seal the sleeve's shoulder end against the garment while retaining the open wrist.
    import bmesh
    cap_mesh=bmesh.new()
    cap_mesh.from_mesh(sleeve.data)
    upper=[edge for edge in cap_mesh.edges
           if edge.is_boundary and min(v.co.z for v in edge.verts)>1.41]
    bmesh.ops.holes_fill(cap_mesh,edges=upper,sides=12)
    cap_mesh.to_mesh(sleeve.data)
    cap_mesh.free()
    rim(sleeve,.006)
    cuffs=side_rows([(.301,-.010,cuff_level-.028,.071,.067),
        (.294,-.011,cuff_level-.012,.083,.077),(.287,-.006,cuff_level+.034,.084,.080)])
    cuff=surface("Rolled linen cuff "+label,cuffs,[linen,tan,tan_shadow],sides=10,cap=False,
        color=lambda j,i: 1 if j==0 else (2 if i in (4,6) else 0),
        crease=lambda j,a:.005*sin(3*a+.6*j))
    rim(cuff,.009)

# Model a single shaped cloth overlay around the outer shoulder cap. Matching
# the sleeve's own ring interval keeps the cloth in contact at each section.
patch_rows=[(-.211,.016,1.271,.076,.087),(-.196,.018,1.302,.078,.088),
            (-.177,.021,1.349,.076,.095),(-.158,.023,1.390,.069,.095),
            (-.137,.020,1.421,.057,.078)]
start,stop=-pi-.11,.10
shoulder=surface("Patched right shoulder",patch_rows,[tan,tan_shadow],sides=9,
    sector=(start,stop),cap=False,color=lambda j,i:int((j+i*2)%8==0),
    crease=lambda j,a:.004*sin(3*a+j*.33))
bpy.context.view_layer.update()
graph=bpy.context.evaluated_depsgraph_get()
trees=[BVHTree.FromObject(obj,graph) for obj in (sleeves["R"],coat)]
for v in shoulder.data.vertices:
    if v.co.z<1.28:
        v.co.z+=.017*sin(22*v.co.y+1.5)
    row=min(patch_rows,key=lambda row:abs(v.co.z-row[2]))
    center=Vector((row[0],row[1],v.co.z))
    direction=(v.co-center).normalized()
    start_at=center+direction*.25
    hits=[tree.ray_cast(start_at,-direction)[0] for tree in trees]
    length=max([(v.co-center).length]+[(p-center).dot(direction)+.009
                 for p in hits if p is not None])
    v.co=center+direction*(length+.004)
shoulder.data.update()
rim(shoulder,.0028)
bpy.context.view_layer.update()
patch_tree=BVHTree.FromObject(shoulder,bpy.context.evaluated_depsgraph_get())
for i in range(4):
    z=1.303+i*.030
    x=-.202+i*.019
    for side in (-1,1):
        points=[]
        for dx,dz in ((-.005,.003),(.015,-.001)):
            point,_,_,_=patch_tree.ray_cast((x+dx,side*.30,z+dz),(0,-side,0))
            if point is not None:
                points.append(point+Vector((0,side*.004,0)))
        if len(points)==2:
            path("Ochre shoulder tack",points,.0037,thread,4)

# Coat skirts with a small front/rear reveal between overlapping panels.
underskirt=surface("Dark inset underskirt",[(0,.016,hem_level-.018,.171,.120),(0,.017,.676,.155,.111),
    (0,.020,.866,.130,.098),(0,.012,1.088,.107,.076)],[blue_dark])
for side,sector,label in [(1,(.10,pi-.09),"L"),(-1,(pi+.10,2*pi-.07),"R")]:
    rows=[(0,.016,hem_level,.207,.145),(0,.015,.540,.219,.150),(0,.018,.692,.192,.143),
          (0,.014,.837,.168,.119),(0,.013,.943,.146,.103),(0,.017,1.092,.120,.085)]
    panel=surface("Split robe panel "+label,rows,[blue,blue_mid,blue_dark,blue_light],sides=10,
                  sector=sector,cap=False,color=face_color,
                  crease=lambda j,a:(.009*cos(7*a+.18*j)+.007*sin(4*a))*((6-j)/6))
    for v in panel.data.vertices:
        if v.co.z < .55:
            v.co.z += .020*sin(v.co.x*19+side*.27)
    panel.data.update()
    rim(panel,.006)
    a1,a2=sector
    lo,hi=((.85,2.11) if side==1 else (4.05,5.44))
    vent=surface("Layered side vent "+label,
        [(0,.016,.588,.226,.146),(0,.015,.643,.220,.147),(0,.017,.771,.198,.130),
         (0,.015,.937,.150,.106),(0,.013,1.049,.133,.091)],
         [blue,blue_mid,blue_dark],sides=5,sector=(max(a1,lo),min(a2,hi)),cap=False,color=face_color)
    rim(vent,.004)

for side,label in [(-1,"R"),(1,"L")]:
    x=side*.126
    leg=surface("Full trouser leg "+label,[(x,.022,.205,.041,.045),(x,.024,.306,.044,.045),
        (x,.025,.341,.060,.059),(x,.028,.385,.079,.072),(x,.017,.45,.088,.071),
        (x,.015,.534,.073,.074),(side*.111,.018,.66,.071,.074),
        (side*.095,.019,.84,.064,.071),(side*.083,.017,.997,.062,.067)],
        [pants,pants_light,black],sides=10,color=face_color,
        crease=lambda j,a:.007*sin(3*a+j*.6))
    boot_rows=[(x,-.051,.012,.061,.116),(x,-.051,.032,.061,.116),
        (x,-.044,.059,.058,.103),(x,-.023,.087,.052,.082),
        (x,.015,.115,.041,.056),(x,.023,.160,.039,.046),(x,.023,.285,.041,.047)]
    surface("Chisel toe cloth boot "+label,boot_rows,[black,sole,wrap_dark],sides=10,
            color=lambda j,i: int(j==0) or (2 if j in (2,3) and i==1 else 0))
    surface("Thin heel and sole "+label,[(x,-.050,.004,.061,.116),(x,-.050,.015,.063,.118)],
            [sole],sides=10)
    for direction in (-1,1):
        verts=[]
        segments=24
        for i in range(segments+1):
            t=i/segments
            a=direction*t*2*pi*2.8+side*.38
            z=.118+.199*t+(.006 if direction==1 else 0)
            lift=.0035 if direction==1 else .001
            for u in (-1,1):
                verts.append((x+(.041+.005*t+lift)*sin(a),
                              .023-(.053-.005*t+lift)*cos(a),
                              z+u*.012))
        binding=mesh("Flat gaiter wrap "+label,verts,
            [(2*i,2*i+1,2*i+3,2*i+2) for i in range(segments)],
            [wrap_dark if direction==-1 else wrap])
        rim(binding,.0025)

sash_rows=[(0,.015,waist_bottom,.131,.096),(0,.016,1.079,.137,.101),
    (0,.012,1.140,.132,.103),(0,.009,waist_top,.130,.101)]
surface("Flat sash foundation",sash_rows,[belt_dark],sides=12,cap=True)
for i in range(3):
    z=waist_bottom+i*.037
    rows=[(0,.014,z,.134,.103),(0,.011,z+.020,.138,.107),(0,.011,z+.038,.133,.103)]
    twist=surface("Waist sash winding "+str(i+1),rows,[belt,belt_dark,belt_light],sides=12,
           cap=False,crease=lambda j,a:.004*sin(3*a+i+j),
           color=lambda j,k:2 if (k+i)%6==0 else (1 if j==0 and k in (4,5,8) else 0))
    for v in twist.data.vertices:
        v.co.z += .016*sin(16*v.co.x+i*.84)+.008*sin(13*v.co.y+.6*i)
    twist.data.update()
    rim(twist,.004)
elliptic("Twisted front sash knot",(.004,-.112,1.078),(.035,.019,.024),belt_light)
cloth_tape("Long sash tail",[(.006,-.127,1.073),(.007,-.137,1.006),(.015,-.149,.916),
    (.021,-.159,.826),(.029,-.169,.775)],belt,.036)
cloth_tape("Short sash tail",[(-.011,-.127,1.075),(-.025,-.138,1.011),
    (-.036,-.150,.926),(-.050,-.156,.885)],belt_light,.031)

# Face is hand-built with closed polygon rings and fitted graphic planes.
head_rows=[(0,-.011,1.541,.030,.042),(0,-.009,1.555,.045,.055),
    (0,-.003,1.583,.056,.062),(0,-.001,1.609,.065,.065),
    (0,-.004,1.626,.071,.071),(0,-.005,1.652,.069,.069),
    (0,-.007,1.677,.065,.069),(0,-.008,1.700,.064,.071),
    (0,-.004,1.722,.058,.066),(0,-.002,1.735,.047,.053)]
head=surface("Angular head",head_rows,[skin,skin_light,skin_dark],sides=12,
    crease=lambda j,a: (.024 if j==4 else .013 if j in (3,5) else 0)*max(0,cos(a))**16,
    color=lambda j,i: 2 if i in (2,9) or (j==2 and i in (0,11)) else (1 if i in (1,10) and j in (3,4,5) else 0))
bpy.context.view_layer.update()
head_tree=BVHTree.FromObject(head,bpy.context.evaluated_depsgraph_get())

def face_patch(name,xz,material,offset=.0017):
    verts=[]
    for x,z in xz:
        p,_,_,_=head_tree.ray_cast((x,-.38,z),(0,1,0))
        verts.append((x,p.y-offset if p else -.056,z))
    # Triangulation through a projected center follows the face as it changes depth.
    mid=(sum(x for x,_ in xz)/len(xz),sum(z for _,z in xz)/len(xz))
    p,_,_,_=head_tree.ray_cast((mid[0],-.38,mid[1]),(0,1,0))
    verts.append((mid[0],p.y-offset if p else -.057,mid[1]))
    return mesh(name,verts,[(i,(i+1)%len(xz),len(xz)) for i in range(len(xz))],[material])

for s,label in [(-1,"R"),(1,"L")]:
    elliptic("Angular ear "+label,(s*.067,.004,1.639),(.017,.014,.027),skin_dark)
    elliptic("Temple hair "+label,(s*.065,.031,1.658),(.012,.022,.036),hair)
    face_patch("Eyebrow "+label,[(s*x,z) for x,z in
        [(.011,1.665),(.023,1.671),(.043,1.675),(.056,1.671),(.052,1.664),(.029,1.663),(.014,1.658)]],hair)
    face_patch("Eye socket "+label,[(s*x,z) for x,z in
        [(.013,1.648),(.023,1.656),(.043,1.655),(.053,1.649),(.043,1.643),(.028,1.642)]],skin_dark,.002)
    face_patch("Eye white "+label,[(s*x,z) for x,z in
        [(.015,1.649),(.027,1.652),(.041,1.652),(.050,1.649),(.040,1.646),(.027,1.646)]],eye_white,.0038)
    face_patch("Iris "+label,[(s*x,z) for x,z in
        [(.027,1.652),(.035,1.652),(.037,1.648),(.033,1.645),(.027,1.647)]],eye_black,.0048)
    face_patch("Moustache "+label,[(s*x,z) for x,z in
        [(.001,1.603),(.018,1.602),(.032,1.589),(.029,1.582),(.021,1.591),(.005,1.595)]],hair,.0028)

face_patch("Quiet lip line",[(-.026,1.582),(0,1.584),(.025,1.581),(.013,1.578),(-.013,1.578)],skin_red)
face_patch("Angular chin beard",[(-.020,1.574),(-.027,1.562),(-.013,1.543),(-.004,1.520),
    (.007,1.523),(.019,1.542),(.025,1.562),(.017,1.574),(0,1.568)],hair,.004)
# Wrap geometry has two characteristic asymmetric folded corners in outline.
cap=surface("Folded navy headcloth",[(0,.004,1.657,.078,.074),(0,.005,1.676,.081,.079),
    (0,.009,1.705,.086,.081),(.003,.015,1.748,.095,.082),(-.008,.020,1.771,.075,.068),
    (-.010,.023,1.780,.050,.053)],[hat,hat_fold,blue_dark],sides=10,
    color=lambda j,i:(1 if (j*2+i)%7==0 else (2 if i in (3,7) else 0)))
for v in cap.data.vertices:
    if v.co.z<1.708:
        v.co.z+=max(-.012,min(.021,-.23*v.co.y))
    if v.co.z>1.733:
        v.co.z+=.013*sin(v.co.x*24+.45)
        v.co.x*=1.17
        if abs(v.co.x)>.070:
            v.co.z-=.009
    if v.co.z>1.704 and v.co.y>.055:
        v.co.y+=.018
cap.data.update()
for label,rows in [("Lower binding",[(0,.006,1.655,.079,.075),(0,.006,1.673,.083,.081)]),
                          ("Folded edge",[(0,.006,1.675,.082,.080),(.002,.01,1.695,.086,.080)])]:
    piece=surface("Navy headcloth "+label,rows,[hat_fold,hat],sides=10,cap=False,
        color=lambda j,i:int(i in (2,3,6)))
    for v in piece.data.vertices:
        v.co.z+=max(-.012,min(.021,-.23*v.co.y))+.008*sin(21*v.co.x+.5)
    piece.data.update()
    rim(piece,.0025)
elliptic("Low charcoal bun",(0,.084,1.636),(.042,.032,.039),hair)
elliptic("Cloth tie behind bun",(.007,.084,1.661),(.026,.017,.017),hat_fold)

# Independent cast bronze bell, suspension and paper pouch.
x,y,z=.145,-.059,.999
ring("Left bell • belt suspension",(x,y,z+.026),.016,.003,iron,.48)
ring("Left bell • attachment",(x,y,z+.005),.011,.0028,brass_edge,-.70)
bell_rows=[(x,y,z-.105,.040,.037),(x,y,z-.099,.041,.038),(x,y,z-.090,.032,.030),
           (x,y,z-.063,.022,.020),(x,y,z-.027,.016,.015),(x,y,z-.011,.011,.010)]
bell=surface("Left hip bronze ritual bell",bell_rows,[brass,brass_edge,iron],sides=10,cap=False,
             color=lambda j,i:1 if j==0 else (2 if i in (4,5) else 0))
rim(bell,.0038)
elliptic("Bell clapper",(x,y,z-.103),(.008,.008,.011),iron)
path("Clapper pin",[(x,y,z-.103),(x,y,z-.032)],.0018,iron)

x,y,z=-.147,-.084,.941
pouch=bevel_box("Right hip flat talisman pouch",(x,y,z),(.097,.038,.143),tan_shadow,.009)
bevel_box("Pouch folded front",(x-.004,y-.021,z+.001),(.085,.009,.122),tan,.003)
bevel_box("Pouch opening lip",(x,y-.014,z+.055),(.097,.022,.015),belt,.004)
for i in range(2):
    px=x+(-.021 if i==0 else .007)
    dy=.008*i
    slip=bevel_box("Visible talisman paper "+str(i+1),(px,y+dy,z+.081+i*.010),
                   (.028,.006,.051),paper,.0018)
    path("Simple charm marks",[(px-.006,y+dy-.004,z+.079+i*.010),
        (px+.006,y+dy-.004,z+.085+i*.010),(px-.004,y+dy-.004,z+.091+i*.010)],.0012,paper_dark,4)
path("Pouch belt loop",[(x+.028,y+.007,z+.038),(x+.025,y+.011,z+.120),
      (x+.039,y+.026,z+.145)],.0045,belt)
path("Cinnabar binding",[(x-.046,y-.019,z+.046),(x-.011,y-.028,z+.035),
      (x+.038,y-.018,z+.048)],.003,red)
ring("Tied cord knot",(x-.012,y-.029,z+.028),.010,.0025,red,.1)
path("Cinnabar cord tails",[(x-.015,y-.030,z+.026),(x-.011,y-.031,z+.005),
      (x-.017,y-.030,z-.050)],.0027,red)

# Keep the broad faceted planes intentional. Only large clothing faces are
# explicitly triangulated, and their dimensions are slightly asymmetric.
for obj in asset.objects:
    obj["asset"] = "shen_zhao_lowpoly"
    if obj.name.startswith(("Upper robe","Angular robe sleeve","Split robe panel","Patched right shoulder",
                            "Full trouser leg","Folded navy headcloth")):
        tri=obj.modifiers.new("Low-poly facets","TRIANGULATE")
        tri.quad_method="BEAUTY"

background=mat("Studio only","BFB3A0")
mesh("Ground", [(-100,-100,0),(100,-100,0),(100,100,0),(-100,100,0)],
     [(0,1,2,3)],[background],group=studio)
def look(obj,target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat("-Z","Y").to_euler()
def camera(name,location,target,scale):
    data=bpy.data.cameras.new(name)
    data.type="ORTHO"
    data.ortho_scale=scale
    ob=bpy.data.objects.new(name,data)
    studio.objects.link(ob)
    ob.location=location
    look(ob,target)
    return ob
ortho_target=(0,0,.892)
front=camera("01 Front",(0,-4,.892),ortho_target,1.98)
right=camera("02 Right",(-4,0,.892),ortho_target,1.98)
back=camera("03 Back",(0,4,.892),ortho_target,1.98)
hero=camera("04 Front three-quarter",(-2.7,-4,1.87),(0,0,.88),2.02)
rear=camera("05 Gameplay rear shoulder",(-2.5,4,1.54),(0,0,.90),2.04)
for name,loc,power,size,color in [
    ("Warm key",(-3,-4,5),520,3.4,(1.0,.89,.76)),
    ("Cool fill",(3,-2.2,3.0),300,2.8,(.75,.87,1.0)),
    ("Back rim",(1.8,3.5,4.1),470,2.7,(1,.93,.82)),
    ("Back fill",(-2.8,3.2,2.2),210,2.5,(.78,.87,1.0)),
]:
    light=bpy.data.lights.new(name,"AREA")
    light.energy=power
    light.shape="DISK"
    light.size=size
    light.color=color
    obj=bpy.data.objects.new(name,light)
    studio.objects.link(obj)
    obj.location=loc
    look(obj,(0,0,1))
scene.camera=hero
scene.unit_settings.system="METRIC"
scene.world.use_nodes=True
world=scene.world.node_tree.nodes["Background"]
world.inputs["Color"].default_value=(.45,.48,.53,1)
world.inputs["Strength"].default_value=.28
scene.view_settings.view_transform="AgX"
scene.render.engine="CYCLES"
scene.cycles.samples=38
scene.cycles.use_denoising=False
scene.render.resolution_x=510
scene.render.resolution_y=730
scene.render.resolution_percentage=100
scene.render.film_transparent=False
scene.render.image_settings.file_format="PNG"
scene.render.filepath="//shen-zhao-lowpoly-render.png"

# The concept sheet is packed in the scene and its ground/eye pixels
# control the coordinates used above. It is excluded from the asset export.
reference=bpy.data.images.load(str(REFERENCE),check_existing=True)
reference.pack()
reference.use_fake_user=True
scene["Reference"]=reference.name
scene["Reference scale (px/m)"]=554
scene["Front reference landmarks (px)"]="ground 1001, eyes 86, shoulder 200, sash 349–419, hem 730"
scene["Asset state"]="Editable static low-poly model"
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=="VIEW_3D":
            view=area.spaces.active
            view.region_3d.view_location=(0,0,.88)
            view.region_3d.view_distance=2.9
            view.region_3d.view_rotation=hero.rotation_euler.to_quaternion()
            view.shading.color_type="MATERIAL"
            view.overlay.show_floor=False
            view.overlay.show_axis_x=False
            view.overlay.show_axis_y=False
            view.overlay.show_extras=False

bpy.context.view_layer.update()
graph=bpy.context.evaluated_depsgraph_get()
statistics={}
for obj in asset.objects:
    evaluated=obj.evaluated_get(graph)
    data=evaluated.to_mesh()
    data.calc_loop_triangles()
    statistics[obj.name]=len(data.loop_triangles)
    evaluated.to_mesh_clear()
count=sum(statistics.values())
scene["Asset triangles"]=count
print(json.dumps({"objects":len(statistics),"triangles":count}))
if os.environ.get("SHEN_LOW_REVIEW")=="1":
    bpy.ops.wm.save_as_mainfile(filepath=str(BUILD/"draft.blend"))
else:
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"shen-zhao-lowpoly.blend"))
    export=bpy.data.collections.new("Temporary export")
    scene.collection.children.link(export)
    groups={"Character": [],"Bell": [],"TalismanPouch": []}
    bell_prefix=("Left bell","Left hip bronze","Bell clapper","Clapper pin")
    pouch_prefix=("Right hip flat","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")
    for obj in asset.objects:
        group="Bell" if obj.name.startswith(bell_prefix) else "TalismanPouch" if obj.name.startswith(pouch_prefix) else "Character"
        data=bpy.data.meshes.new_from_object(obj.evaluated_get(graph),depsgraph=graph)
        copy=bpy.data.objects.new(obj.name+" export",data)
        export.objects.link(copy)
        copy.matrix_world=obj.matrix_world.copy()
        groups[group].append(copy)
    joined=[]
    for name,objects in groups.items():
        for obj in bpy.context.selected_objects:
            obj.select_set(False)
        anchor=objects[0]
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active=anchor
        bpy.ops.object.join()
        anchor.name=name
        joined.append(anchor)
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    for obj in joined:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/"shen-zhao-lowpoly.glb"),export_format="GLB",
                             use_selection=True,export_cameras=False,export_lights=False,
                             export_animations=False,export_yup=True,export_draco_mesh_compression_enable=False)
