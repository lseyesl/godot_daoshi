"""Refine Shen Zhao V17 using registered whole-body and local scans."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

parser=argparse.ArgumentParser()
parser.add_argument("stage", choices=("neck","arms","hem","sash","export"))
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
    scene["Asset state"]="Static Low Poly V18 • full-body registered refinement"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v18-render.png"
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


def band(center, width, value):
    return 1-ramp(0,width,abs(value-center))


def interpolated(stations, z):
    for (lower, first),(upper,last) in zip(stations,stations[1:]):
        if lower<=z<=upper:
            return first+(last-first)*((z-lower)/(upper-lower))
    return 0.0


def neck():
    # Right-profile trace from the space below the jaw through the collar edge.
    trace=((1.498,0),(1.521,.017),(1.530,.0185),(1.539,.019),(1.547,.013),
           (1.557,.005),(1.571,0))
    def reshape(x,y,z):
        face=1-ramp(-.039,-.011,y)
        middle=1-ramp(.024,.055,abs(x))
        return x,y-interpolated(trace,z)*face*middle,z
    move(body,reshape)


def arms():
    def sleeves(x,y,z):
        a=abs(x)
        inner=band(.215,.070,a)*ramp(.152,.188,a)*band(1.072,.156,z)
        outer=ramp(.262,.335,a)*band(1.107,.110,z)
        lateral=-.025*inner+.008*outer if x>0 else 0
        trace=((.710,.027),(.779,.034),(.842,.043),(.897,.052),(.949,.052),
               (1.017,.041),(1.085,.029),(1.158,.013),(1.218,0))
        depth=ramp(.195,.276,a)*interpolated(trace,z)
        return x+lateral,y+depth,z

    def hands(x,y,z):
        x,y,z=sleeves(x,y,z)
        span=ramp(.205,.275,abs(x))
        palm=band(.855,.171,z)*span
        side=1 if x>=0 else -1
        tip=(1-ramp(.786,.924,z))*ramp(.68,.739,z)*span
        sweep=band(.836,.110,z)*span
        turn=side*.40*sweep
        center_x=side*.337
        dx=x-center_x
        dy=y-.024
        x=center_x+dx*math.cos(turn)-dy*math.sin(turn)
        y=.024+dx*math.sin(turn)+dy*math.cos(turn)-.013*sweep
        return x+side*.012*palm,y,z+.020*tip

    move(body,hands)
    move(asset.objects["Main robe with continuous sleeves"],sleeves)
    for obj in asset.objects:
        if obj.name.startswith("Rolled linen cuff"):
            move(obj,sleeves)


def hem():
    trace=((.494,0),(.519,.013),(.555,.024),(.612,.024),(.661,.007),(.690,0))
    def broaden(x,y,z):
        depth=ramp(.033,.092,y)*interpolated(trace,z)
        return x,y+depth,z-.16*depth
    for obj in asset.objects:
        if obj.name.startswith(("Split robe panel","Layered side vent")):
            move(obj,broaden)


def sash():
    layers=sorted((obj for obj in asset.objects if obj.name.startswith("Waist sash winding")),
                  key=lambda obj:obj.name)
    for index,obj in enumerate(layers):
        tilt=(-.079,.053,-.047,.055)[index]
        def wind(x,y,z):
            # The front crossings meet the original knot; the rear reads as folded layers.
            on_surface=ramp(.045,.098,abs(y))
            rear=ramp(.024,.103,y)
            return x,y-.005*rear,z+tilt*x*on_surface
        move(obj,wind)
    long_tail=asset.objects["Long sash tail"]
    def fold_tail(x,y,z):
        loose=1-ramp(.82,1.063,z)
        return x,y+loose*(.009-.88*(x-.033)),z-.025*loose
    move(long_tail,fold_tail)
    mats={mat for obj in layers for mat in obj.data.materials}
    for mat in mats:
        for node in mat.node_tree.nodes:
            if node.type=="BSDF_PRINCIPLED":
                color=node.inputs["Base Color"]
                r,g,b,a=color.default_value
                color.default_value=(r*.80,g*.86,b*.91,a)
                mat.diffuse_color=color.default_value


if args.stage=="export":
    export()
else:
    {"neck":neck,"arms":arms,"hem":hem,"sash":sash}[args.stage]()
    save()
