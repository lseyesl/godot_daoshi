"""Refine the calibrated Shen Zhao V7 asset in three separately reviewed stages."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

parser = argparse.ArgumentParser()
parser.add_argument("stage", choices=("silhouette", "patch", "face", "export"))
parser.add_argument("destination", type=Path)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
scene = bpy.context.scene
asset = bpy.data.collections["Shen Zhao | low poly"]
body = asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(low, high, value):
    t = max(0, min(1, (value-low)/(high-low)))
    return t*t*(3-2*t)


def band(center, radius, value):
    return 1-ramp(0, radius, abs(value-center))


def transform(obj, warp):
    matrix = obj.matrix_world.copy()
    inverse = matrix.inverted()
    for vert in obj.data.vertices:
        vert.co = inverse @ Vector(warp(*(matrix @ vert.co)))
    obj.data.update()
    obj.data.calc_loop_triangles()


def save():
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))


def silhouette():
    def shoulder(x, y, z):
        sign = -1 if x < 0 else 1
        upper = ramp(.085,.172,abs(x)) * band(1.425,.118,z)
        right = 1 if x < 0 else .54
        sleeve = ramp(.23,.32,abs(x)) * band(1.049,.128,z)
        medial = ramp(.146,.19,abs(x)) * (1-ramp(.238,.302,abs(x))) * band(1.166,.164,z)
        chest = (1-ramp(.13,.221,abs(x))) * band(1.218,.188,z)
        waist = (1-ramp(.135,.202,abs(x))) * band(1.12,.139,z)
        x = x+sign*(.024*right*upper-.012*sleeve-.015*medial)-x*.052*waist
        y -= .023*chest*(1-ramp(-.075,-.016,y))
        z += (.021*right*upper
              - .012*(1-right)*band(1.484,.059,z)*ramp(.075,.128,abs(x)))
        return x, y, z

    def coat(x, y, z):
        weight = (1-ramp(.467,.583,z)) * ramp(.418,.47,z)
        y -= .031*weight*ramp(.045,.145,y)
        z += .018*weight*(1-ramp(-.1,-.012,y))
        back = band(.685,.175,z)*ramp(.068,.16,y)
        y -= .013*back
        return x,y,z

    def trouser(x,y,z):
        weight = band(.39,.149,z)
        inward = 1-ramp(.075,.145,abs(x))
        x -= math.copysign(.016*weight*inward,x)
        y -= .014*weight*(1-ramp(-.051,-.002,y))
        y += .009*weight*ramp(.025,.095,y)
        return x,y,z

    def sash(x,y,z):
        y -= .022*band(.94,.198,z)*(1-ramp(-.107,-.035,y))
        return x,y,z

    for obj in asset.objects:
        if obj.name.startswith(("Main robe","Inner cross-collar","Crossing wide","Under collar",
                                "Rolled linen","Patched","Patch stitch")):
            transform(obj,shoulder)
        elif obj.name.startswith(("Split robe","Layered side vent","Dark inset underskirt")):
            transform(obj,coat)
        elif obj.name.startswith(("Full trouser",)):
            transform(obj,trouser)
        elif obj.name.startswith(("Long sash","Short sash","Twisted front sash")):
            transform(obj,sash)



def matte(name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color,1)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color,1)
    bsdf.inputs["Roughness"].default_value = .84
    return mat


def mesh(name, vertices, faces, materials):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],faces)
    data.update()
    obj = bpy.data.objects.new(name,data)
    asset.objects.link(obj)
    for mat in materials:
        data.materials.append(mat)
    return obj


def trim_polygon(points, distance, sign):
    kept = []
    for (a,uva),(b,uvb) in zip(points,points[1:]+points[:1]):
        da,db = sign*distance(a),sign*distance(b)
        if da>=0:
            kept.append((a,uva))
        if (da>=0) != (db>=0):
            weight=da/(da-db)
            kept.append((a.lerp(b,weight),uva.lerp(uvb,weight)))
    return kept


def world_tree(obj, evaluated=False):
    if evaluated:
        obj = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    data = obj.data
    data.calc_loop_triangles()
    return BVHTree.FromPolygons([obj.matrix_world@v.co for v in data.vertices],
                                [tuple(t.vertices) for t in data.loop_triangles],
                                all_triangles=True)


def cloth_boundary(z,y):
    return -.172 + .57*(z-1.320) + .014*ramp(.00,.085,y)


def rebuild_patch():
    robe = asset.objects["Main robe with continuous sleeves"]
    old_data = robe.data
    old_data.calc_loop_triangles()
    planes = (
        lambda p: cloth_boundary(p.z,p.y)-p.x,
        lambda p: p.z-1.274-.42*(p.x+.230)-.011*ramp(.02,.10,-p.y),
        lambda p: 1.504-p.z,
    )
    old_uv=old_data.uv_layers.active
    vertices, faces, material_ids, face_uvs, keyed = [], [], [], [], {}
    palette=[(.282,.192,.115),(.309,.214,.137),(.292,.198,.122),
             (.257,.170,.098),(.321,.229,.144),(.294,.207,.133),
             (.306,.220,.137)]

    def vertex(p):
        key = tuple(round(float(c),6) for c in p)
        if key not in keyed:
            keyed[key] = len(vertices)
            vertices.append(p)
        return keyed[key]

    for tri in old_data.loop_triangles:
        poly = [(robe.matrix_world @ old_data.vertices[index].co,
                 old_uv.data[loop].uv.copy())
                for index,loop in zip(tri.vertices,tri.loops)]
        sections=[(poly,True)]
        for plane in planes:
            pieces=[]
            for polygon,inside in sections:
                pieces += [(trim_polygon(polygon,plane,1),inside),
                           (trim_polygon(polygon,plane,-1),False)]
            sections=[(polygon,inside) for polygon,inside in pieces if len(polygon)>=3]
        for polygon,inside in sections:
            uv_by_id={vertex(p):uv for p,uv in polygon}
            ids=tuple(uv_by_id)
            if len(ids)<3:
                continue
            faces.append(ids)
            face_uvs.append([uv_by_id[i] for i in ids])
            material_ids.append(1+(tri.polygon_index*11+3)%len(palette) if inside else 0)

    data = bpy.data.meshes.new("Sewn robe with inset repair panel")
    data.from_pydata(vertices,[],faces)
    data.update()
    data.materials.append(old_data.materials[0])
    for i,c in enumerate(palette,1):
        data.materials.append(matte(f"Repaired ochre cloth {i}",c))
    uv = data.uv_layers.new(name=old_uv.name)
    for polygon, coords, material_index in zip(data.polygons,face_uvs,material_ids):
        polygon.material_index=material_index
        for loop,coord in zip(polygon.loop_indices,coords):
            uv.data[loop].uv=coord
    robe.data=data
    robe.matrix_world.identity()
    robe["Repair panel"]="Right shoulder material region, shares the fitted outer surface."
    for old in list(asset.objects):
        if old.name.startswith(("Patched","Patch stitch")):
            bpy.data.objects.remove(old,do_unlink=True)
    sew_patch(robe)


def sew_patch(robe):
    surface = world_tree(robe)
    gold = matte("Ochre raised shoulder stitches",(.429,.230,.073))
    shade = matte("Ochre stitch shaded facets",(.324,.157,.048))
    for label,side in (("front",-1),("rear",1)):
        for number,z in enumerate((1.419,1.384,1.348,1.315),1):
            x = cloth_boundary(z,.095*side)
            length = .029-.0018*number
            path=[]
            for i in range(4):
                h=i/3-.5
                anchor,_,_,_=surface.ray_cast(Vector((x+h*length,side*.35,z+h*.010*side)),
                                               Vector((0,-side,0)))
                if anchor is None:
                    raise RuntimeError(f"Shoulder stitch {label} {number} missed its garment.")
                anchor.y += side*(.0043 + .0022*(1-abs(h)*2))
                path.append(anchor)
            points=[]
            for i,center in enumerate(path):
                radius=(.0018,.0031,.0031,.0018)[i]
                for j in range(6):
                    angle=math.tau*j/6
                    points.append(center+Vector((0,radius*math.sin(angle),radius*math.cos(angle))))
            faces=[tuple(reversed(range(6))),tuple(range(18,24))]
            for i in range(3):
                for j in range(6):
                    k=(j+1)%6
                    faces.append((6*i+j,6*i+k,6*(i+1)+k,6*(i+1)+j))
            stitch=mesh(f"Patch stitch {label} {number}",points,faces,[gold,shade])
            for p in stitch.data.polygons:
                p.material_index=int(p.index%6==4)



def color_skin():
    shades = [( .446,.239,.145),(.406,.209,.119),(.377,.186,.106),
              (.344,.168,.091),(.300,.144,.077),(.486,.267,.164)]
    for i,color in enumerate(shades):
        body.data.materials.append(matte(f"Face ochre facet {i+1}",color))
    for p in body.data.polygons:
        x,y,z=p.center
        a=abs(x)
        if z<1.564 or z>1.709 or y>-.029:
            continue
        cheek = band(.048,.023,a)*band(1.607+(a-.041)*.54,.033,z)
        socket = band(.031,.022,a)*band(1.657,.022,z)
        jaw = band(.049,.025,a)*band(1.583,.030,z)
        lip = band(1.583,.008,z)*(1-ramp(.012,.026,a))
        nose=(1-ramp(.006,.019,a))*band(1.625,.025,z)
        depth = cheek*.68+socket*.26+jaw*.16+lip*.34
        if nose>.46:
            p.material_index=6
        elif depth>.62:
            p.material_index=5
        elif depth>.48:
            p.material_index=4
        elif depth>.32:
            p.material_index=3
        elif depth>.14:
            p.material_index=2
        else:
            p.material_index=1


def face_revision():
    def head(x,y,z):
        center = (1-ramp(.013,.042,abs(x))) * band(1.622,.034,z)
        eye = band(.028,.018,abs(x)) * band(1.655,.012,z)
        front = 1-ramp(-.075,-.049,y)
        y -= .012*center*front
        z -= .0035*eye*front*ramp(1.650,1.656,z)
        outer = ramp(.032,.065,abs(x))*band(1.589,.041,z)*front
        x *= 1-.036*outer
        return x,y,z

    transform(body,head)
    color_skin()
    for old in list(asset.objects):
        if old.name.startswith(("Slanted eyebrow","Tapered moustache","Pointed Daoist")):
            bpy.data.objects.remove(old,do_unlink=True)
    for eye in body.children:
        for mat in eye.data.materials:
            if mat.name.startswith("Aged ivory"):
                bsdf = mat.node_tree.nodes.get("Principled BSDF")
                bsdf.inputs["Base Color"].default_value=(.295,.220,.159,1)
    for ob in asset.objects:
        if ob.name.startswith("Folded navy headcloth"):
            transform(ob,lambda x,y,z:(x,y+.015*ramp(1.697,1.781,z),z-.012*ramp(1.708,1.784,z)))
    bpy.context.view_layer.update()
    skin=world_tree(body, evaluated=True)
    dark = matte("Brows • soot brown",(.029,.019,.014))
    beard = matte("Moustache and chin • warm charcoal",(.036,.024,.016))
    tip = matte("Hair • worn charcoal edge",(.065,.042,.028))
    lid = matte("Upper lash line",(.102,.055,.031))

    def project(x,z,offset):
        p,_,_,_=skin.ray_cast(Vector((x,-.30,z)),Vector((0,1,0)))
        if p is None:
            raise RuntimeError(f"Facial anchor outside skin {(x,z)}")
        return (x,p.y-offset,z)

    def ribbon(name,stations,mat,depth=.0017):
        samples=[]
        for a,b in zip(stations,stations[1:]):
            samples += [tuple(u+(v-u)*i/3 for u,v in zip(a,b)) for i in range(3)]
        samples.append(stations[-1])
        points=[]
        for x,z,thick in samples:
            points.extend((project(x,z+thick*.5,depth),project(x,z-thick*.5,depth)))
        faces=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(samples)-1)]
        mesh(name,points,faces,[mat])

    for label,sign in (("R",-1),("L",1)):
        ribbon("Tapered angular eyebrow "+label,[(sign*x,z,w) for x,z,w in
                ((.009,1.663,.007),(.019,1.668,.0088),(.031,1.671,.008),
                 (.043,1.6695,.0065),(.0555,1.667,.0013))],dark)
        ribbon("Moustache sweep "+label,[(sign*x,z,w) for x,z,w in
                ((.001,1.599,.0042),(.008,1.6,.0071),(.019,1.596,.0068),
                 (.029,1.590,.0060),(.036,1.582,.0014))],beard)
        ribbon("Upper lid contour "+label,[(sign*x,z,w) for x,z,w in
                ((.018,1.651,.0013),(.023,1.6535,.00165),(.030,1.654,.0016),
                 (.036,1.6525,.00135),(.041,1.65,.0007))],lid,.0012)

    # The short lower-lip point grows into the beard, which follows the chin in profile.
    crown=[project(x,z,.0035) for x,z in
          ((-.018,1.560),(-.013,1.557),(-.007,1.562),(-.002,1.574),
           (.003,1.572),(.007,1.562),(.013,1.557),(.018,1.560))]
    verts=crown+[(-.011,-.076,1.544),project(0,1.553,.005),(.011,-.075,1.544),
                 (-.006,-.074,1.534),(0,-.076,1.521),(.005,-.072,1.534)]
    faces=[(0,1,8),(1,2,9,8),(2,3,4,9),(4,5,9),(5,6,10,9),
           (6,7,10),(8,9,11),(9,12,11),(9,13,12),(9,10,13),(8,11,12),(10,12,13)]
    goatee=mesh("Pointed chin beard • split facets",verts,faces,[beard,tip])
    for i in (1,4,6):
        goatee.data.polygons[i].material_index=1
    collar_revision()


def collar_revision():
    insert=asset.objects["Visible cream linen undercollar"]
    muted=matte("Inner folded linen shadow",(.234,.181,.118))
    pale=matte("Inner folded linen",(.312,.255,.178))
    edge=matte("Inner folded linen edge",(.364,.305,.224))
    stations = (
        (1.545, -.038, .039, -.043, -.024),
        (1.518, -.048, .048, -.057, -.021),
        (1.481, -.038, .040, -.075, -.015),
        (1.447, -.023, .025, -.091, -.005),
        (1.415, -.007, .010, -.099, .003),
    )
    verts=[]
    faces=[]
    for z,left,right,y,seam in stations:
        setback=.005*band(1.465,.096,z)
        y += setback
        return_depth=.014+.013*band(1.486,.07,z)
        verts.extend(((left-.006,y+return_depth,z),(left,y+.006,z),(seam-.003,y,z),
                      (seam+.003,y-.002,z),(right,y+.005,z),(right+.006,y+return_depth,z)))
    for i in range(len(stations)-1):
        for j in range(5):
            a=i*6+j
            faces.append((a,a+6,a+7,a+1))
    new=mesh("Crossed linen insert • integrated overlapping fold",verts,faces,[muted,edge,pale])
    for p in new.data.polygons:
        p.material_index=(0,0,1,2,0)[p.index%5]
    bpy.data.objects.remove(insert,do_unlink=True)
    for name in ("Seated linen V Underlap","Seated linen V Overlap"):
        bpy.data.objects.remove(asset.objects[name],do_unlink=True)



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
    scene["Asset state"]="Static Low Poly V8 • calibrated silhouette, repair panel and face"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v8-render.png"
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



if args.stage == "export":
    export()
else:
    {"silhouette":silhouette,"patch":rebuild_patch,"face":face_revision}[args.stage]()
    save()
