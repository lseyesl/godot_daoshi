"""Apply one reviewed repair at a time to independent Shen Zhao snapshots."""
from math import cos, pi, sin
from pathlib import Path
import argparse
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

options = argparse.ArgumentParser()
options.add_argument("item", choices=("R01", "R02", "R03", "R04", "export"))
options.add_argument("destination", type=Path)
options.add_argument("--retry", action="store_true")
options.add_argument("--finish-contact", action="store_true")
args = options.parse_args(sys.argv[sys.argv.index("--") + 1:])
scene = bpy.context.scene
asset = bpy.data.collections["Shen Zhao | low poly"]

def mesh(name, vertices, faces, materials):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    for material in materials:
        data.materials.append(material)
    obj = bpy.data.objects.new(name, data)
    asset.objects.link(obj)
    return obj

def remove_named(prefixes):
    for obj in tuple(asset.objects):
        if obj.name.startswith(prefixes):
            bpy.data.objects.remove(obj, do_unlink=True)

def warp(obj, transform):
    world = obj.matrix_world.copy()
    inv = world.inverted()
    for v in obj.data.vertices:
        v.co = inv @ Vector(transform(world @ v.co))
    obj.data.update()

def bvh(obj):
    bpy.context.view_layer.update()
    tree = BVHTree.FromObject(obj, bpy.context.evaluated_depsgraph_get())
    world = obj.matrix_world.copy()
    return tree, world, world.inverted()

def ray(surface, origin, direction):
    tree, world, inverse = surface
    pos, normal, _, _ = tree.ray_cast(inverse @ Vector(origin), inverse.to_3x3() @ Vector(direction))
    return world @ pos if pos is not None else None

def hit_front(surfaces, x, z):
    hits = [ray(surface, (x,-.4,z),(0,1,0)) for surface in surfaces]
    return min((p.y for p in hits if p is not None), default=-.038)

def clip(x):
    return max(0,min(1,x))

def thickness(obj, amount):
    solid = obj.modifiers.new("Fabric thickness","SOLIDIFY")
    solid.thickness = amount

def slat(name, centers, material, depth):
    obj = mesh(name, [v for pair in centers for v in pair],
               [(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(centers)-1)],
               [material])
    thickness(obj, depth)
    return obj

def collar():
    coat = asset.objects["Upper robe"]
    neck = asset.objects["Neck"]
    skin_light = bpy.data.materials["Skin • warm ochre"]
    skin_shadow = bpy.data.materials["Skin • warm shadow"]
    linen = bpy.data.materials["Crossed linen"]
    remove_named(("Cream linen underlap","Cream linen overlap"))
    surfaces = [bvh(coat), bvh(neck)]
    rows = [(1.546,-.004,.041),(1.521,-.002,.044),(1.492,-.001,.035),
            (1.464,.000,.025),(1.438,.000,.014),(1.417,.002,.004)]
    verts=[]
    for z,x,width in rows:
        for sign in [-1,0,1]:
            px=x+width*sign
            y=hit_front(surfaces,px,z)-.0036
            if sign==0:
                y-=.003
            verts.append((px,y,z))
    faces=[(3*i+j,3*(i+1)+j,3*(i+1)+j+1,3*i+j+1)
           for i in range(len(rows)-1) for j in range(2)]
    exposed=mesh("Exposed neck and V chest",verts,faces,[skin_light,skin_shadow])
    for poly in exposed.data.polygons:
        poly.material_index=int(poly.index in (1,2))
    inside = bvh(exposed)
    for side,label in [(-1,"Underlap"),(1,"Overlap")]:
        pairs=[]
        for i,(z,x,width) in enumerate(rows):
            edge=x+side*width
            outer=edge+side*(.013+.004*sin(i*.6))
            z_out=z+.006
            inside_y=hit_front(surfaces+[inside],edge,z)-.0026
            outside_y=hit_front(surfaces,outer,z_out)-.0040
            pairs.append(((edge,inside_y,z),(outer,outside_y,z_out)))
        slat("Linen V "+label,pairs,linen,.0022)
    # A small overlap closes the linen tip without projecting past the lapel.
    edge_y=hit_front(surfaces,.002,1.421)-.006
    mesh("Linen V fold tip",[(-.012,edge_y,1.427),(.009,edge_y,1.431),
          (.010,edge_y,1.415),(.002,edge_y,1.408) ],[(0,1,2,3)],[linen])
    rear=asset.objects["Narrow linen line above back collar"]
    def rearseat(p):
        x,y,z=p
        amount=clip((y-.028)/.04)
        return x*.985,y-.004*amount,z-.002*amount
    warp(rear,rearseat)

def collar_retry():
    # Use the existing reviewed collar. In the lower V, push the inset to the
    # exterior of the lapel boundary so the skin band remains continuous.
    layers=[bvh(asset.objects[n]) for n in ("Upper robe","Neck","Crossing wide ink lapel","Under collar edge")]
    for name in ("Exposed neck and V chest","Linen V Overlap","Linen V Underlap","Linen V fold tip"):
        obj=asset.objects[name]
        def outside(p):
            x,y,z=p
            if z<1.540:
                inset=.0055 if name.startswith("Linen") else .0025
                boundary=hit_front(layers,x,z)-inset
                y=min(y,boundary) if z<1.512 else boundary
            if name=="Exposed neck and V chest":
                y-=.0085*clip((z-1.483)/.044)
            if name.startswith("Linen") and z>1.523:
                x*=.96
            return x,y,z
        warp(obj,outside)

def patch():
    obj=asset.objects["Patched right shoulder"]
    supports=[bvh(asset.objects[name]) for name in ("Upper robe","Angular robe sleeve R")]
    if args.retry:
        import bmesh
        bm=bmesh.new()
        bm.from_mesh(obj.data)
        upper=[edge for edge in bm.edges if all(v.co.z>1.369 for v in edge.verts)]
        bmesh.ops.subdivide_edges(bm,edges=upper,cuts=1,use_grid_fill=True)
        bm.to_mesh(obj.data)
        bm.free()
        obj.data.update()
    def seam(p):
        x,y,z=p
        amount=clip((z-1.398)/.063)
        if amount:
            forward=y<.014
            hits=[ray(support,(x,(-.35 if forward else .35),z),(0,(1 if forward else -1),0))
                  for support in supports]
            hit=min((p for p in hits if p is not None),key=lambda p:p.y if forward else -p.y,default=None)
            if hit is not None and abs(hit.y-y)<.050:
                target=hit.y+(-.004 if y<.014 else .004)
                y+=amount*.65*(target-y)
                if args.retry and z>1.386:
                    y=min(y,hit.y-.005) if y<.014 else max(y,hit.y+.006)
            if args.retry:
                y+=(-1 if y<.016 else 1)*.009*amount
                z+=.003*amount
        if z<1.304:
            z+=.010*sin((x+.21)*43)*clip((1.304-z)/.045)
        return x,y,z
    warp(obj,seam)
    gold=next((m for m in bpy.data.materials if m.name.startswith("Ochre stitches")),None)
    if gold is None:
        gold=bpy.data.materials.new("Ochre stitches")
        gold.diffuse_color=(.50,.24,.07,1)
    gold.use_nodes=True
    gold.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(.46,.19,.033,1)
    remove_named(("Raised ochre patch stitch","Patch stitch"))
    surface=bvh(obj)
    for sign in (-1,1):
        for i,z in enumerate((1.404,1.373,1.341,1.310),1):
            points=[ray(surface,(x,sign*.32,z),(0,-sign,0)) for x in (-.086-n*.004 for n in range(49))]
            hits=[p for p in points if p is not None]
            if len(hits)<6:
                print("Stitch location unavailable",sign,i)
                continue
            a,b=hits[2],hits[6 if len(hits)>6 else -1]
            a=a+Vector((.001,sign*.004,.003))
            b=b+Vector((0,sign*.005,-.006))
            depth=Vector((0,sign*.0031,0))
            width=Vector((.002,0,.0034))
            mesh(f"Patch stitch {'front' if sign<0 else 'rear'} {i}",
                 [a+width,a+depth,a-width,a-depth,b+width,b+depth,b-width,b-depth],
                 [(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(3,2,1,0),(4,5,6,7)],[gold])

def finish_contact():
    # Shoulder cut-out traced in the oblique ID render. Place the added
    # cloth on evaluated sleeve/coat surfaces using the same orthographic rays.
    sources=[bvh(asset.objects[name]) for name in
             ("Angular robe sleeve R","Upper robe","Patched right shoulder")]
    target=Vector((-.13,0,1.37))
    axis=Vector((-2.7,-4,1.05))
    rotation=(-axis).to_track_quat("-Z","Y")
    dx=rotation@Vector((1,0,0))
    dy=rotation@Vector((0,1,0))
    direction=-axis.normalized()
    anchors=[(163,141),(173,130),(192,125),(208,130),(224,137),(238,146),
             (216,151),(181,152),(198,140)]
    points=[]
    for x,y in anchors:
        origin=target+axis+.45/420*((x-209.5)*dx+(209.5-y)*dy)
        candidates=[ray(surface,origin,direction) for surface in sources]
        point=min((p for p in candidates if p is not None),key=lambda p:(origin-p).length,default=None)
        if point is None:
            raise RuntimeError(f"Shoulder projection unavailable at {(x,y)}")
        points.append(point-direction*.0025)
    tint=bpy.data.materials.new("Shoulder facing • ochre cloth")
    tint.use_nodes=True
    shader=tint.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value=(.207,.111,.054,1)
    shader.inputs["Roughness"].default_value=.87
    tint.diffuse_color=(.207,.111,.054,1)
    piece=mesh("Patched shoulder facing",points,
               [(i,(i+1)%8,8) for i in range(8)],[tint])
    thickness(piece,.0013)


def face():
    obj=asset.objects["Angular head"]
    # Keep hard turns along the jaw and skull silhouette. Blend only the
    # anterior cheek normals where horizontal ring bands cut across planes.
    data=obj.data
    normals=[]
    world=obj.matrix_world.copy()
    for poly in data.polygons:
        center=world@poly.center
        alpha=(.68 if args.retry else .44)*clip((center.z-1.558)/.058)*clip((1.674-center.z)/.035) if center.y<.007 else 0
        if alpha:
            poly.use_smooth=True
        for i in poly.loop_indices:
            v=data.vertices[data.loops[i].vertex_index]
            n=poly.normal.lerp(v.normal,alpha).normalized()
            normals.append((i,n))
    by_index=[(0,0,0)]*len(data.loops)
    for i,n in normals:
        by_index[i]=n
    data.normals_split_custom_set(by_index)
    for side,label in [(-1,"R"),(1,"L")]:
        sideburn=asset.objects["Fine angular sideburn "+label]
        def taper(p):
            x,y,z=p
            lower=clip((1.655-z)/.07)
            return x-side*.006*lower,y+.003*lower,z+.014*lower
        warp(sideburn,taper)
        ear=asset.objects["Angular ear "+label]
        def ear_fit(p):
            x,y,z=p
            return x-side*.0035*clip((abs(x)-.053)/.030),y+.002,z
        warp(ear,ear_fit)
    beard=asset.objects["Tapered pointed beard"]
    def beard_fit(p):
        x,y,z=p
        t=clip((1.57-z)/.06)
        return x*(1-.16*t),y+.005+(.003*t),z+.003*t
    warp(beard,beard_fit)
    if args.retry:
        cheek_color(obj)

def cheek_color(obj):
    """Feather the existing face atlas only around the earward cheek seam."""
    import numpy as np

    material=obj.data.materials[0]
    sampler=next(n for n in material.node_tree.nodes if n.type=="TEX_IMAGE")
    previous=sampler.image
    w,h=previous.size
    pixels=np.empty(w*h*4,dtype=np.float32)
    previous.pixels.foreach_get(pixels)
    atlas=pixels.reshape(h,w,4)
    uv=obj.data.uv_layers.active
    tile=19
    grid_x,grid_y=np.meshgrid(np.arange(tile),np.arange(tile))
    u=np.clip((grid_x.ravel()-2)/(tile-5),0,1)
    v=np.clip((grid_y.ravel()-2)/(tile-5),0,1)
    scale=np.maximum(1,u+v)
    u,v=u/scale,v/scale
    bary=np.column_stack((1-u-v,u,v))
    tone=np.array([.635,.442,.340])
    for poly in obj.data.polygons:
        if len(poly.vertices)!=3:
            continue
        verts=np.asarray([obj.matrix_world@obj.data.vertices[i].co for i in poly.vertices])
        x,y,z=(bary@verts).T
        band=np.clip(1-np.abs(z-1.624)/.025,0,1)
        near_cheek=np.clip((np.abs(x)-.024)/.021,0,1)*np.clip((.081-np.abs(x))/.014,0,1)
        keep_front=np.clip((.014-y)/.042,0,1)
        mix=(band*near_cheek*keep_front*.77).reshape(tile,tile,1)
        coords=uv.data[poly.loop_indices[0]].uv
        i=int(coords.x*w)//tile*tile
        j=int(coords.y*h)//tile*tile
        chart=atlas[j:j+tile,i:i+tile,:3]
        chart[:]=chart*(1-mix)+tone*mix
    current=bpy.data.images.new("Shen Zhao • V4 painted atlas",w,h,alpha=False)
    current.pixels.foreach_set(pixels)
    current.pack()
    sampler.image=current


def hands():
    for side,label in [(-1,"R"),(1,"L")]:
        palm=asset.objects["Arm and palm "+label]
        cloud=[palm.matrix_world@v.co for v in palm.data.vertices]
        # Palm base is the lowest contour ring. Translate finger roots
        # toward its edge, and preserve the curvature and span of the tips.
        z_base=min(p.z for p in cloud)
        low=[p for p in cloud if p.z<z_base+.006]
        centroid=sum(low,Vector())/len(low)
        if args.retry:
            def palm_edge(p):
                x,y,z=p
                t=clip((z_base+.022-z)/.022)
                centerline=clip(1-abs(x-centroid.x)/.035)
                return (centroid.x+(x-centroid.x)*(1-.12*t),
                        centroid.y+(y-centroid.y)*(1-.16*t),
                        z+.004*t*(1-centerline)-.004*t*centerline)
            warp(palm,palm_edge)
        for i in range(1,5):
            finger=asset.objects[f"Finger {label}{i}"]
            coordinates=[finger.matrix_world@v.co for v in finger.data.vertices]
            max_z=max(v.z for v in coordinates)
            min_z=min(v.z for v in coordinates)
            tops=[v for v in coordinates if v.z>max_z-.015]
            root=sum(tops,Vector())/len(tops)
            delta_y=(centroid.y-root.y)*.66
            delta_x=(centroid.x-root.x)*.32
            def seat(p):
                x,y,z=p
                weight=clip((z-min_z)/(max_z-min_z))
                curl=(1-weight)**2*(.003+.002*i) if args.retry else 0
                return x+delta_x*weight-side*curl,y+delta_y*weight-.003*curl/.010,z+.006*weight
            warp(finger,seat)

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
    scene["Asset state"]="Static low-poly V4, reviewed component repair"
    scene.render.filepath="//shen-zhao-lowpoly-v4-render.png"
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
    edit={"R01":collar_retry if args.retry else collar,"R02":finish_contact if args.finish_contact else patch,"R03":face,"R04":hands}
    edit[args.item]()
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))
