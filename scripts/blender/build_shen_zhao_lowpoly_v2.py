"""Build an independent stylized Shen Zhao asset and static Godot export."""
from math import cos, pi, sin
from pathlib import Path
import json
import os
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/characters/shen_zhao_lowpoly_v2"
REFERENCE = OUT.parent / "shen_zhao_lowpoly" / "shen-zhao-lowpoly-reference.png"
BUILD = Path(os.environ.get("SHEN_LOW_BUILD", "/workspace/work/shen-lowpoly-v2"))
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

blue=mat("Robe • ink teal","41494A")
blue_light=mat("Robe fold • pale slate","596061")
blue_mid=mat("Robe fold • weathered petrol","495455")
blue_dark=mat("Robe lining • deep blue","353436")
edge=mat("Robe piping","585F60")
tan=mat("Right shoulder repair","A5805E")
tan_shadow=mat("Tan edge shadow","7F6247")
thread=mat("Ochre stitches","BB863D")
linen=mat("Crossed linen","BCAD96")
belt=mat("Walnut sash","764736")
belt_dark=mat("Sash recess","422E2B")
belt_light=mat("Sash fold","894F36")
pants=mat("Charcoal trousers","3A3535")
pants_light=mat("Charcoal fold","4B4443")
wrap=mat("Cotton gaiter","423A37")
wrap_dark=mat("Cotton gaiter shadow","282522")
black=mat("Travel boot • dark charcoal","252323")
sole=mat("Worn boot sole","393332")
hair=mat("Ink hair and beard","2C2827")
hair_edge=mat("Hair plane","3D3633")
hat=mat("Headcloth • graphite blue","2B2936")
hat_fold=mat("Headcloth fold • slate","424052")
skin=mat("Skin • warm ochre","B08264")
skin_light=mat("Skin • lit facet","C29371")
skin_dark=mat("Skin • warm shadow","956A54")
skin_red=mat("Lips and ears","845344")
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

def surface(name, rows, materials, *, sides=12, sector=None, cap=True, color=None, crease=None, angle_shift=None):
    start,stop=sector if sector else (0,2*pi)
    width=sides+1 if sector else sides
    vertices=[]
    for j,(x,y,z,rx,ry) in enumerate(rows):
        for i in range(width):
            a=start+(stop-start)*i/sides
            if angle_shift:
                a+=angle_shift(j,a)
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

waist_top=height(347)
waist_bottom=height(417)
cuff_level=height(427)
hem_level=height(730)

# A slender inner vest and a full continuous supported arm per side.
vest=surface("Inner cross-collar tunic",[(0,.019,1.02,.106,.075),(0,.018,1.21,.122,.097),
    (0,.025,1.381,.159,.094),(0,.011,1.459,.113,.066),(0,.009,1.51,.066,.056)],
    [blue_dark,blue,blue_mid],color=face_color)
neck=surface("Neck",[(0,.011,1.428,.051,.050),(0,.012,1.483,.046,.053),
    (0,.012,1.54,.049,.050),(0,.016,1.574,.053,.049)],[skin,skin_dark],sides=10,
    color=lambda j,i: int(i in (3,7)))
coat=surface("Upper robe",[(0,.015,1.062,.117,.073),(0,.013,1.143,.128,.084),
    (0,.017,1.199,.131,.087),(0,.019,1.293,.147,.111),(0,.021,1.387,.174,.108),
    (0,.013,1.452,.125,.077),(0,.015,1.518,.061,.057)],
    [blue,blue_mid,blue_dark],color=face_color,
    crease=lambda j,a:(.007*sin(3*a+.31*j)+.005*cos(5*a-.23*j))*sin(pi*(j+1)/8))
back_collar=surface("Dark stand collar behind neck",
    [(0,.015,1.476,.084,.072),(0,.012,1.503,.075,.065),
     (0,.012,1.538,.053,.058)], [blue_dark,blue_mid],sides=10,
    sector=(.63,2*pi-.63),cap=False,color=lambda j,i:int(j==0 and i in (2,7)))
rim(back_collar,.004)
stand_lining=surface("Narrow linen line above back collar",
    [(0,.012,1.533,.053,.058),(0,.012,1.547,.051,.056)], [linen],sides=10,
    sector=(.68,2*pi-.68),cap=False)
rim(stand_lining,.002)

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
    ((-.044,1.516),(-.026,1.522)),((-.057,1.471),(-.036,1.482)),
    ((-.050,1.449),(-.026,1.455)),((-.036,1.427),(-.015,1.437)),
    ((-.013,1.403),(.004,1.412))],linen,.0085)
lapel("Cream linen overlap",[
    ((.031,1.529),(.051,1.517)),((.020,1.477),(.040,1.467)),
    ((.007,1.446),(.027,1.434)),((-.008,1.418),(.012,1.407)),
    ((-.023,1.400),(-.004,1.390))],linen,.010)

sleeves={}
for side,label in [(-1,"R"),(1,"L")]:
    def side_rows(rows):
        return [(side*x,y,z,rx,ry) for x,y,z,rx,ry in rows]
    arm=surface("Arm and palm "+label,side_rows([
        (.350,-.036,.810,.027,.017),(.341,-.035,.837,.027,.024),
        (.322,-.039,.886,.017,.020),(.307,-.029,.946,.022,.025),
        (.289,-.013,1.031,.031,.032),(.241,.014,1.147,.035,.036),
        (.183,.027,1.284,.042,.045),(.155,.016,1.383,.047,.054)]),
        [skin,skin_light,skin_dark],sides=9,color=lambda j,i: 1 if i in (0,1) else (2 if i==4 else 0))
    # Low-poly fingers remain separate from the palm so they can be selected.
    for f in range(4):
        x=side*(.337+f*.009)
        z=.820+abs(f-1.6)*.007
        length=(.039,.053,.055,.043)[f]
        surface("Finger "+label+str(f+1),[(x-side*.015,-.042,z-length,.0047,.0058),
                (x-side*.004,-.042,z-length*.61,.0064,.008),(x,-.035,z+.008,.0066,.010)],
                [skin,skin_dark],sides=6,color=lambda r,i:int(i==3))
    surface("Thumb "+label,side_rows([(.312,-.050,.823,.007,.008),(.312,-.047,.850,.009,.010),
              (.324,-.030,.875,.013,.014)]),[skin,skin_light],sides=6,color=lambda j,i:int(i==1))
    sleeve_rows=side_rows([
        (.297,-.008,cuff_level-.037,.061,.058),(.288,-.002,cuff_level+.011,.064,.061),
        (.278,.012,1.075,.069,.072),(.253,.032,1.183,.077,.078),
        (.214,.036,1.258,.076,.077),(.178,.026,1.357,.067,.086),(.151,.020,1.427,.049,.064)])
    sleeve=surface("Angular robe sleeve "+label,sleeve_rows,[blue,blue_mid,blue_dark],sides=10,
        cap=False,crease=lambda j,a:.010*sin(3*a+.72*j)+.005*cos(4*a-j),color=face_color)
    sleeves[label]=sleeve
    for vertex in sleeve.data.vertices:
        x,y,z=vertex.co
        if z<1.075:
            fraction=max(0,min(1,(1.075-z)/.094))
            vertex.co.z+=fraction*side*.59*(x-side*.29)
    sleeve.data.update()
    import bmesh
    cap_mesh=bmesh.new()
    cap_mesh.from_mesh(sleeve.data)
    upper=[edge for edge in cap_mesh.edges
           if edge.is_boundary and min(v.co.z for v in edge.verts)>1.418]
    bmesh.ops.holes_fill(cap_mesh,edges=upper,sides=12)
    cap_mesh.to_mesh(sleeve.data)
    cap_mesh.free()
    rim(sleeve,.006)
    cuff_rows=side_rows([(.301,-.009,cuff_level-.047,.076,.062),
        (.296,-.011,cuff_level-.025,.085,.075),(.287,-.006,cuff_level+.022,.083,.074)])
    cuff=surface("Rolled linen cuff "+label,cuff_rows,[linen,tan_shadow,wrap_dark],sides=10,cap=False,
        color=lambda j,i: 1 if j==0 else (2 if i in (4,6) else 0),
        crease=lambda j,a:.004*sin(3*a+.6*j))
    for vertex in cuff.data.vertices:
        vertex.co.z+=side*.59*(vertex.co.x-side*.294)
    cuff.data.update()
    rim(cuff,.005)

# Model a single shaped cloth overlay around the outer shoulder cap. Matching
# the sleeve's own ring interval keeps the cloth in contact at each section.
patch_rows=[(-.212,.022,1.270,.079,.086),(-.195,.022,1.315,.081,.091),
            (-.171,.019,1.361,.084,.095),(-.144,.021,1.422,.072,.091),
            (-.106,.017,1.477,.067,.064)]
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
    z=1.301+i*.038
    x=-.192+i*.025
    for side in (-1,1):
        points=[]
        for dx,dz in ((-.005,.003),(.015,-.001)):
            point,_,_,_=patch_tree.ray_cast((x+dx,side*.30,z+dz),(0,-side,0))
            if point is not None:
                points.append(point+Vector((0,side*.004,0)))
        if len(points)==2:
            path("Ochre shoulder tack",points,.0037,thread,4)

# Front and rear slit are cut in a V and dark underlap carries through below.
underskirt=surface("Dark inset underskirt",[(0,.013,hem_level-.016,.162,.101),(0,.011,.660,.144,.094),
    (0,.014,.856,.129,.092),(0,.012,1.085,.107,.075)],[blue_dark])
for side,sector,label in [(1,(.025,pi-.023),"L"),(-1,(pi+.023,2*pi-.025),"R")]:
    rows=[(0,.014,hem_level,.224,.155),(0,.016,.538,.222,.151),(0,.022,.659,.209,.139),
          (0,.023,.777,.183,.124),(0,.016,.934,.152,.108),(0,.015,1.092,.119,.086)]
    panel=surface("Split robe panel "+label,rows,[blue,blue_mid,blue_dark,blue_light],sides=11,
        sector=sector,cap=False,color=face_color,
        angle_shift=lambda j,a:(.184*(1-j/5)**1.4)*cos(a)*(1 if side==1 else -1),
        crease=lambda j,a:(.010*cos(7*a+.36*j)+.008*sin(4*a+.2*j))*((6-j)/6))
    for v in panel.data.vertices:
        if v.co.z < .54:
            v.co.z += .034*abs(v.co.x)/.22+.006*sin(v.co.x*31+side*.51)-.020
    panel.data.update()
    rim(panel,.004)
    lo,hi=((.88,2.18) if side==1 else (4.00,5.42))
    vent=surface("Layered side vent "+label,
        [(0,.017,.630,.239,.148),(0,.015,.666,.234,.147),(0,.018,.778,.204,.132),
         (0,.017,.913,.160,.116),(0,.015,1.057,.127,.087)],
        [blue,blue_mid,blue_dark],sides=5,sector=(lo,hi),cap=False,color=face_color,
        crease=lambda j,a:.006*sin(5*a+j*.36))
    rim(vent,.004)

for side,label in [(-1,"R"),(1,"L")]:
    x=side*.149
    leg=surface("Full trouser leg "+label,[(x,.023,.202,.041,.047),(x,.027,.310,.043,.047),
        (x,.030,.338,.066,.060),(side*.140,.033,.373,.085,.076),
        (side*.131,.024,.420,.097,.086),(side*.123,.019,.487,.081,.085),
        (side*.112,.020,.601,.078,.077),(side*.095,.020,.814,.064,.073),
        (side*.085,.019,.991,.060,.069)],[pants,pants_light,black],sides=10,color=face_color,
        crease=lambda j,a:.010*sin(3*a+j*.75)+.004*sin(6*a-.35*j))
    boot_rows=[(x,-.052,.010,.065,.119),(x,-.052,.025,.065,.119),
        (x,-.046,.043,.066,.114),(x,-.023,.073,.052,.092),
        (x,.006,.100,.045,.065),(x,.019,.133,.039,.052),
        (x,.025,.186,.040,.048),(x,.025,.308,.041,.047)]
    boot=surface("Oblique boot "+label,boot_rows,[black,sole,wrap_dark],sides=10,
                 color=lambda j,i: int(j==0) or (2 if j in (2,3) and i==1 else 0))
    bottom=surface("Thin heel and sole "+label,[(x,-.052,.003,.065,.119),(x,-.052,.013,.067,.121)],[sole],sides=10)
    for obj in (boot,bottom):
        for v in obj.data.vertices:
            yaw=side*(.30*max(0,1-v.co.z/.13))
            ax,ay=v.co.x-x,v.co.y-.018
            v.co.x=x+ax*cos(yaw)-ay*sin(yaw)
            v.co.y=.018+ax*sin(yaw)+ay*cos(yaw)
        obj.data.update()
    for direction in (-1,1):
        verts=[]
        segments=30
        for i in range(segments+1):
            t=i/segments
            a=direction*t*2*pi*3.15+side*.45
            z=.104+.220*t+(.004 if direction==1 else 0)
            lift=.0045 if direction==1 else .001
            for u in (-1,1):
                verts.append((x+(.043+.005*t+lift)*sin(a),
                              .023-(.054-.003*t+lift)*cos(a),
                              z+u*.015))
        binding=mesh("Layered graphite gaiter "+label,verts,
            [(2*i,2*i+1,2*i+3,2*i+2) for i in range(segments)],
            [wrap_dark if direction==-1 else wrap])
        rim(binding,.002)
sash_rows=[(0,.015,waist_bottom,.131,.096),(0,.016,1.079,.137,.101),
    (0,.012,1.140,.129,.100),(0,.009,waist_top,.130,.101)]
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
    (.021,-.149,.827),(.022,-.154,.779)],belt,.036)
cloth_tape("Short sash tail",[(-.011,-.127,1.075),(-.025,-.138,1.011),
    (-.036,-.141,.925),(-.050,-.146,.882)],belt_light,.031)

# Match the eyes, brow, nose, mouth and chin to the front landmarks of the
# stylized sheet. The skull is a separate solid mesh with real profile depth.
head_rows=[(0,-.016,height(143),.027,.052),(0,-.012,height(132),.045,.061),
    (0,-.012,height(120),.053,.067),(0,-.006,height(109),.062,.074),
    (0,-.005,height(100),.073,.078),(0,-.002,height(90),.074,.078),
    (0,-.003,height(82),.071,.075),(0,-.005,height(70),.068,.073),
    (0,.002,height(58),.074,.071),(0,.010,height(48),.065,.065)]
head=surface("Angular head",head_rows,[skin,skin_light,skin_dark],sides=14,
    crease=lambda j,a: (.031 if j==3 else .025 if j==4 else .011 if j in (2,5,6) else 0)*max(0,cos(a))**24,
    color=lambda j,i: 2 if i in (3,10) else (1 if i in (1,12) and j in (3,4,5) else 0))

# The painted front face uses a cropped reference texture, packed into
# Blender and glTF. Preserve the actual low-poly face facets under lighting.
import numpy as np
reference=bpy.data.images.load(str(REFERENCE),check_existing=True)
reference.pack()
reference.use_fake_user=True
pixels=np.empty(1536*1024*4,dtype=np.float32)
reference.pixels.foreach_get(pixels)
pixels=pixels.reshape(1024,1536,4)
left,right_edge,top,bottom=240,350,48,151
crop=pixels[1024-bottom:1024-top,left:right_edge].copy()
h,w,_=crop.shape
yy,xx=np.indices((h,w))
xf=xx+left
yf=1023-(yy+1024-bottom)
blend=np.clip((xf-249)/7,0,1)*np.clip((342-xf)/7,0,1)
blend*=np.clip((yf-55)/7,0,1)*np.clip((150-yf)/8,0,1)
base=np.array([.67,.49,.365],dtype=np.float32)
crop[:,:,:3]=crop[:,:,:3]*blend[:,:,None]+base*(1-blend[:,:,None])
crop[:,:,3]=1
paint=bpy.data.images.new("Low-poly front face color",w,h,alpha=True)
paint.pixels.foreach_set(crop.ravel())
paint.pack()
paint.use_fake_user=True
face_paint=mat("Skin • fitted front color","AA7C60",rough=.88)
face_tex=face_paint.node_tree.nodes.new("ShaderNodeTexImage")
face_tex.image=paint
face_tex.interpolation="Linear"
face_tex.extension="EXTEND"
face_paint.node_tree.links.new(face_tex.outputs["Color"],face_paint.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
head.data.materials.append(face_paint)
uv=head.data.uv_layers.new(name="Front facial landmarks")
for poly in head.data.polygons:
    if len(poly.vertices)==4 and poly.index%14 in (0,1,2,11,12,13):
        poly.material_index=3
    for i in poly.loop_indices:
        vertex=head.data.vertices[head.data.loops[i].vertex_index].co
        uv.data[i].uv=((294+vertex.x*554-left)/w, (bottom-(1001-vertex.z*554))/h)
for s,label in [(-1,"R"),(1,"L")]:
    elliptic("Angular ear "+label,(s*.071,.003,height(93)),(.017,.016,.027),skin_dark)
    elliptic("Temple hair "+label,(s*.073,.027,height(85)),(.010,.019,.035),hair)
    path("Fine angular sideburn "+label,[(s*.076,.004,height(82)),(s*.074,-.004,height(104)),
        (s*.070,-.007,height(123))],.0044,hair,4)
beard=mesh("Tapered pointed beard",
    [(-.025,-.071,height(130)),(.025,-.071,height(130)),
     (-.017,-.084,height(139)),(.017,-.084,height(139)),
     (0,-.085,height(157)),(0,-.059,height(145)),
     (0,-.093,height(139))],
    [(0,1,6),(0,6,2),(1,3,6),(2,6,4),(6,3,4),
     (2,4,5),(3,5,4),(0,2,5),(0,5,1),(1,5,3)],[hair,hair_edge],closed=True)
for face in beard.data.polygons:
    face.material_index=int(face.index in (3,5))

# Wrap geometry has two characteristic asymmetric folded corners in outline.
cap=surface("Folded navy headcloth",[(0,.004,1.657,.078,.074),(0,.005,1.676,.081,.079),
    (0,.009,1.705,.086,.081),(.003,.030,1.739,.096,.087),(-.008,.037,1.767,.075,.067),
    (-.010,.034,1.780,.050,.053)],[hat,hat_fold,blue_dark],sides=10,
    color=lambda j,i:(1 if (j*2+i)%7==0 else (2 if i in (3,7) else 0)))
for v in cap.data.vertices:
    if v.co.z<1.708:
        v.co.z+=max(-.012,min(.021,-.23*v.co.y))
    if v.co.z>1.733:
        v.co.z+=.013*sin(v.co.x*24+.45)
        v.co.x*=1.17
        if abs(v.co.x)>.070:
            v.co.z-=.011
        v.co.y+=.008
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
elliptic("Low charcoal bun",(0,.084,1.636),(.042,.035,.040),hair)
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

# Angle both suspended tools so the projected shape is consistent with the
# reference, and keep their metal/paper/binding pieces moving together.
from mathutils import Matrix
bpy.context.view_layer.update()
pouch_prefix=("Right hip flat","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")
bell_prefix=("Left bell","Left hip bronze","Bell clapper","Clapper pin")
for obj in asset.objects:
    if obj.name.startswith(pouch_prefix):
        pivot=Vector((-.151,-.080,1.008))
        transform=Matrix.Translation(pivot)@Matrix.Rotation(.18,4,"Y")@Matrix.Translation(-pivot)
        obj.matrix_world=transform@obj.matrix_world
    if obj.name.startswith(bell_prefix):
        pivot=Vector((.146,-.056,1.025))
        transform=Matrix.Translation(pivot)@Matrix.Rotation(-.13,4,"Y")@Matrix.Translation(-pivot)
        obj.matrix_world=transform@obj.matrix_world

# Fit the assembled silhouette envelopes to the fixed reference cameras.
# Apply the same smooth position mapping to clothing and all its attachments.
fit=json.loads(Path(__file__).with_name("shen_zhao_lowpoly_v2_fit.json").read_text())
bpy.context.view_layer.update()
for obj in asset.objects:
    transform=obj.matrix_world.copy()
    inverse=transform.inverted()
    world=[transform@vertex.co for vertex in obj.data.vertices]
    heights=[v.z for v in world]
    controls=np.asarray(fit["z"])
    x_gain,x_shift=[np.interp(heights,controls,column) for column in np.asarray(fit["x"]).T]
    y_gain,y_shift=[np.interp(heights,controls,column) for column in np.asarray(fit["y"]).T]
    for i,(vertex,position) in enumerate(zip(obj.data.vertices,world)):
        position.x=position.x*x_gain[i]+x_shift[i]
        position.y=position.y*y_gain[i]+y_shift[i]
        vertex.co=inverse@position
    obj.data.update()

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
world.inputs["Strength"].default_value=.24
scene.view_settings.view_transform="AgX"
scene.view_settings.look="AgX - Medium High Contrast"
scene.render.engine="CYCLES"
scene.cycles.samples=38
scene.cycles.use_denoising=False
scene.render.resolution_x=510
scene.render.resolution_y=730
scene.render.resolution_percentage=100
scene.render.film_transparent=False
scene.render.image_settings.file_format="PNG"
scene.render.filepath="//shen-zhao-lowpoly-v2-render.png"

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
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"shen-zhao-lowpoly-v2.blend"))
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
    bpy.ops.export_scene.gltf(filepath=str(OUT/"shen-zhao-lowpoly-v2.glb"),export_format="GLB",
                             use_selection=True,export_cameras=False,export_lights=False,
                             export_animations=False,export_yup=True,export_draco_mesh_compression_enable=False)
