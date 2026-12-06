"""Repair the neck, clothing and face on independently reviewed snapshots."""
from pathlib import Path
from math import cos, pi, sin, exp
import argparse
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

parser=argparse.ArgumentParser()
parser.add_argument("item",choices=("N01","C01","F01","export"))
parser.add_argument("destination",type=Path)
parser.add_argument("--retry",action="store_true")
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene=bpy.context.scene
asset=bpy.data.collections["Shen Zhao | low poly"]

def limit(x):
    return max(0,min(1,x))

def mesh(name,vertices,faces,mats):
    data=bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],faces)
    data.update()
    for material in mats:
        data.materials.append(material)
    obj=bpy.data.objects.new(name,data)
    asset.objects.link(obj)
    return obj

def warp(obj,fn):
    matrix=obj.matrix_world.copy()
    inv=matrix.inverted()
    for v in obj.data.vertices:
        v.co=inv@Vector(fn(matrix@v.co))
    obj.data.update()

def surfaces(names):
    bpy.context.view_layer.update()
    graph=bpy.context.evaluated_depsgraph_get()
    return [(BVHTree.FromObject(asset.objects[n],graph),asset.objects[n].matrix_world.copy())
            for n in names]

def front_hits(trees,x,z):
    hits=[]
    for tree,matrix in trees:
        inv=matrix.inverted()
        hit,normal,index,_=tree.ray_cast(inv@Vector((x,-.37,z)),inv.to_3x3()@Vector((0,1,0)))
        if hit is not None:
            hits.append((matrix@hit).y)
    return hits

def neck():
    # The V4 ring ended outside the skull and read as a separate plate.
    # These sections taper into the lower skull; the exposed chest shares
    # its top edge with the front neck cross section.
    old=asset.objects["Neck"]
    cool=old.data.materials[1]
    warm=old.data.materials[0]
    for name in ("Neck","Exposed neck and V chest"):
        bpy.data.objects.remove(asset.objects[name],do_unlink=True)
    cloth=surfaces(("Upper robe","Crossing wide ink lapel","Under collar edge"))
    rings=[
        (1.469,.016,.051,.053,.043),
        (1.497,.017,.045,.051,.042),
        (1.522,.015,.040,.047,.039),
        (1.548,.012,.035,.045,.036),
        (1.571,.011,.034,.044,.033),
        (1.592,.010,.033,.043,.033),
        (1.607,.008,.028,.036,.029),
    ]
    count=12
    vertices=[]
    for z,y,rx,front,rear in rings:
        for i in range(count):
            angle=i*2*pi/count
            x=rx*sin(angle)
            front_weight=cos(angle)
            depth=(front if front_weight>0 else rear)*front_weight
            front_y=y-depth
            if args.retry and z<=1.548 and front_weight>=.48:
                contact=front_hits(cloth,x,z)
                if contact:
                    front_y=min(front_y,min(contact)-.0045)
            vertices.append((x,front_y,z))
    prototype=[(j*count+i,j*count+(i+1)%count,(j+1)*count+(i+1)%count,(j+1)*count+i)
               for j in range(len(rings)-1) for i in range(count)]
    faces=list(prototype)
    faces.extend((tuple(reversed(range(count))),tuple(range((len(rings)-1)*count,len(vertices)))))
    edge=[2*count+i for i in (10,11,0,1,2)]
    levels=[(1.500,.039),(1.476,.027),(1.451,.017),(1.427,.009),(1.417,.004)]
    for z,width in levels:
        first=len(vertices)
        for i,factor in enumerate((-1,-.5,0,.5,1)):
            x=width*factor+.0008
            hits=front_hits(cloth,x,z)
            y=min(hits,default=-.063)-.006-(1-abs(factor))*.003
            vertices.append((x,y,z))
        for i in range(4):
            faces.append((edge[i],first+i,first+i+1,edge[i+1]))
        edge=list(range(first,first+5))
    obj=mesh("Contoured neck and exposed V chest",vertices,faces,[warm,cool])
    for j,poly in enumerate(obj.data.polygons):
        poly.material_index=int(j<len(prototype) and j%count in (3,4,5))
        poly.use_smooth=j<len(prototype)
    # Keep the new under-jaw ring below the head surface and make the measured
    # posterior nape depth monotone through the exposed silhouette.
    if args.retry:
        def toward_head(p):
            x,y,z=p
            y-=.005*limit((z-1.525)/.050)*limit((y-.018)/.034)
            return x,y,z
        warp(obj,toward_head)
    print("Posterior neck maxima:",[(z,round(y+rear,3)) for z,y,rx,front,rear in rings])

def clothing():
    skin_and_coat=surfaces(("Upper robe","Contoured neck and exposed V chest"))
    # Preserve the actual dark lapel and remove only the old little crossing
    # end-cap. Seat the paired linen rims directly on their supporting meshes.
    cap=asset.objects.get("Linen V fold tip")
    if cap:
        bpy.data.objects.remove(cap,do_unlink=True)
    for name in ("Linen V Underlap","Linen V Overlap"):
        lining=asset.objects[name]
        def lay(p):
            x,y,z=p
            taper=.94+.06*sin(pi*limit((z-1.415)/.13))
            x*=taper
            hits=front_hits(skin_and_coat,x,z)
            if hits:
                target=min(hits)-.0035
                y+=max(-.014,min(.014,target-y))*.83
            if z>1.525:
                x*=.94
                z-=.003
            return x,y,z
        warp(lining,lay)
    if args.retry:
        linen=bpy.data.materials["Crossed linen"]
        for name in ("Linen V Underlap","Linen V Overlap"):
            bpy.data.objects.remove(asset.objects[name],do_unlink=True)
        lining_surfaces=surfaces(("Contoured neck and exposed V chest","Upper robe",
                                  "Crossing wide ink lapel","Under collar edge"))
        for side,label in [(-1,"Underlap"),(1,"Overlap")]:
            vertices=[]
            rings=21
            for j in range(rings):
                t=j/(rings-1)
                z=1.419+.106*t
                center=.003+.047*t**.88
                width=.010+.002*sin(pi*t)
                for u in (0,.5,1):
                    x=side*(center+u*width)-.001
                    hits=front_hits(lining_surfaces,x,z)
                    y=min(hits,default=-.044)-.005
                    vertices.append((x,y,z))
            traced=vertices[:]
            for j in range(rings):
                near=range(max(0,j-2),min(rings,j+3))
                for i in range(3):
                    index=j*3+i
                    x,y,z=traced[index]
                    envelope=min(traced[k*3+i][1]+.0038*abs(k-j) for k in near)
                    vertices[index]=(x,min(y,envelope)-.0014,z)
            faces=[(j*3+i,(j+1)*3+i,(j+1)*3+i+1,j*3+i+1)
                   for j in range(rings-1) for i in range(2)]
            lining=mesh("Seated linen V "+label,vertices,faces,[linen])
            solid=lining.modifiers.new("Fine linen edge","SOLIDIFY")
            solid.thickness=.0015
    for obj in asset.objects:
        if obj.name.startswith(("Waist sash winding","Long sash tail","Short sash tail")):
            is_tail="tail" in obj.name
            def fold(p):
                x,y,z=p
                if is_tail:
                    t=limit((1.050-z)/.24)
                    return x+.005*sin(t*3),y+.008*sin(t*pi)-.007*t,z
                compression=limit((.145-abs(x))/.08)
                shear=.065*x*sin((z-1.10)*63)
                return x,y+.006*sin(30*x+67*z)*compression,z+shear
            warp(obj,fold)
        if obj.name.startswith(("Split robe panel","Layered side vent")):
            def drape(p):
                x,y,z=p
                t=limit((z-.49)/.18)*limit((1.062-z)/.23)
                fall=sin(37*x+22*z)
                # Give the panel diagonal relief without changing hem width.
                volume=t*limit((.224-abs(x))/.075)*.012
                return x,y+fall*volume,z+.004*t*sin(12*x+z*11)
            warp(obj,drape)

def face():
    obj=asset.objects["Angular head"]
    def sculpt(p):
        x,y,z=p
        frontal=limit((-y-.036)/.052)
        tip=exp(-((z-1.617)/.019)**2)*exp(-(x/.024)**2)
        cheek=exp(-((z-1.636)/.026)**2)*exp(-((abs(x)-.042)/.017)**2)
        lower=exp(-((z-1.581)/.019)**2)*exp(-((abs(x)-.022)/.022)**2)
        push=(.012 if args.retry else .009)*tip+.004*cheek-.003*lower
        return x,y+frontal*push,z-.0015*frontal*tip
    warp(obj,sculpt)
    data=obj.data
    normals=[(0,0,0)]*len(data.loops)
    for poly in data.polygons:
        center=obj.matrix_world@poly.center
        strength=.73*limit((center.z-1.552)/.041)*limit((1.689-center.z)/.038) if center.y<.008 else 0
        if strength:
            poly.use_smooth=True
        for i in poly.loop_indices:
            vertex=data.vertices[data.loops[i].vertex_index]
            normals[i]=poly.normal.lerp(vertex.normal,strength).normalized()
    data.normals_split_custom_set(normals)
    paint_face_band(obj)

def paint_face_band(obj):
    # Reuse the atlas layout, constrain color edits to prospective cheek
    # texture tiles. Lips, eyes, eyebrows and clothes remain in their own texels.
    import numpy as np

    node=next(n for n in obj.data.materials[0].node_tree.nodes if n.type=="TEX_IMAGE")
    image=node.image
    w,h=image.size
    pixels=np.empty(w*h*4,dtype=np.float32)
    image.pixels.foreach_get(pixels)
    atlas=pixels.reshape(h,w,4)
    tile=19
    gx,gy=np.meshgrid(np.arange(tile),np.arange(tile))
    u=np.clip((gx.ravel()-2)/(tile-5),0,1)
    v=np.clip((gy.ravel()-2)/(tile-5),0,1)
    length=np.maximum(1,u+v)
    u,v=u/length,v/length
    bary=np.column_stack((1-u-v,u,v))
    uv=obj.data.uv_layers.active
    for poly in obj.data.polygons:
        if len(poly.vertices)!=3:
            continue
        points=np.asarray([obj.matrix_world@obj.data.vertices[i].co for i in poly.vertices])
        x,y,z=(bary@points).T
        cheeks=np.clip((np.abs(x)-.021)/.022,0,1)
        cheeks*=np.clip((.080-np.abs(x))/.019,0,1)
        cheeks*=np.clip((.015-y)/.037,0,1)
        band=np.exp(-((z-1.629)/.017)**2)
        alpha=(cheeks*band*(.80 if args.retry else .67)).reshape(tile,tile,1)
        coord=uv.data[poly.loop_indices[0]].uv
        tx=int(coord.x*w)//tile*tile
        ty=int(coord.y*h)//tile*tile
        area=atlas[ty:ty+tile,tx:tx+tile,:3]
        target=np.array([.645,.457,.351],dtype=np.float32)
        area[:]=area*(1-alpha)+target*alpha
    refined=bpy.data.images.new("Shen Zhao V5 color atlas",w,h,alpha=False)
    refined.pixels.foreach_set(pixels)
    refined.pack()
    node.image=refined

def export():
    bpy.context.view_layer.update()
    graph=bpy.context.evaluated_depsgraph_get()
    total=0
    for obj in asset.objects:
        evaluated=obj.evaluated_get(graph)
        data=evaluated.to_mesh()
        data.calc_loop_triangles()
        total+=len(data.loop_triangles)
        evaluated.to_mesh_clear()
    scene["Asset triangles"]=total
    scene["Asset state"]="Static low-poly V5, neck clothing and face refinement"
    scene.render.filepath="//shen-zhao-lowpoly-v5-render.png"
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination.with_suffix(".blend")))
    temp=bpy.data.collections.new("Temporary export")
    scene.collection.children.link(temp)
    groups={name:[] for name in ("Character","Bell","TalismanPouch")}
    bell=("Left bell","Left hip bronze","Bell clapper","Clapper pin")
    pouch=("Right hip flat","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")
    for obj in asset.objects:
        kind="Bell" if obj.name.startswith(bell) else "TalismanPouch" if obj.name.startswith(pouch) else "Character"
        data=bpy.data.meshes.new_from_object(obj.evaluated_get(graph),depsgraph=graph)
        copied=bpy.data.objects.new(obj.name+" export",data)
        temp.objects.link(copied)
        copied.matrix_world=obj.matrix_world.copy()
        groups[kind].append(copied)
    joined=[]
    for name,objects in groups.items():
        for obj in bpy.context.selected_objects:
            obj.select_set(False)
        for obj in objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active=objects[0]
        bpy.ops.object.join()
        objects[0].name=name
        joined.append(objects[0])
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    for obj in joined:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(args.destination.with_suffix(".glb")),export_format="GLB",
                             use_selection=True,export_animations=False,export_yup=True)
    print("Asset triangles",total)

bpy.context.preferences.filepaths.save_version=0
if args.item=="export":
    export()
else:
    {"N01":neck,"C01":clothing,"F01":face}[args.item]()
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))
