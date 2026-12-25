"""Fit the existing Shen Zhao asset to registered reference views."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

parser = argparse.ArgumentParser()
parser.add_argument("stage", choices=("shoulder", "head", "lower", "color", "export"))
parser.add_argument("destination", type=Path)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
scene = bpy.context.scene
asset = bpy.data.collections["Shen Zhao | low poly"]
body = asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(lo, hi, value):
    t = max(0, min(1, (value-lo)/(hi-lo)))
    return t*t*(3-2*t)


def band(center, width, value):
    return 1-ramp(0,width,abs(value-center))


def move(obj, deform):
    matrix = obj.matrix_world.copy()
    inverse = matrix.inverted()
    for vert in obj.data.vertices:
        vert.co = inverse @ Vector(deform(*(matrix @ vert.co)))
    obj.data.update()


def save():
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))


def matte(name, color):
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=(*color,1)
    mat.use_nodes=True
    bsdf=mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value=(*color,1)
    bsdf.inputs["Roughness"].default_value=.84
    return mat


def mesh(name, verts, faces, materials):
    data=bpy.data.meshes.new(name)
    data.from_pydata(verts,[],faces)
    data.update()
    ob=bpy.data.objects.new(name,data)
    asset.objects.link(ob)
    for mat in materials:
        data.materials.append(mat)
    return ob


def shoulder():
    def finish_profile(x,y,z):
        wing=ramp(.083,.155,abs(x))
        primary=band(1.441,.071,z)*wing
        outer=band(1.352,.096,z)*ramp(.176,.231,abs(x))
        elbow=band(1.175,.075,z)*ramp(.209,.260,abs(x))
        if x<0:
            x-=.020*primary
            z+=.009*primary
            x+=.005*elbow
        else:
            x-=.011*primary+.012*outer+.009*elbow
            z-=.008*primary
        # Reduce the collar flare while restoring the mid-shoulder's width.
        s=-1 if x<0 else 1
        x+=s*(.010*band(1.445,.037,z)*wing-.013*band(1.493,.039,z)*ramp(.072,.120,abs(x)))
        y+=.008*band(1.387,.086,z)*wing*(1-ramp(-.075,-.027,y))
        y+=.010*band(1.463,.082,z)*ramp(.036,.079,y)
        return x,y,z

    for ob in asset.objects:
        if ob.name.startswith(("Main robe", "Patch stitch", "Inner cross-collar", "Crossing wide")):
            move(ob,finish_profile)
    collar=asset.objects["Dark stand collar behind neck"]
    def rear_stand(x,y,z):
        rear=ramp(.010,.042,y)
        trim=band(1.502,.058,z)
        return (x*(1+.18*trim*rear), y+.014*rear*trim, z-.009*rear*trim*(1-ramp(1.51,1.538,z)))
    move(collar,rear_stand)
    for ob in asset.objects:
        if ob.name.startswith(("Back collar", "Linen back")):
            move(ob,rear_stand)
    cross_linen()
    rear_collar_binding(collar)



def rear_collar_binding(collar):
    def surface(ob):
        geometry=ob.data
        geometry.calc_loop_triangles()
        return BVHTree.FromPolygons([ob.matrix_world@v.co for v in geometry.vertices],
            [tuple(t.vertices) for t in geometry.loop_triangles],all_triangles=True)

    trees=[surface(asset.objects["Main robe with continuous sleeves"]),surface(collar)]
    lining=matte("Back collar • dark slate",(.052,.058,.073))
    crease=matte("Back collar • turning edge",(.074,.082,.100))
    points=[]
    count=11
    for width,z,fall in ((.059,1.543,.011),(.070,1.521,.010),(.091,1.492,.013)):
        for i in range(count):
            t=2*i/(count-1)-1
            x=.003+width*t
            height=z-fall*t*t
            hits=[tree.ray_cast(Vector((x,.29,height)),Vector((0,-1,0)))[0] for tree in trees]
            measured=[p.y for p in hits if p is not None and p.y>.019]
            y=max(measured,default=.047-.012*t*t)
            points.append((x,y+.0032,height))
    faces=[(i,i+1,i+1+count,i+count) for i in range(count-1)]
    faces += [(i+count,i+count+1,i+2*count+1,i+2*count) for i in range(count-1)]
    panel=mesh("Back collar • fitted continuous binding",points,faces,[lining,crease])
    for p in panel.data.polygons:
        p.material_index=int(p.index<count-1)

def cross_linen():
    old=next(o for o in asset.objects if o.name.startswith("Crossed linen insert"))
    bpy.data.objects.remove(old,do_unlink=True)
    warm=matte("Inner collar • muted old linen",(.275,.215,.146))
    edge=matte("Inner collar • diagonal binding",(.406,.346,.255))
    shadow=matte("Inner collar • fold shadow",(.207,.154,.099))
    frame=( # z, xL, xR, y(front); the narrow stripe crosses into the bottom overlap
        (1.548,-.042,.043,-.043), (1.524,-.049,.047,-.049),
        (1.492,-.039,.040,-.058), (1.461,-.025,.024,-.076),
        (1.435,-.009,.012,-.090), (1.419,-.002,.006,-.097))
    points=[]
    for i,(z,l,r,y) in enumerate(frame):
        # Explicit width and small depth across the fold, plus turned-in sides.
        t=i/(len(frame)-1)
        a=l+(r-l)*(.30+.31*t)
        b=min(r,a+(.011-.007*t))
        points.extend(((l-.006,y+.026,z),(l,y+.006,z),(a,y,z),
                       (b,y-.0017,z),(r,y+.005,z),(r+.006,y+.026,z)))
    faces=[]
    for j in range(len(frame)-1):
        for k in range(5):
            a=6*j+k
            faces.append((a,a+6,a+7,a+1))
    ob=mesh("Crossed linen insert • turned overlap",points,faces,[shadow,warm,edge])
    for p in ob.data.polygons:
        p.material_index=(0,1,2,1,0)[p.index%5]


def head():
    def facial_profile(x,y,z):
        on_face=1-ramp(-.061,-.022,y)
        height=ramp(1.539,1.584,z)*(1-ramp(1.662,1.705,z))
        nose=(1-ramp(.014,.039,abs(x)))*band(1.620,.046,z)
        y-=on_face*(.010*height+.008*nose)
        return x,y,z

    for ob in asset.objects:
        if ob==body or ob.name.startswith(("Human base eye","Shen iris","Fitted iris",
                                           "Tapered angular eyebrow","Upper lid contour",
                                           "Moustache sweep","Pointed chin beard")):
            move(ob,facial_profile)
    # Keep the forehead band on the scalp while correcting the top fold.
    def fold(x,y,z):
        top=ramp(1.716,1.777,z)
        rear=ramp(.032,.096,y)
        front=1-ramp(-.089,-.036,y)
        y-=.032*top*rear
        y+=.021*rear*band(1.693,.045,z)
        y-=.021*front*band(1.685,.061,z)
        z-=.020*top*max(-1,min(1,x/.082))
        x-=.006*top
        return x,y,z

    for ob in asset.objects:
        if ob.name.startswith(("Folded navy", "Navy headcloth")):
            move(ob,fold)
        elif ob.name.startswith("Gathered low bun"):
            move(ob,lambda x,y,z: (x*.87, .091+(y-.091)*.96, 1.614+(z-1.608)*1.08))
        elif ob.name.startswith("Tapered side lock"):
            def wisp(x,y,z):
                fall=1-ramp(1.589,1.649,z)
                return (x+math.copysign(.007*fall,x),y-.008*fall,z-.006*fall)
            move(ob,wisp)


    brim_flap()


def brim_flap():
    # The rear contour has a lifted fold onset and a visible descending flap.
    colors=[matte("Headcloth rear fold • navy",(.047,.054,.076)),
            matte("Headcloth rear fold • face",(.060,.065,.089)),
            matte("Headcloth rear fold • underside",(.030,.035,.051))]
    points=[
        (-.068,.046,1.771),(-.010,.059,1.777),(.052,.046,1.764),
        (-.077,.106,1.726),(-.012,.108,1.732),(.061,.089,1.722),
        (-.066,.125,1.692),(-.009,.121,1.705),(.056,.096,1.713),
    ]
    faces=[(0,3,4),(0,4,1),(1,4,2),(2,4,5),(3,6,4),(6,7,4),(4,7,8),(4,8,5)]
    ob=mesh("Navy headcloth • folded rear flap",points,faces,colors)
    for poly in ob.data.polygons:
        poly.material_index=(1,0,1,0,2,0,0,2)[poly.index]
    modifier=ob.modifiers.new("Turned cloth thickness","SOLIDIFY")
    modifier.thickness=.0026


def lower():
    def hem(x,y,z):
        back=ramp(.045,.138,y)
        y+=back*(.034*band(.589,.079,z)-.020*band(.488,.055,z))
        front=1-ramp(-.10,-.045,y)
        y-=.012*front*band(.823,.100,z)
        return x,y,z

    def hand_envelope(x,y,z):
        w=ramp(.26,.32,abs(x))*(1-ramp(.935,1.012,z))*ramp(.707,.756,z)
        if x<0:
            x+=w*(.009+.009*band(.776,.071,z))
        else:
            x+=w*(.008*band(.907,.077,z)-.006*band(.780,.062,z))
        return x,y,z

    move(body,hand_envelope)
    for ob in asset.objects:
        if ob.name.startswith(("Split robe","Layered side vent","Dark inset underskirt")):
            move(ob,hem)
        elif ob.name.startswith("Full trouser"):
            def leg(x,y,z):
                t=band(.375,.158,z)
                y+=.012*t*ramp(.024,.090,y)
                x-=math.copysign(.006*t*ramp(.154,.202,abs(x)),x)
                return x,y,z
            move(ob,leg)
        elif ob.name.startswith(("Right hip flat","Pouch","Visible talisman","Simple charm",
                                 "Cinnabar","Tied cord")):
            move(ob,lambda x,y,z:(x+.009,y-.013,z+.002))


    sash_rings()


def sash_rings():
    for ob in list(asset.objects):
        if ob.name.startswith(("Waist sash winding","Flat sash foundation")):
            bpy.data.objects.remove(ob,do_unlink=True)
    palette=[matte("Wound sash • "+str(i),c) for i,c in enumerate((
        (.112,.042,.025),(.123,.050,.032),(.083,.030,.019),
        (.098,.035,.022),(.136,.056,.034),(.072,.026,.015)))]
    wrap_surfaces=[]
    for ob in asset.objects:
        if not ob.name.startswith(("Main robe","Inner cross-collar","Split robe")):
            continue
        ob.data.calc_loop_triangles()
        wrap_surfaces.append(BVHTree.FromPolygons([ob.matrix_world@v.co for v in ob.data.vertices],
                            [tuple(t.vertices) for t in ob.data.loop_triangles],all_triangles=True))
    count=20
    for layer,zbase in enumerate((1.025,1.061,1.102,1.138)):
        points=[]
        for j,(lift,ridge) in enumerate(((0,0),(.008,.001),(.033,.005),(.043,0))):
            for i in range(count):
                theta=math.tau*i/count
                sway=(.009 if layer%2==0 else -.007)*math.sin(theta+.6*layer)
                sway+=.004*math.sin(3*theta+layer)*(.75 if j<2 else 1.1)
                z=zbase+lift+sway
                rx=.137+ridge+.0008*layer
                ry=.117+ridge+.006*max(0,-math.sin(theta))
                normal=Vector((rx*math.cos(theta),ry*math.sin(theta),0)).normalized()
                center=Vector((.005,.003,z))
                hits=[tree.ray_cast(center+normal*.193,-normal,.178)[0] for tree in wrap_surfaces]
                extent=max(((p-center).dot(normal) for p in hits if p is not None),default=0)
                base=math.hypot(rx*math.cos(theta),ry*math.sin(theta))
                radius=max(base,min(base+.010,extent+.004+ridge))
                points.append(center+normal*radius)
        faces=[(r*count+i,r*count+(i+1)%count,(r+1)*count+(i+1)%count,(r+1)*count+i)
               for r in range(3) for i in range(count)]
        wrap=mesh(f"Waist sash winding • fitted tier {layer+1}",points,faces,palette)
        for p in wrap.data.polygons:
            r,i=divmod(p.index,count)
            p.material_index=5 if r==0 else (layer+(i//4)%2)%4 if r==1 else (1,4,0,1)[layer]

def color():
    import numpy as np

    def tint(material, factor):
        bsdf=material.node_tree.nodes.get("Principled BSDF")
        rgba=bsdf.inputs["Base Color"].default_value
        rgba[:3]=[rgba[i]*factor[i] for i in range(3)]
        material.diffuse_color=rgba

    painted={}
    for ob in asset.objects:
        if not ob.name.startswith(("Main robe","Split robe","Layered side vent")):
            continue
        old=ob.data.materials[0]
        if old.name not in painted:
            name=old.name
            mat=old.copy()
            mat.name="Blue-grey robe • reference color"
            node=next(n for n in mat.node_tree.nodes if n.type=="TEX_IMAGE")
            original=node.image
            image=original.copy()
            image.name="Robe atlas • reference blue grey"
            pixels=np.empty(len(image.pixels),dtype=np.float32)
            image.pixels.foreach_get(pixels)
            palette=pixels.reshape(-1,4)
            # Blender image values are in the sRGB-encoded atlas. Apply the
            # measured channel tuning while preserving its painted variation.
            palette[:,:3]*=np.array((.893,.929,.967),dtype=np.float32)
            image.pixels.foreach_set(pixels)
            image.update()
            image.pack()
            node.image=image
            painted[name]=mat
        ob.data.materials[0]=painted[old.name]
    robe=asset.objects["Main robe with continuous sleeves"]
    for m in list(robe.data.materials)[1:]:
        if m.name.startswith("Repaired ochre"):
            tint(m,(.77,.62,.53))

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
    scene["Asset state"]="Static Low Poly V10 • registered reference refinement"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v10-render.png"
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
    {"shoulder":shoulder,"head":head,"lower":lower,"color":color}[args.stage]()
    save()
