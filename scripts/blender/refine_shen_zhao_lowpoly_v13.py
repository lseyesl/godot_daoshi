"""Refit the projected side depth of Shen Zhao and rebuild the chin volume."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

parser=argparse.ArgumentParser()
parser.add_argument("stage", choices=("profile","beard","export"))
parser.add_argument("destination",type=Path)
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene=bpy.context.scene
asset=bpy.data.collections["Shen Zhao | low poly"]
body=asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(lo,hi,x):
    t=max(0,min(1,(x-lo)/(hi-lo)))
    return t*t*(3-2*t)


def interp(points,x):
    for (a,b),(c,d) in zip(points,points[1:]):
        if x<=c:
            return b+(d-b)*max(0,(x-a)/(c-a))
    return points[-1][1]


def move(ob,deform):
    matrix=ob.matrix_world.copy()
    inverse=matrix.inverted()
    for v in ob.data.vertices:
        v.co=inverse@Vector(deform(*(matrix@v.co)))
    ob.data.update()


def save():
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))


def profile():
    # From calibrated x-coordinates on the side image. Values are depth shifts
    # in metres, interpolated vertically and eased into the lateral cheek.
    depths=((1.525,0),(1.541,0),(1.552,-.010),(1.563,-.017),
            (1.575,-.014),(1.585,-.010),(1.594,-.010),(1.601,-.009),
            (1.609,-.014),(1.615,-.006),(1.621,.0015),(1.630,.0005),
            (1.637,-.003),(1.646,-.012),(1.654,-.017),(1.665,-.022),
            (1.678,-.022),(1.684,-.018),(1.692,-.007),(1.697,-.001),(1.710,0))

    jaw_line=((-0.106,1.551),(-0.083,1.553),(-0.068,1.559),
              (-0.047,1.571),(-0.036,1.584),(-0.024,1.609),(-0.012,1.625))
    def reshape(x,y,z):
        frontal=1-ramp(-.065,-.019,y)
        axis=1-ramp(.019,.061,abs(x))
        depth=interp(depths,z)*frontal*axis
        # The neck stays attached while the lateral underside becomes a
        # clearer plane below the ear-to-chin line in the profile reference.
        jaw=ramp(.023,.039,abs(x))*(1-ramp(.052,.067,abs(x)))
        taper=ramp(1.542,1.566,z)*(1-ramp(1.607,1.631,z))
        on_side=ramp(-.104,-.080,y)*(1-ramp(-.029,-.006,y))
        edge=interp(jaw_line,y)
        at_edge=1-ramp(.002,.020,abs(z-edge))
        z+=.007*jaw*taper*on_side*at_edge
        below=1-ramp(-.018,-.003,z-edge)
        x*=1-.070*taper*on_side*below
        return x,y+depth,z

    move(body,reshape)
    for ob in asset.objects:
        if ob.name.startswith(("Human base eye","Fitted iris","Brow •","Upper lid •",
                              "Moustache •","Mouth •")):
            move(ob,reshape)

    mat=bpy.data.materials.new("Face • lateral jaw shadow")
    mat.diffuse_color=(.256,.124,.071,1)
    mat.use_nodes=True
    shader=mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=mat.diffuse_color
    shader.inputs["Roughness"].default_value=.87
    slot=len(body.data.materials)
    body.data.materials.append(mat)
    for polygon in body.data.polygons:
        x,y,z=polygon.center
        sample_z=interp(jaw_line,y)
        if (.025<abs(x)<.058 and -.094<y<-.023 and 1.547<z<1.605
                and -.008<z-sample_z<.003):
            polygon.material_index=slot


def beard():
    old=asset.objects.get("Goatee • tapered split facets")
    mats=list(old.data.materials)
    bpy.data.objects.remove(old,do_unlink=True)
    ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    data=ev.data
    data.calc_loop_triangles()
    skin=BVHTree.FromPolygons([ev.matrix_world@v.co for v in data.vertices],
         [tuple(t.vertices) for t in data.loop_triangles],all_triangles=True)

    def face(x,z):
        p,*_=skin.ray_cast((x,-.45,z),(0,1,0),.45)
        return p.y if p is not None else -.056

    # The angular root conforms to the jaw. The underside closes into a
    # compact pointed volume whose side outline is controlled separately.
    # Each section is side, diagonal front, center-front, diagonal front,
    # side, and back. The long pointed part grows below the chin.
    rings=(
        (1.572,.003,-.104,-.091),
        (1.567,.008,-.107,-.091),
        (1.559,.015,-.110,-.081),
        (1.551,.018,-.111,-.079),
        (1.543,.011,-.111,-.088),
        (1.538,.0077,-.110,-.096),
        (1.532,.0059,-.109,-.100),
        (1.526,.0029,-.108,-.104),
        (1.522,.0007,-.107,-.106),
    )
    verts=[]
    count=8
    for row,(z,w,front,back) in enumerate(rings):
        for i in range(count):
            t=math.tau*i/count
            x=w*math.sin(t)
            y=(front+back)*.5-(back-front)*.5*math.cos(t)
            # Near the root, the front arc hugs the actual chin.
            if row<3 and math.cos(t)>.0:
                y=min(y,face(x,z)-.0014)
            zz=z
            if row in (1,2) and abs(math.sin(t))>.6:
                zz-=.0035*abs(math.sin(t))
            verts.append((x,y,zz))
    faces=[tuple(range(count-1,-1,-1))]
    for r in range(len(rings)-1):
        for j in range(count):
            a=r*count+j
            b=r*count+(j+1)%count
            faces.append((a,b,b+count,a+count))
    faces.append(tuple(range(len(verts)-count,len(verts))))
    m=bpy.data.meshes.new("Chin beard • filled tapered profile")
    m.from_pydata(verts,[],faces)
    for mat in mats:
        m.materials.append(mat)
    import bmesh
    bm=bmesh.new()
    bm.from_mesh(m)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(m)
    bm.free()
    m.update()
    ob=bpy.data.objects.new("Chin beard • shaped from profile",m)
    asset.objects.link(ob)
    for p in m.polygons:
        p.material_index=int(p.index%9 in (3,4) and p.index<32)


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
    scene["Asset state"]="Static Low Poly V13 • registered side profile and chin revision"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v13-render.png"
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



if args.stage=="export":
    export()
else:
    {"profile":profile,"beard":beard}[args.stage]()
    save()
