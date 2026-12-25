"""Restore a rigid wrist-driven hand pose on the Shen Zhao V18 asset."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

parser=argparse.ArgumentParser()
parser.add_argument("stage", choices=("wrists","export"))
parser.add_argument("destination",type=Path)
parser.add_argument("--hand-source",type=Path)
parser.add_argument("--flex",type=float,default=-13)
parser.add_argument("--twist",type=float,default=39)
parser.add_argument("--splay",type=float,default=10)
parser.add_argument("--lift",type=float,default=.014)
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene=bpy.context.scene
asset=bpy.data.collections["Shen Zhao | low poly"]
body=asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(low,high,v):
    t=max(0,min(1,(v-low)/(high-low)))
    return t*t*(3-2*t)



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
    scene["Asset state"]="Static Low Poly V19 • wrist-driven hand pose"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v19-render.png"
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


def wrists():
    if args.hand_source is None:
        parser.error("--hand-source is required for the wrists stage")
    with bpy.data.libraries.load(str(args.hand_source),link=False) as (source, target):
        if body.name not in source.objects:
            raise ValueError("The hand source does not contain the fitted body")
        target.objects=[body.name]
    old=target.objects[0]
    if len(old.data.vertices)!=len(body.data.vertices) or any(
        tuple(a.vertices)!=tuple(b.vertices) for a,b in zip(old.data.edges,body.data.edges)
    ) or len(old.data.edges)!=len(body.data.edges):
        raise ValueError("Hand source requires identical body topology and vertex order")

    # Measured centers of each original and fitted wrist cross-section.
    centers={
        -1:(Vector((-.341,-.035,.912)),Vector((-.349,.019,.913))),
         1:(Vector(( .357,-.035,.912)),Vector(( .366,.020,.913))),
    }
    transforms={
        side:Matrix.Rotation(math.radians(-side*args.splay),3,"Y") @
             Matrix.Rotation(math.radians(args.flex),3,"X") @
             Matrix.Rotation(math.radians(args.twist*side),3,"Z")
        for side in centers
    }
    original=old.matrix_world.copy()
    current=body.matrix_world.copy()
    inverse=current.inverted()
    fixed=0
    for vertex,source_vertex in zip(body.data.vertices,old.data.vertices):
        source_point=original@source_vertex.co
        if abs(source_point.x)<.24 or not .68<source_point.z<.946:
            continue
        side=1 if source_point.x>0 else -1
        before,after=centers[side]
        rigid=after+Vector((0,0,args.lift))+transforms[side]@(source_point-before)
        # Rigid across the entire palm and fingers. Blend only at the wrist.
        weight=1-ramp(.892,.946,source_point.z)
        fixed+=weight==1
        vertex.co=inverse@((current@vertex.co).lerp(rigid,weight))
    body.data.update()
    bpy.data.objects.remove(old,do_unlink=True)
    if fixed==0:
        raise ValueError("No distal hand vertices were selected")
    print("Vertices using exactly the rigid hand pose:",fixed)


if args.stage=="export":
    export()
else:
    wrists()
    save()
