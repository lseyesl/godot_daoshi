"""Refine Shen Zhao V16 using checked interior feature projections."""
import argparse
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import delaunay_2d_cdt, intersect_point_tri_2d, tessellate_polygon

parser=argparse.ArgumentParser()
parser.add_argument("stage", choices=("hair","moustache","beard","brow","eyes","export"))
parser.add_argument("destination",type=Path)
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene=bpy.context.scene
asset=bpy.data.collections["Shen Zhao | low poly"]
body=asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(low,high,v):
    t=max(0,min(1,(v-low)/(high-low)))
    return t*t*(3-2*t)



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
    scene["Asset state"]="Static Low Poly V17 • interior hair and facial features"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v17-render.png"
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


def skin_surface():
    evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return BVHTree.FromPolygons(
        [evaluated.matrix_world @ point.co for point in evaluated.data.vertices],
        [tuple(face.vertices) for face in evaluated.data.polygons],
    )


def patch(name, outline, surface, materials, side=0, spacing=8, accept=None, relief=None):
    """Fit a triangulated feature outline to the registered head surface."""
    points = []
    for a,b in zip(outline, outline[1:]+outline[:1]):
        start,end=Vector(a),Vector(b)
        count=max(1,int((end-start).length/spacing)+1)
        points.extend(start.lerp(end,i/count) for i in range(count))
    rim=list(range(len(points)))
    initial=[Vector((x,y,0)) for x,y in outline]
    area=tessellate_polygon([initial])
    for x in range(min(p[0] for p in outline)+spacing,max(p[0] for p in outline),spacing):
        for y in range(min(p[1] for p in outline)+spacing,max(p[1] for p in outline),spacing):
            sample=Vector((x,y))
            if any(intersect_point_tri_2d(sample, *(initial[index].xy for index in tri)) for tri in area):
                points.append(sample)
    verts,_,triangles,*_=delaunay_2d_cdt(points,[],[rim],1,.0001)
    projected={}
    direction=Vector((-side,0,0) if side else (0,1,0))
    offset=relief if relief is not None else (.0016 if side else .0018)
    for index,point in enumerate(verts):
        u,v=point
        if side:
            pixel=.275/420
            origin=(side*.15,-.028-(u-210)*pixel,1.644+(210-v)*pixel)
        else:
            pixel=.24/420
            origin=((u-210)*pixel,-.23,1.648+(210-v)*pixel)
        hit,_,_,_=surface.ray_cast(origin,direction,.225)
        if hit is not None and (accept is None or accept(hit)):
            projected[index]=hit-direction*offset
    coords=list(projected.values())
    indexing={source:index for index,source in enumerate(projected)}
    faces=[]
    for a,b,c in triangles:
        if a not in projected or b not in projected or c not in projected:
            continue
        normal=(projected[b]-projected[a]).cross(projected[c]-projected[a])
        if normal.length<1.e-8:
            continue
        face=[indexing[i] for i in (a,b,c)]
        faces.append(tuple(face if normal.dot(direction)<0 else reversed(face)))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(coords,[],faces)
    mesh.update()
    ob=bpy.data.objects.new(name,mesh)
    asset.objects.link(ob)
    for mat in materials:
        mesh.materials.append(mat)
    if len(materials)>1:
        for face in mesh.polygons:
            face.material_index=(face.index//6)%len(materials)
    return ob


def hair():
    cap=asset.objects["Hair cap • temple to nape"]
    palette=list(cap.data.materials)[:2]
    surface=skin_surface()
    # Match the two visible hair margins separately around the ear opening.
    nape=[(91,231),(110,214),(139,201),(154,193),(150,211),
          (148,237),(158,255),(153,270),(143,294),(123,301),(115,310),
          (106,307),(97,291),(81,283)]
    temple=[(191,177),(237,158),(266,147),(271,148),(267,169),(261,188),
            (255,200),(248,206),(236,224),(224,250),(218,273),(215,255),
            (216,232),(212,208),(202,195),(191,189),(175,186)]
    for side,label in ((-1,"R"),(1,"L")):
        patch(f"Hair cap • laid nape strands {label}",nape,surface,palette,side,9)
        def temple_seat(hit):
            x_limit=.052 if side<0 else .059
            return abs(hit.x)>x_limit or hit.y>-.041
        patch(f"Hair cap • laid temple strands {label}",temple,surface,palette,side,5,temple_seat)


def take_materials(prefix):
    originals=[ob for ob in asset.objects if ob.name.startswith(prefix)]
    materials=list(originals[0].data.materials)
    for ob in originals:
        bpy.data.objects.remove(ob,do_unlink=True)
    return materials


def moustache():
    palette=take_materials("Moustache •")
    outline=[(162,322),(168,308),(182,298),(198,292),(205,285),(211,289),
             (217,286),(226,289),(235,295),(249,301),(260,311),(267,326),(256,319),
             (244,313),(228,307),(214,304),(197,308),(182,314),(170,320)]
    patch("Moustache • tapered philtrum wings",outline,skin_surface(),palette[:1],spacing=7)


def beard():
    original=asset.objects["Chin beard • shaped from profile"]
    palette=list(original.data.materials)
    surface=skin_surface()
    # The old tapered tip remains in volume; this adds the jaw-hugging roots.
    outline=[(153,349),(167,356),(181,362),(192,359),(204,346),(214,339),
             (224,350),(236,360),(249,362),(265,347),(260,357),(253,368),
             (241,376),(231,383),(222,385),(208,385),(193,384),
             (182,377),(170,371),(160,360)]
    patch("Chin beard • fitted jaw root",outline,surface,palette[:1],spacing=4,relief=.0031)
    side_root=[(270,344),(282,335),(292,339),(306,340),(319,330),(325,329),
               (325,345),(311,350),(298,353),(284,350)]
    for side,label in ((-1,"R"),(1,"L")):
        patch(f"Chin beard • fitted profile root {label}",side_root,surface,palette[:1],side,7)


def brow():
    palette=take_materials("Brow •")
    surface=skin_surface()
    outlines=(
        ("R",[(127,182),(138,168),(165,170),(195,177),(198,183),(189,187),
              (168,182),(145,181)]),
        ("L",[(233,183),(241,175),(269,171),(287,167),(299,180),(282,179),
              (252,185),(237,187)]),
    )
    for label,outline in outlines:
        patch(f"Brow • fitted arch {label}",outline,surface,palette[:1],spacing=6)


def eyes():
    for ob in asset.objects:
        if ob.name.startswith(("Fitted iris","Human base eye")):
            move(ob, lambda x,y,z:(x,y-.00175,z+.00042))


if args.stage == "export":
    export()
else:
    {"hair":hair,"moustache":moustache,"beard":beard,"brow":brow,"eyes":eyes}[args.stage]()
    save()
