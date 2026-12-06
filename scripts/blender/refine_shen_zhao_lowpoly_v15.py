"""Refine the registered V14 head against the original orthographic reference."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import bmesh

parser=argparse.ArgumentParser()
parser.add_argument("stage", choices=("hat","hair","planes","nose","eyes","export"))
parser.add_argument("destination",type=Path)
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene=bpy.context.scene
asset=bpy.data.collections["Shen Zhao | low poly"]
body=asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(low,high,v):
    t=max(0,min(1,(v-low)/(high-low)))
    return t*t*(3-2*t)


def band(center,width,v):
    return 1-ramp(0,width,abs(v-center))


def material(name,rgb):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    bsdf=m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value=(*rgb,1)
    bsdf.inputs["Roughness"].default_value=.9
    bsdf.inputs["Specular IOR Level"].default_value=.12
    return m


def build(name,points,faces,palette,slots):
    data=bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    ob=bpy.data.objects.new(name,data)
    asset.objects.link(ob)
    for mat in palette:
        data.materials.append(mat)
    for p,i in zip(data.polygons,slots):
        p.material_index=i
    return ob


def move(ob,warp):
    matrix=ob.matrix_world.copy()
    inv=matrix.inverted()
    for v in ob.data.vertices:
        v.co=inv@Vector(warp(*(matrix@v.co)))
    ob.data.update()


def save():
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))



def export():
    bpy.context.view_layer.update()
    graph=bpy.context.evaluated_depsgraph_get()
    total=0
    staging=bpy.data.collections.new("Temporary export")
    groups={name:[] for name in ("Character","Bell","TalismanPouch")}
    bell=("Left bell","Left hip bronze","Bell clapper","Clapper pin")
    pouch=("Right hip flat","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")
    for obj in asset.objects:
        kind="Bell" if obj.name.startswith(bell) else "TalismanPouch" if obj.name.startswith(pouch) else "Character"
        data=bpy.data.meshes.new_from_object(obj.evaluated_get(graph),depsgraph=graph)
        data.calc_loop_triangles()
        total+=len(data.loop_triangles)
        groups[kind].append((obj,data))
    scene["Asset triangles"]=total
    scene["Asset state"]="Static Low Poly V15 • asymmetric cloth and refined head"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v15-render.png"
    save()
    scene.collection.children.link(staging)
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
    bpy.ops.export_scene.gltf(filepath=str(args.destination.with_suffix(".glb")),export_format="GLB",
                             use_selection=True,export_animations=False,export_yup=True,export_extras=True)
    print("Asset triangles",total)


def normals(ob):
    mesh = bmesh.new()
    mesh.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    mesh.to_mesh(ob.data)
    mesh.free()


def crown():
    for ob in list(asset.objects):
        if ob.name.startswith(("Folded navy headcloth", "Navy headcloth")):
            bpy.data.objects.remove(ob, do_unlink=True)
    ink = [material(f"V15 indigo fold {i}", rgb) for i, rgb in enumerate((
        (.024,.026,.044), (.021,.023,.040), (.029,.033,.051),
        (.016,.018,.032), (.026,.027,.044), (.013,.014,.024),
    ))]
    # Front reference: high crown shoulder at left, sloped right wing, arched brow.
    # Side reference: upper rear corner at screen x=82 and point at x=51.
    brim = [
        (.000,-.100,1.703),(.045,-.093,1.696),(.078,-.058,1.678),
        (.079,.002,1.656),(.058,.080,1.651),(.000,.100,1.649),
        (-.056,.076,1.650),(-.081,.005,1.654),(-.080,-.047,1.681),(-.048,-.092,1.695),
    ]
    middle = [
        (.005,-.097,1.725),(.054,-.094,1.718),(.083,-.046,1.710),
        (.083,.010,1.700),(.058,.080,1.689),(-.005,.099,1.677),
        (-.060,.082,1.686),(-.086,.016,1.704),(-.083,-.037,1.711),(-.057,-.087,1.720),
    ]
    high = [
        (.004,-.073,1.755),(.044,-.068,1.746),(.100,-.030,1.734),
        (.084,.021,1.744),(.035,.051,1.767),(.006,.040,1.782),
        (-.077,.095,1.771),(-.108,.042,1.740),(-.087,-.031,1.746),(-.051,-.067,1.751),
    ]
    # The rear flap grows from the same crown mesh. It shares the high shoulder
    # and folds inward over the rear band without a separate pentagonal shell.
    vertices = brim + middle + high + [(-.027,.015,1.769),(-.051,.119,1.683),
                                       (-.016,.080,1.742),(.038,.103,1.705),(-.084,.107,1.710)]
    faces = []
    slots = []
    for level in range(2):
        for i in range(10):
            if level == 1 and i in (4, 5, 6):
                continue
            j = (i + 1) % 10
            a, b = level*10+i, level*10+j
            if i % 3 == 0:
                faces.extend([(a,b,a+10),(b,b+10,a+10)])
            else:
                faces.extend([(a,b,b+10),(a,b+10,a+10)])
            slots.extend(((level+i)%3, (i+level+1)%4))
    faces += [(14,15,33),(14,33,24),(24,33,32),(24,32,25),(25,32,26),
              (26,32,31),(32,33,31),(15,16,31),(15,31,33),(16,17,34),
              (16,34,31),(26,31,34),(26,34,27),(17,27,34)]
    slots += [1,2,0,2,2,1,3,1,0,0,0,2,3,1]
    for i in range(10):
        faces.append((20+i,20+(i+1)%10,30))
        slots.append((1,4,0,4,0,2,1,3,2,0)[i])
    faces.append(tuple(reversed(range(10))))
    slots.append(5)
    cloth = build("Folded navy headcloth • integral asymmetric wrap", vertices, faces, ink, slots)
    normals(cloth)


def body_surface():
    evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return BVHTree.FromPolygons(
        [evaluated.matrix_world @ point.co for point in evaluated.data.vertices],
        [tuple(face.vertices) for face in evaluated.data.polygons],
    )


def hair():
    hair_cap = asset.objects["Hair cap • temple to nape"]
    for index, vertex in enumerate(hair_cap.data.vertices[:64]):
        x,y,z = vertex.co
        behind = band(.047,.034,y)*ramp(.020,.052,abs(x))
        edge = 1.0 if index < 32 else .42
        vertex.co.y += (.005 + .004 * math.sin(index*1.7))*behind*edge
        vertex.co.z -= .007*behind*edge
    def seat_under_wrap(x,y,z):
        nape = ramp(.050,.079,y)*ramp(1.654,1.675,z)
        return x*(1-.020*nape), y-.010*nape, z
    move(hair_cap, seat_under_wrap)
    surface = body_surface()
    # Project the reference nape edge onto the skin behind the ear.
    for index, z in ((8,1.626),(9,1.607),(10,1.585),(11,1.586),
                     (21,1.586),(22,1.585),(23,1.607),(24,1.626)):
        vertex = hair_cap.data.vertices[index]
        sign = math.copysign(1,vertex.co.x)
        y = vertex.co.y
        hit, _, _, _ = surface.ray_cast((sign*.155,y,z),(-sign,0,0),.154)
        if hit is not None:
            vertex.co = (hit.x+sign*.003,y,z)
    hair_cap.data.update()
    for ob in asset.objects:
        if ob.name.startswith("Gathered low bun"):
            move(ob, lambda x,y,z:(x*1.065,.090+(y-.090)*1.07,1.621+(z-1.616)*.78))
        elif ob.name.startswith("Hair cap • earside strand"):
            move(ob,lambda x,y,z:(x*1.017,y+.006*band(1.620,.030,z),z-.0015))
        elif ob.name.startswith(("Temple hair","Tapered side lock")):
            move(ob,lambda x,y,z:(x,y+.008*band(1.612,.040,z),z+.0045*band(1.604,.020,z)))


def add_skin(name, colors):
    start = len(body.data.materials)
    for number, rgb in enumerate(colors, 1):
        body.data.materials.append(material(f"Face • V15 {name} {number}",rgb))
    return start


def planes():
    def reshape(x,y,z):
        a = abs(x)
        front = 1-ramp(-.080,-.026,y)
        cheek = ramp(.024,.045,a)*(1-ramp(.057,.070,a))
        ridge = 1.612+(a-.045)*.72
        malar = band(ridge+.012,.019,z)
        hollow = band(ridge-.012,.020,z)
        # Keep the existing central profile while reducing the lateral muzzle.
        lateral_mouth = band(.025,.016,a)*band(1.586,.026,z)*front
        jaw = ramp(.028,.046,a)*band(1.568+(y+.072)*.52,.018,z)*band(-.049,.051,y)
        jaw_tip = band(1.563,.028,z)*ramp(.020,.043,a)*band(-.068,.045,y)
        ear_lobe = ramp(.064,.080,a)*band(.000,.041,y)*band(1.628,.038,z)
        return (x*(1-.046*cheek*hollow*front+.025*jaw-.105*jaw_tip),
                y+front*cheek*(.004*hollow-.0025*malar)+.0032*lateral_mouth-.006*ear_lobe,
                z+.0032*jaw)

    move(body, reshape)
    for ob in asset.objects:
        if ob.name.startswith(("Moustache •", "Mouth •", "Chin beard •")):
            move(ob, reshape)
    base = add_skin("oblique cheek", ((.365,.206,.112),(.311,.156,.081),(.264,.121,.059),
                                      (.326,.174,.089),(.243,.108,.053),(.311,.153,.091)))
    for p in body.data.polygons:
        x,y,z = p.center
        a = abs(x)
        if a<.025 and y<-.094 and 1.573<z<1.593:
            p.material_index=base+5
        elif .024<a<.069 and -.109<y<.004 and 1.551<z<1.642:
            line = 1.603+(a-.036)*.65+(y+.063)*.45
            jawline = 1.558+(y+.080)*.50
            if z < jawline-.010 and y>-.085 and a>.031:
                slot = 4
            elif z > line+.009:
                slot = 0
            elif z > line-.005:
                slot = 1
            elif z > line-.022:
                slot = 2
            else:
                slot = 3
            p.material_index = base + slot


def nose():
    def reshape(x,y,z):
        a = abs(x)
        wing = band(.015,.011,a)*band(1.614,.013,z)
        front = 1-ramp(-.097,-.076,y)
        crease = band(.022,.009,a)*band(1.616,.010,z)
        return x*(1+.028*wing*front),y-.0021*wing*front+.0023*crease*front,z-.0011*wing*front
    move(body, reshape)
    base = add_skin("nose planes", ((.390,.213,.117),(.354,.182,.093),(.301,.148,.075),(.250,.109,.054)))
    for p in body.data.polygons:
        x,y,z=p.center
        a=abs(x)
        if a < .026 and y < -.090 and 1.601 < z < 1.646:
            if z < 1.613 and a>.006:
                slot = 3
            elif a < .0075:
                slot = 0
            elif a < .017:
                slot = 1
            else:
                slot = 2
            p.material_index = base + slot


def eyes():
    def aperture(x,y,z):
        a=abs(x)
        w=band(.029,.017,a)*(1-ramp(-.085,-.062,y))
        zone = (1-ramp(.010,.022,abs(a-.029)))*band(1.649,.017,z)*(1-ramp(-.085,-.059,y))
        center = math.copysign(.029,x)
        return x+zone*(.0027+.23*(x-center)),y,z+.0018*w+.22*(z-1.649)*zone
    move(body, aperture)
    bpy.context.view_layer.update()
    surface=body_surface()
    for ob in asset.objects:
        if ob.name.startswith("Upper lid •"):
            move(ob, aperture)
            mat=ob.data.materials[0]
            tone=(.095,.047,.027,1)
            mat.diffuse_color=tone
            mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=tone
        elif ob.name.startswith("Brow •"):
            # Lower the outer end and bring the inner end towards the bridge.
            def brow(x,y,z):
                a=abs(x)
                x-=math.copysign(.0015*band(.014,.012,a),x)
                z-=.0017*ramp(.030,.055,a)
                point, _, _, _=surface.ray_cast((x,-.22,z),(0,1,0),.18)
                return x,point.y-.0012 if point is not None else y,z
            move(ob,brow)
        elif ob.name.startswith(("Human base eye","Fitted iris")):
            move(ob, aperture)


if args.stage == "export":
    export()
else:
    {"hat": crown, "hair": hair, "planes": planes, "nose": nose, "eyes": eyes}[args.stage]()
    save()
