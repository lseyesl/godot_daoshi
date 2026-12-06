"""Refit the side forehead and the headcloth junction on the registered V15 asset."""
import argparse
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

parser=argparse.ArgumentParser()
parser.add_argument("stage", choices=("forehead","export"))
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
    scene["Asset state"]="Static Low Poly V16 • profile forehead and brow"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v16-render.png"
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


def refit_forehead():
    cloth = asset.objects["Folded navy headcloth • integral asymmetric wrap"]
    # The original cloth ends at (327, 131) in the registered right profile.
    # Fit the front rim and feather the move before the temple and upper fold.
    for idx, dy, dz in ((0,-.0052,-.0076),(1,-.0043,-.0016),(9,-.0043,-.0016),
                        (10,.0015,.0000),(11,-.0004,.0000),(19,-.0004,.0000)):
        point = cloth.data.vertices[idx].co
        point.y += dy
        point.z += dz
    cloth.data.update()

    # Coarse displacement of one continuous forehead surface. Distances are
    # measured along the front axis from the registered profile overlay.
    stations = ((120,6),(129,24),(135,35),(140,25),(146,13),(152,5),(158,0),
                (168,-4),(175,-2),(181,2),(188,2),(194,0))
    pixel_size = .275 / 420

    def refit(x, y, z):
        row = 210 + (1.644-z)/pixel_size
        shift = 0.0
        for (a, first), (b, last) in zip(stations, stations[1:]):
            if a <= row <= b:
                t = (row-a)/(b-a)
                shift = first+(last-first)*t
                break
        central = 1-ramp(.037,.067,abs(x))
        frontal = 1-ramp(-.078,-.053,y)
        return x, y-shift*pixel_size*central*frontal, z

    move(body, refit)
    bpy.context.view_layer.update()
    evaluated = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    surface = BVHTree.FromPolygons(
        [evaluated.matrix_world @ point.co for point in evaluated.data.vertices],
        [tuple(face.vertices) for face in evaluated.data.polygons],
    )

    # Follow the visible meeting line of the forehead and the temple lock.
    hair = asset.objects["Hair cap • temple to nape"]
    for ring in (0, 32):
        strength = 1.0 if ring == 0 else .45
        for index, shift in ((3,.007),(4,.021),(5,.029),(6,.012),
                             (29,.007),(28,.021),(27,.029),(26,.012)):
            point = hair.data.vertices[ring+index].co
            y = point.y-shift*strength
            side = 1 if point.x > 0 else -1
            hit, _, _, _ = surface.ray_cast((side*.15,y,point.z),(-side,0,0),.15)
            if hit is not None:
                point.x = hit.x+side*.0017
                point.y = y
    hair.data.update()

    def seat_brow(x, y, z):
        point, _, _, _ = surface.ray_cast((x,-.24,z),(0,1,0),.20)
        return x, point.y-.00145 if point is not None else y, z

    for ob in asset.objects:
        if ob.name.startswith("Brow •"):
            move(ob, seat_brow)


if args.stage == "export":
    export()
else:
    refit_forehead()
    save()
