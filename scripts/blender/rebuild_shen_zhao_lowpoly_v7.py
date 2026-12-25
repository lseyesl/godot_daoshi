"""Fit Human Base Bodies to Shen Zhao's existing orthographic design, then dress and export."""
import argparse
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

PARSER = argparse.ArgumentParser()
PARSER.add_argument("stage", choices=("body", "dress", "finish", "export"))
PARSER.add_argument("output", type=Path)
ARGS = PARSER.parse_args(sys.argv[sys.argv.index("--") + 1:])
ROOT = Path(__file__).resolve().parents[2]
LIBRARY = ROOT / ".agents/skills/blender-python-modeling/assets/characters/Human-Base-Bodies.blend"
DESIGN = ROOT / "art/characters/shen_zhao_lowpoly/shen-zhao-lowpoly-reference.png"
BASE = "Body Male - Realistic"
BODY = "Shen Zhao body • fitted Human Base Meshes"
CREDIT = "Snow Rig (CC) Blender Foundation | studio.blender.org"
SCENE = bpy.context.scene
ASSET = bpy.data.collections["Shen Zhao | low poly"]

def smooth(a, b, v):
    t = min(1.0, max(0.0, (v-a)/(b-a)))
    return t*t*(3-2*t)

def interpolate(knots, x):
    for (a, y), (b, z) in zip(knots, knots[1:]):
        if x <= b:
            return y+(z-y)*(x-a)/(b-a)
    return knots[-1][1]

def save(path):
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(path))

def material(name, color, roughness=.79):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color,1)
    bsdf.inputs["Roughness"].default_value = roughness
    return m

def body_point(x, y, z):
    side = -1 if x < 0 else 1
    # Upright height landmarks are fitted to ground, knee, waist, neck and eye line.
    height = interpolate(((0,.015),(.30,.289),(.49,.481),(.82,.889),(1.04,1.127),
                          (1.285,1.371),(1.40,1.481),(1.455,1.546),(1.574,1.650),
                          (1.684,1.745)), z)
    face = smooth(1.429,1.488,z)
    neck = smooth(1.35,1.43,z)*(1-face)
    new_x = x*(.83+.015*face-.10*neck)
    new_y = .017 + y*(.80+.05*face)
    new_y += .024*face + .008*neck
    low = 1-smooth(.11,.41,z)
    new_y = new_y - .021*low
    new_x -= .011*side*low
    border = interpolate(((.78,.23),(1.105,.184),(1.25,.169),(1.40,.175),(1.46,.245)), z)
    arm = smooth(border, border+.065, abs(x))*(1-smooth(1.375,1.445,z))
    dx = interpolate(((.82,-.023),(1.00,-.029),(1.15,-.045),(1.28,-.040),(1.39,-.030)),z)
    dy = interpolate(((.82,.019),(1.00,.012),(1.17,.024),(1.39,.018)),z)
    arm_x = x+side*dx
    arm_y = y*.78+dy
    arm_z = interpolate(((.75,.764),(.873,.924),(1.00,1.035),(1.15,1.16),
                         (1.27,1.274),(1.39,1.389)),z)
    return Vector((new_x+(arm_x-new_x)*arm, new_y+(arm_y-new_y)*arm,
                   height+(arm_z-height)*arm))

def add_reference():
    ref = bpy.data.images.load(str(DESIGN), check_existing=True)
    ref.pack()
    SCENE["Orthographic reference"] = ref.name

def ordered_loop(edges):
    neighbors = {}
    for e in edges:
        a,b = e.verts
        neighbors.setdefault(a,[]).append(b)
        neighbors.setdefault(b,[]).append(a)
    if len(neighbors)<8 or any(len(n)!=2 for n in neighbors.values()):
        raise ValueError("A single closed wrist ring is required.")
    start = next(iter(neighbors))
    result = [start]
    prev, cur = start, neighbors[start][0]
    while cur != start:
        result.append(cur)
        prev, cur = cur, next(v for v in neighbors[cur] if v != prev)
    assert len(result) == len(neighbors)
    return result

def bridge(bm, first, second, tangent=Vector((1,0,0))):
    """Connect each wrist, distributing topology changes around the perimeter."""
    def align(ring):
        origin = sum((v.co for v in ring),Vector()) / len(ring)
        points = [((v.co-origin).dot(tangent),v.co.y-origin.y) for v in ring]
        area = sum(x*v-y*u for (x,y),(u,v) in zip(points,points[1:]+points[:1]))
        if area < 0:
            ring = list(reversed(ring))
            points.reverse()
        start = min(range(len(points)),key=lambda i:math.atan2(points[i][1],points[i][0]))
        return ring[start:]+ring[:start]
    first, second = align(first), align(second)
    i,j = 0,0
    while i < len(first) or j < len(second):
        a,b=first[i%len(first)],second[j%len(second)]
        advance_a,advance_b=(i+1)/len(first),(j+1)/len(second)
        if abs(advance_a-advance_b) < .000001:
            i,j=i+1,j+1
            verts=(a,first[i%len(first)],second[j%len(second)],b)
        elif advance_a<advance_b:
            i+=1
            verts=(a,first[i%len(first)],b)
        else:
            j+=1
            verts=(a,second[j%len(second)],b)
        bm.faces.new(verts)

def attach_hands(body):
    # V6's first 1,345 vertices are the reposed Snow basis itself. Its
    # following vertices belong to the now-replaced procedural forearm.
    donor_meshes = [ASSET.objects[f"Snow hand and arm {label}"].data for label in ("R","L")]
    bm = bmesh.new()
    bm.from_mesh(body.data)
    rings=[]
    for side in (-1,1):
        def in_wrist(v):
            return side*v.co.x>.265 and v.co.z<1.023
        region=[v for v in bm.verts if in_wrist(v)]
        region += [e for e in bm.edges if all(in_wrist(v) for v in e.verts)]
        region += [f for f in bm.faces if all(in_wrist(v) for v in f.verts)]
        cut = bmesh.ops.bisect_plane(bm,geom=region,dist=.000001,
                                    plane_co=(side*.373,0,.873),plane_no=(side*.27,0,1),
                                    clear_inner=True)
        boundary=[e for e in cut["geom_cut"] if isinstance(e,bmesh.types.BMEdge) and e.is_boundary]
        rings.append(ordered_loop(boundary))
    for v in bm.verts:
        v.co=body_point(*v.co)
    for donor, ring in zip(donor_meshes,rings):
        count=len(donor.vertices)-90
        assert count==1345
        new=[]
        for v in list(donor.vertices)[:count]:
            new.append(bm.verts.new(v.co))
        for f in donor.polygons:
            if all(i<count for i in f.vertices):
                bm.faces.new([new[i] for i in f.vertices])
        donor_edges={e for v in new for e in v.link_edges if e.is_boundary}
        inner=ordered_loop(donor_edges)
        donor_center=sum((v.co for v in inner),Vector())/len(inner)
        body_center=sum((v.co for v in ring),Vector())/len(ring)
        shift=body_center-donor_center
        # Separate the two ring planes by a short wrist segment.
        shift.z-=.012
        for v in new:
            v.co+=shift
        bridge(bm,ring,inner)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(body.data)
    bm.free()
    body.data.update()
    body["Hand credit"] = CREDIT
    body["Hand source"] = "https://studio.blender.org/characters/snow/v4/"
    body["Hand license"] = "https://creativecommons.org/licenses/by/4.0/"
    body["Changes"] = "Human mesh fit to design; Snow basis reposed, mirrored and joined at both wrist borders."

def build_body():
    add_reference()
    with bpy.data.libraries.load(str(LIBRARY), link=False) as (_, target):
        target.collections=[BASE]
    group=target.collections[0]
    SCENE.collection.children.link(group)
    body=next(o for o in group.objects if o.parent is None)
    body.location-=group.instance_offset
    group.instance_offset=(0,0,0)
    bpy.context.view_layer.update()
    for eye in body.children:
        eye.data=eye.data.copy()
    original=ARGS.output.with_name("body-appended.blend")
    save(original)
    # The source body is authored in identity space after removing display offset.
    assert body.matrix_world.translation.length<.0001
    body.name=BODY
    body["Body library"] = "Human-Base-Bodies.blend / Body Male - Realistic / CC0"
    body.data.materials.clear()
    body.data.materials.append(bpy.data.materials["Skin • warm ochre"])
    bpy.context.view_layer.update()
    eyes=[(eye,eye.matrix_world.translation.copy()) for eye in body.children]
    attach_hands(body)
    for eye, pos in eyes:
        x,y,z=body_point(*pos)
        eye.matrix_parent_inverse=Matrix.Identity(4)
        eye.location=(x,y+.004,z)
        eye.scale=(.84,.85,.88)
        eye.data.materials.clear()
        eye.data.materials.append(material("Aged ivory eye",(.60,.50,.38),.55))
        eye.data.materials.append(material("Dark brown iris",(.026,.014,.008),.45))
        minimum=min(v.co.y for v in eye.data.vertices)
        maximum=max(v.co.y for v in eye.data.vertices)
        for p in eye.data.polygons:
            p.material_index=int(p.center.y < minimum+(maximum-minimum)*.36)
        eye.name="Human base eye "+("R" if pos.x<0 else "L")
    for obj in list(group.objects):
        ASSET.objects.link(obj)
        group.objects.unlink(obj)
    bpy.data.collections.remove(group)
    bpy.context.view_layer.update()
    for obj in list(ASSET.objects):
        if obj.name.startswith(("Angular head","Angular ear","Contoured neck","Snow hand and arm")):
            bpy.data.objects.remove(obj,do_unlink=True)
    for p in body.data.polygons:
        p.material_index=0
        p.use_smooth=False
    SCENE["Body mesh provenance"] = body["Body library"]
    save(ARGS.output)

def change_world(obj, deform):
    matrix=obj.matrix_world
    inverse=matrix.inverted()
    for v in obj.data.vertices:
        v.co=inverse @ Vector(deform(*(matrix@v.co)))
    obj.data.update()


def sewn_upper_robe():
    """Sew both sleeve tubes into armholes in the torso's outside surface."""
    old=[ASSET.objects[n] for n in ("Upper robe","Angular robe sleeve R","Angular robe sleeve L")]
    bm=bmesh.new()
    torso=[bm.verts.new(old[0].matrix_world@v.co) for v in old[0].data.vertices]
    for row in range(6):
        for col in range(12):
            if row in (3,4) and (2<=col<4 or 8<=col<10):
                continue
            a,b=col,(col+1)%12
            corners=[torso[row*12+a],torso[row*12+b],torso[(row+1)*12+b],torso[(row+1)*12+a]]
            bm.faces.new(corners)
    for side, start, sleeve in ((-1,8,old[1]),(1,2,old[2])):
        perimeter=[(3,c) for c in range(start,start+3)]
        perimeter += [(4,start+2)]
        perimeter += [(5,c) for c in range(start+2,start-1,-1)]
        perimeter += [(4,start)]
        corners=[torso[r*12+c] for r,c in perimeter]
        outer=[bm.verts.new(sleeve.matrix_world@v.co) for v in list(sleeve.data.vertices)[:60]]
        inner=[bm.verts.new(sleeve.matrix_world@sleeve.data.vertices[i].co) for i in range(70,90)]
        for j in range(10):
            k=(j+1)%10
            for r in range(5):
                bm.faces.new((outer[r*10+j],outer[r*10+k],outer[(r+1)*10+k],outer[(r+1)*10+j]))
            bm.faces.new((outer[j],inner[j],inner[k],outer[k]))
            bm.faces.new((inner[j],inner[10+j],inner[10+k],inner[k]))
        axis=Vector((side*.46,0,-.88)).normalized()
        transverse=axis.cross(Vector((0,1,0)))
        bridge(bm,corners,outer[50:60],transverse)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context="VERTS")
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    mesh=bpy.data.meshes.new("External robe with sewn shoulder transitions")
    bm.to_mesh(mesh)
    bm.free()
    obj=bpy.data.objects.new("Main robe with continuous sleeves",mesh)
    ASSET.objects.link(obj)
    # Reapply the established painted cloth atlas by sampling the old surface
    # onto this new topology, so nearby wraps retain their cloth palette.
    from mathutils.bvhtree import BVHTree
    sources=[]
    for previous in old:
        data=previous.data
        vertices=[previous.matrix_world@v.co for v in data.vertices]
        polys=[tuple(p.vertices) for p in data.polygons]
        sources.append((BVHTree.FromPolygons(vertices,polys),data))
    mesh.materials.append(old[0].data.materials[0])
    uv=mesh.uv_layers.new(name=old[0].data.uv_layers.active.name)
    for polygon in mesh.polygons:
        hit,data=min(((tree.find_nearest(polygon.center),data) for tree,data in sources),
                     key=lambda pair:pair[0][3])
        source_face=data.polygons[hit[2]]
        center=sum((data.uv_layers.active.data[i].uv for i in source_face.loop_indices),Vector((0,0)))
        center/=len(source_face.loop_indices)
        for i in polygon.loop_indices:
            uv.data[i].uv=center
    for previous in old:
        bpy.data.objects.remove(previous,do_unlink=True)
    return obj


def linen_insert():
    # Under the crossed outer facings, the light linen fills the V visible in the design.
    ranges=[(1.548,-.039,.040,-.031),(1.523,-.049,.048,-.054),
            (1.483,-.039,.042,-.075),(1.445,-.022,.025,-.090),
            (1.408,-.006,.009,-.100)]
    points=[]
    for z,left,right,y in ranges:
        points.extend(((left,y+.009,z),((left+right)/2,y,z+.001),(right,y+.005,z)))
    mesh=bpy.data.meshes.new("Layered linen undercollar surface")
    mesh.from_pydata(points,[],[(j*3+k,(j+1)*3+k,(j+1)*3+k+1,j*3+k+1)
                               for j in range(len(ranges)-1) for k in (0,1)])
    mesh.update()
    ob=bpy.data.objects.new("Visible cream linen undercollar",mesh)
    ASSET.objects.link(ob)
    for color in ((.32,.267,.191),(.38,.320,.227)):
        mesh.materials.append(material("Weathered linen",color))
    for p in mesh.polygons:
        p.material_index=p.index%2
    return ob


def reseat_shoulder_patch(robe):
    from mathutils.bvhtree import BVHTree
    bpy.context.view_layer.update()
    shell=BVHTree.FromObject(robe,bpy.context.evaluated_depsgraph_get())
    for obj in list(ASSET.objects):
        if not obj.name.startswith(("Patched right shoulder","Patched shoulder facing","Patch stitch")):
            continue
        def follow(x,y,z):
            point=Vector((x,y,z))
            hit, normal, _, distance=shell.find_nearest(point)
            outward=Vector((0,y-.017,z-1.33))
            if normal.dot(outward)<0:
                normal=-normal
            clearance=(point-hit).dot(normal)
            weight=smooth(1.338,1.428,z)*(1-smooth(.033,.066,distance))
            edge = .003 if obj.name.startswith("Patch stitch") else .002
            return point + normal * max(0,edge-clearance) * weight
        change_world(obj,follow)


def dress():
    robe=sewn_upper_robe()
    reseat_shoulder_patch(robe)
    tunic=ASSET.objects["Inner cross-collar tunic"]
    def fit_inner_tunic(x,y,z):
        armhole=.058*smooth(.057,.108,abs(x))*(1-smooth(.008,.080,abs(z-1.21)))
        return (x+math.copysign(armhole,x),y,z)
    change_world(tunic,fit_inner_tunic)
    linen_insert()
    # Bring the standing fold into contact with the fitted neck.
    for name in ("Dark stand collar behind neck","Narrow linen line above back collar"):
        obj=ASSET.objects[name]
        change_world(obj,lambda x,y,z:(x*1.06,y+.007,z+.005))
    save(ARGS.output)


def fit_under_clothing(body):
    def fit(x,y,z):
        broad = smooth(.88,1.01,z)*(1-smooth(1.43,1.545,z))
        center = 1-smooth(.13,.24,abs(x))
        y = .017+(y-.017)*(1-.24*broad*center)
        x *= 1-.06*broad*center
        delt = smooth(.079,.153,abs(x))*(1-smooth(.215,.287,abs(x)))
        z -= .054*delt*smooth(1.215,1.392,z)*(1-smooth(1.466,1.535,z))
        hips = smooth(.46,.65,z)*(1-smooth(.99,1.08,z))
        if abs(x)<.24:
            x*=1-.098*hips
            y=.015+(y-.015)*(1-.28*hips)
        arm = smooth(.134,.218,abs(x))*smooth(1.02,1.13,z)*(1-smooth(1.31,1.455,z))
        ax = interpolate(((1.06,.270),(1.16,.246),(1.26,.205),(1.37,.160)), z)
        x += arm*.42*((ax if x>0 else -ax)-x)
        y += arm*.47*(.024-y)
        neckback = smooth(1.365,1.425,z)*(1-smooth(1.49,1.537,z))*smooth(.034,.078,y)
        y -= .024*neckback
        hollow = smooth(1.166,1.22,z)*(1-smooth(1.365,1.41,z))
        socket = smooth(.075,.115,abs(x))*(1-smooth(.149,.205,abs(x)))
        y = .017+(y-.017)*(1-.27*hollow*socket)
        x *= 1-.09*hollow*(1-smooth(.157,.191,abs(x)))
        underarm = smooth(1.145,1.184,z)*(1-smooth(1.239,1.284,z))
        side = -1 if x<0 else 1
        trial=abs(x)
        mid = smooth(.119,.151,trial)*(1-smooth(.19,.24,trial))
        x += side * underarm * mid * (.047*smooth(.136,.165,trial)-.023)
        y = .019+(y-.019)*(1-.33*underarm*mid)
        x -= side *.012*(1-smooth(.012,.028,abs(z-1.018)))*smooth(.31,.343,trial)
        leg = 1-smooth(.31,.52,z)
        if z<.52:
            sid = -1 if x<0 else 1
            x=sid*.136+(x-sid*.136)*(1-.43*leg)
            y=.007+(y-.007)*(1-.61*leg)
            z+=.014*(1-smooth(.023,.11,z))
        return (x,y,z)
    change_world(body,fit)


def model_irises(body):
    iris=material("Dark umber iris",(.055,.025,.015),.51)
    pupil=material("Near-black pupil",(.009,.005,.003),.43)
    bpy.context.view_layer.update()
    for eye in body.children:
        matrix=eye.matrix_world
        center=matrix.translation
        globe=[matrix@v.co for v in eye.data.vertices]
        rx,ry,rz=(max(abs(v[i]-center[i]) for v in globe) for i in range(3))
        def surface(x,z):
            scale=1-((x-center.x)/rx)**2-((z-center.z)/rz)**2
            return (x,center.y-ry*math.sqrt(max(0,scale))-.00060,z)
        points=[surface(center.x,center.z)]
        for radius in (.0020,.0045):
            for i in range(12):
                angle=math.tau*i/12
                points.append(surface(center.x+radius*math.cos(angle),
                                      center.z+radius*math.sin(angle)))
        faces=[]
        for i in range(12):
            j=(i+1)%12
            faces.append((0,1+i,1+j))
            faces.append((1+i,13+i,13+j,1+j))
        mesh=bpy.data.meshes.new("Iris and pupil")
        mesh.from_pydata(points,[],faces)
        mesh.materials.append(pupil)
        mesh.materials.append(iris)
        for face in mesh.polygons:
            face.material_index=face.index%2
        ob=bpy.data.objects.new("Fitted iris "+eye.name[-1],mesh)
        ASSET.objects.link(ob)


def face_details(body):
    from mathutils.bvhtree import BVHTree
    bpy.context.view_layer.update()
    tree = BVHTree.FromObject(body,bpy.context.evaluated_depsgraph_get())
    hair = material("Dark warm hair and beard",(.042,.029,.020))
    beard_light = material("Worn beard facets",(.063,.046,.032))
    def project(x,z,offset):
        point,*_=tree.ray_cast(Vector((x,-.4,z)),Vector((0,1,0)))
        if point is None:
            raise ValueError(f"Face detail misses skin at {(x,z)}")
        return (x,point.y-offset,z)
    def strip(name,points):
        vertices=[]
        for x,z,width in points:
            vertices += [project(x,z+width/2,.0025),project(x,z-width/2,.0025)]
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(vertices,[],[(i,i+1,i+3,i+2) for i in range(0,len(vertices)-2,2)])
        ob=bpy.data.objects.new(name,mesh)
        ASSET.objects.link(ob)
        mesh.materials.append(hair)
    for label, side in (("R",-1),("L",1)):
        strip("Slanted eyebrow "+label,[(side*x,z,w) for x,z,w in
                  ((.010,1.668,.005),(.019,1.671,.009),(.031,1.672,.010),
                   (.045,1.669,.007),(.056,1.663,.001))])
        strip("Tapered moustache "+label,[(side*x,z,w) for x,z,w in
                  ((.003,1.598,.007),(.012,1.598,.009),(.022,1.594,.009),
                   (.031,1.586,.007),(.035,1.579,.001))])
    old=bpy.data.objects.get("Tapered pointed beard")
    if old:
        bpy.data.objects.remove(old,do_unlink=True)
    root=[project(x,z,.0035) for x,z in ((-.018,1.561),(-.008,1.568),(0,1.579),(.008,1.568),(.019,1.561))]
    last=(.001,-.077,1.528)
    points=root+[(0,-.096,1.550),last,(-.012,-.079,1.549),(.012,-.080,1.548)]
    faces=[(0,1,5,7),(1,2,5),(2,3,5),(3,4,8,5),(5,8,6),(5,6,7),(8,4,6),(0,7,6)]
    mesh=bpy.data.meshes.new("Pointed Daoist goatee")
    mesh.from_pydata(points,[],faces)
    ob=bpy.data.objects.new(mesh.name,mesh)
    ASSET.objects.link(ob)
    mesh.materials.append(hair)
    mesh.materials.append(beard_light)
    for p in mesh.polygons:
        p.material_index=int(p.index in (1,3,5))


def fit_reference_envelope(body):
    def wrist_position(x,y,z):
        amount = .025*(1-smooth(.84,1.012,z))*smooth(.237,.30,abs(x))
        return (x-math.copysign(amount,x),y,z)
    change_world(body,wrist_position)
    for obj in ASSET.objects:
        if not obj.name.startswith(("Main robe with continuous sleeves","Rolled linen cuff",
                                   "Patched right shoulder","Patched shoulder facing","Patch stitch")):
            continue
        def outer_shape(x,y,z):
            x,y,z=wrist_position(x,y,z)
            outer=smooth(.14,.21,abs(x))
            shoulder=outer*smooth(1.31,1.423,z)*(1-smooth(1.45,1.52,z))
            elbow=(1-smooth(.017,.077,abs(1.095-z)))*smooth(.27,.327,abs(x))
            return (x+math.copysign(.015*elbow,x),y,z+.026*shoulder)
        change_world(obj,outer_shape)


def finish():
    body=ASSET.objects[BODY]
    fit_under_clothing(body)
    fit_reference_envelope(body)
    for name in ("Folded navy headcloth","Navy headcloth Lower binding","Navy headcloth Folded edge"):
        change_world(ASSET.objects[name],
                     lambda x,y,z: (x,y,z+.020*(1-smooth(1.675,1.740,z))*(1-smooth(-.052,.005,y))))
    face_details(body)
    model_irises(body)
    save(ARGS.output)


def add_calibrated_reference_planes():
    import numpy as np
    from mathutils import Euler
    raw=bpy.data.images.load(str(DESIGN),check_existing=True)
    width,height=raw.size
    data=np.empty(height*width*4,dtype=np.float32)
    raw.pixels.foreach_get(data)
    data=data.reshape(height,width,4)
    guides=bpy.data.collections.new("Design reference • orthographic crops")
    SCENE.collection.children.link(guides)
    settings=[
        ("Front",294,(54,534),(0,.47),0),
        ("Right",752,(620,940),(.47,0),-math.pi/2),
        ("Back",1241,(1001,1481),(0,-.47),math.pi),
    ]
    for name,cx,(lower,upper),(x,y),turn in settings:
        pixels=data[:,cx-240:cx+240,:].copy()
        pixels[:,:max(0,lower-(cx-240)),3]=0
        pixels[:,max(0,upper-(cx-240)):,3]=0
        img=bpy.data.images.new(f"Shen Zhao design {name}",480,height,alpha=True)
        img.pixels.foreach_set(pixels.ravel())
        img.pack()
        ob=bpy.data.objects.new(img.name,None)
        guides.objects.link(ob)
        ob.empty_display_type="IMAGE"
        ob.data=img
        ob.empty_display_size=height/554
        ob.empty_image_depth="BACK"
        ob.show_empty_image_orthographic=True
        ob.show_empty_image_perspective=False
        ob.show_empty_image_only_axis_aligned=True
        ob.color[3]=.48
        ob.location=(x,y,(1001-height/2)/554)
        ob.rotation_euler=Euler((math.pi/2,0,turn),"XYZ")
        ob.hide_render=True
        ob.hide_select=True
    guides.hide_viewport=True


def export():
    body=ASSET.objects[BODY]
    modifier=body.modifiers.new("Low Poly • continuous body and hands","DECIMATE")
    modifier.ratio=.245
    for eye in body.children:
        detail = eye.modifiers.new("Low Poly • eyeball","DECIMATE")
        detail.ratio = .15
    add_calibrated_reference_planes()
    bpy.context.view_layer.update()
    graph=bpy.context.evaluated_depsgraph_get()
    total=0
    staging=bpy.data.collections.new("Temporary export")
    groups={name:[] for name in ("Character","Bell","TalismanPouch")}
    bell=("Left bell","Left hip bronze","Bell clapper","Clapper pin")
    pouch=("Right hip flat","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")
    for obj in ASSET.objects:
        kind="Bell" if obj.name.startswith(bell) else "TalismanPouch" if obj.name.startswith(pouch) else "Character"
        data=bpy.data.meshes.new_from_object(obj.evaluated_get(graph),depsgraph=graph)
        data.calc_loop_triangles()
        total+=len(data.loop_triangles)
        groups[kind].append((obj,data))
    SCENE["Asset triangles"]=total
    SCENE["Asset state"]="Static Low Poly V7 rebuilt from fitted Human Base Meshes and Snow hands"
    SCENE["Hand attribution"]=CREDIT
    SCENE.render.filepath="//shen-zhao-lowpoly-v7-render.png"
    save(ARGS.output.with_suffix(".blend"))
    SCENE.collection.children.link(staging)
    joined=[]
    for name, meshes in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for original,data in meshes:
            ob=bpy.data.objects.new(original.name+" export",data)
            staging.objects.link(ob)
            ob.matrix_world=original.matrix_world.copy()
            ob.select_set(True)
            bpy.context.view_layer.objects.active=ob
        bpy.ops.object.join()
        ob=bpy.context.view_layer.objects.active
        ob.name=name
        if name=="Character":
            for key in ("Body library","Hand credit","Hand source","Hand license","Changes"):
                ob[key]=body[key]
        joined.append(ob)
    bpy.ops.object.select_all(action="DESELECT")
    for ob in joined:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(ARGS.output.with_suffix(".glb")),export_format="GLB",
                             use_selection=True,export_animations=False,export_yup=True,export_extras=True)
    print("Asset triangles",total)


{"body": build_body, "dress": dress, "finish": finish, "export": export}[ARGS.stage]()
