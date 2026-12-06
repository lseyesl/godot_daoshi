"""Cut and refit the neckline and the two full crossed collars."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

parser=argparse.ArgumentParser()
parser.add_argument("stage", choices=("neck","collar","export"))
parser.add_argument("destination",type=Path)
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene=bpy.context.scene
asset=bpy.data.collections["Shen Zhao | low poly"]
body=asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(lo,hi,x):
    t=max(0,min(1,(x-lo)/(hi-lo)))
    return t*t*(3-2*t)


def tree(ob):
    evaluated=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    data=evaluated.data
    data.calc_loop_triangles()
    return BVHTree.FromPolygons([evaluated.matrix_world@v.co for v in data.vertices],
                                [tuple(t.vertices) for t in data.loop_triangles],all_triangles=True)


def clip_polygon(poly, plane, sign):
    output=[]
    for (p,pt),(q,qt) in zip(poly,poly[1:]+poly[:1]):
        s,t=sign*plane(p),sign*plane(q)
        if s>=0:
            output.append((p,pt))
        if (s>0 and t<0) or (s<0 and t>0):
            w=s/(s-t)
            output.append((p.lerp(q,w),pt.lerp(qt,w)))
    return output


def v_opening(ob, point_z, slope, center):
    # Split the UV-bearing garment where the front opening crosses its triangles.
    old=ob.data
    uv=old.uv_layers.active
    old.calc_loop_triangles()
    matrix=ob.matrix_world.copy()
    split_planes=(lambda p:p.z-point_z,
                  lambda p:.009-p.y,
                  lambda p:slope*(p.z-point_z)-(p.x-center),
                  lambda p:slope*(p.z-point_z)+(p.x-center))
    vertices,faces,slots,coords=[],[],[],[]
    index={}
    def vertex(p):
        key=tuple(round(q,6) for q in p)
        if key not in index:
            index[key]=len(vertices)
            vertices.append(p)
        return index[key]
    for tri in old.loop_triangles:
        poly=[(matrix@old.vertices[i].co,uv.data[j].uv.copy())
              for i,j in zip(tri.vertices,tri.loops)]
        # Partition all faces along the same planes, including the kept side.
        pieces=[(poly,True)]
        for plane in split_planes:
            results=[]
            for source,inside in pieces:
                ds=[plane(p) for p,_ in source]
                if min(ds)>=-1e-8:
                    results.append((source,inside))
                elif max(ds)<=1e-8:
                    results.append((source,False))
                else:
                    results.extend((piece,is_inside) for piece,is_inside in
                        ((clip_polygon(source,plane,1),inside),(clip_polygon(source,plane,-1),False))
                        if len(piece)>=3)
            pieces=results
        for piece,inside in pieces:
            if inside:
                continue
            ids={vertex(p):t for p,t in piece}
            if len(ids)<3:
                continue
            faces.append(tuple(ids))
            coords.append(tuple(ids.values()))
            slots.append(old.polygons[tri.polygon_index].material_index)
    fresh=bpy.data.meshes.new(f"{ob.name} • cut neckline")
    fresh.from_pydata(vertices,[],faces)
    for mat in old.materials:
        fresh.materials.append(mat)
    uv=fresh.uv_layers.new(name=uv.name)
    for poly,slot,layers in zip(fresh.polygons,slots,coords):
        poly.material_index=slot
        for j,t in zip(poly.loop_indices,layers):
            uv.data[j].uv=t
    fresh.update()
    ob.data=fresh
    ob.matrix_world.identity()


def neck():
    inverse=body.matrix_world.inverted()
    for vertex in body.data.vertices:
        p=body.matrix_world@vertex.co
        throat=ramp(1.482,1.524,p.z)*(1-ramp(1.542,1.568,p.z))
        center=1-ramp(.045,.078,abs(p.x))
        p.x*=1-.071*throat*center
        p.y+=.004*throat*center*(1-ramp(-.04,-.003,p.y))
        vertex.co=inverse@p
    body.data.update()
    v_opening(asset.objects["Main robe with continuous sleeves"],1.397,.54,.003)
    v_opening(asset.objects["Inner cross-collar tunic"],1.473,.83,.004)
    for ob in list(asset.objects):
        if ob.name.startswith(("Crossed linen insert","Narrow linen line above back","Dark stand collar",
                               "Back collar • fitted","Under collar edge","Crossing wide ink")):
            bpy.data.objects.remove(ob,do_unlink=True)


def matte(name,color):
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=(*color,1)
    mat.use_nodes=True
    bsdf=mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value=(*color,1)
    bsdf.inputs["Roughness"].default_value=.88
    return mat


def ribbon(name, stations, mats, seat=None):
    points=[]
    widths=(0,.26,.52,.77,1)
    rows=[]
    for (a,b),(c,d) in zip(stations,stations[1:]):
        a,b,c,d=map(Vector,(a,b,c,d))
        steps=max(1,math.ceil(max((c-a).length,(d-b).length)/.013))
        rows.extend((a.lerp(c,i/steps),b.lerp(d,i/steps)) for i in range(steps))
    rows.append(tuple(map(Vector,stations[-1])))
    for a,b in rows:
        for t in widths:
            point=a.lerp(b,t)
            points.append(seat(point) if seat else point)
    n=len(widths)
    if name.startswith("Collar outer") and "nape" not in name:
        # Relax depth across neighbouring samples but keep the fitted surface
        # as a one-sided garment collision limit.
        limit=[p.y for p in points]
        for _ in range(8):
            previous=[p.y for p in points]
            for i,p in enumerate(points):
                neighbors=[k for k in (i-n,i+n) if 0<=k<len(points)]
                if i % n:
                    neighbors.append(i-1)
                if i % n < n-1:
                    neighbors.append(i+1)
                average=sum(previous[k] for k in neighbors)/len(neighbors)
                p.y=max(limit[i]-.0042,min(limit[i],.38*previous[i]+.62*average))
    faces=[(r*n+c,r*n+c+1,(r+1)*n+c+1,(r+1)*n+c)
           for r in range(len(rows)-1) for c in range(n-1)]
    data=bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    ob=bpy.data.objects.new(name,data)
    asset.objects.link(ob)
    for m in mats:
        data.materials.append(m)
    for face in data.polygons:
        face.material_index=int(face.index%(n-1)==n-2)
        if name.startswith("Collar outer") and "nape" not in name:
            face.use_smooth=True
    mod=ob.modifiers.new("Cloth thickness","SOLIDIFY")
    mod.thickness=.0014
    return ob


def collar():
    outer=asset.objects["Main robe with continuous sleeves"]
    tunic=asset.objects["Inner cross-collar tunic"]
    shell=tree(outer)
    lining=tree(tunic)
    skin=tree(body)
    pale=(matte("Inner linen • warm grey",(.307,.253,.180)),
          matte("Inner linen • worn binding",(.371,.317,.232)))
    pale_under=(matte("Inner linen • underlap shadow",(.263,.214,.151)),pale[0])
    slate=(matte("Outer lapel • ink slate",(.040,.043,.055)),
           matte("Outer lapel • muted seam edge",(.045,.047,.060)))
    shadow=(matte("Outer lapel • underlap",(.032,.035,.045)),slate[0])

    def seat_front(surfaces, thickness):
        def seat(point):
            coords=(point.x,-.32,point.z)
            for surface in surfaces:
                hit=surface.ray_cast(coords,(0,1,0),.36)[0]
                if hit is not None and hit.y<.022:
                    point.y=min(point.y,hit.y-thickness)
            return point
        return seat

    def seat_back(point):
        x,y,z=point
        for surface in (skin,shell,lining):
            hit=surface.ray_cast((x,.32,z),(0,-1,0),.33)[0]
            if hit is not None and hit.y>.012:
                y=max(y,hit.y+.0028)
        return (x,y,z)

    def front(profile,side):
        return [((side*inside,y,z),(side*outside,y+drift,z))
                for z,inside,outside,y,drift in profile]

    # Seat each opening around the neck and cross at the actual chest.
    linen_path=[
        (1.532,.044,.053,-.014,.006),(1.516,.033,.051,-.025,.007),
        (1.493,.019,.041,-.033,.002),(1.474,.003,.036,-.041,-.008),
        (1.454,-.013,.025,-.058,-.008),(1.436,-.018,.016,-.069,-.005),
        (1.417,-.007,.010,-.082,-.003),(1.400,-.002,.004,-.095,0)]
    inner_l=front(linen_path,1)
    inner_r=front(linen_path,-1)
    # The neckline's rear half has separate inner (linen) and outer bindings.
    def back(is_inner,first,last):
        count=13
        arc=[]
        for i in range(1,count-1):
            t=i/(count-1)
            theta=math.pi*t
            cap=.014 if is_inner else .014
            pin=.042 if is_inner else .053
            pout=.054 if is_inner else .078
            zi=(1.548 if is_inner else 1.539)-.006*abs(math.cos(theta))
            zo=(1.532 if is_inner else 1.490)+.012*abs(math.cos(theta))
            arc.append(((.003+pin*math.cos(theta),cap+pin*math.sin(theta),zi),
                        (.003+pout*math.cos(theta),cap+pout*math.sin(theta),zo)))
        return [first]+arc+[last]

    under=ribbon("Collar linen right • underfold",inner_r,pale_under,seat_front((lining,skin),.0035))
    bpy.context.view_layer.update()
    upper=ribbon("Collar linen left • overfold",inner_l[::-1],pale,seat_front((lining,skin,tree(under)),.0035))
    ribbon("Collar linen left • nape",back(True,inner_l[0],inner_r[0]),pale,seat_back)
    bpy.context.view_layer.update()
    linen_layers=(tree(under),tree(upper))

    left_curve=[
        (1.527,.050,.069,-.012,.016),(1.505,.047,.082,-.025,.019),
        (1.477,.045,.093,-.045,.020),(1.447,.036,.088,-.067,.011),
        (1.414,.015,.075,-.085,.006),(1.378,-.016,.052,-.104,.001),
        (1.337,-.044,.026,-.111,0),(1.293,-.078,-.005,-.118,0),
        (1.247,-.109,-.043,-.120,0),(1.199,-.129,-.070,-.119,0),
        (1.169,-.120,-.079,-.118,0)]
    right_curve=[
        (1.527,.050,.068,-.012,.015),(1.504,.049,.077,-.024,.019),
        (1.477,.045,.077,-.044,.013),(1.443,.030,.066,-.066,.007),
        (1.413,.009,.051,-.077,.006),(1.380,-.018,.028,-.092,.003),
        (1.346,-.040,.006,-.102,.001)]
    ol=front(left_curve,1)
    other=front(right_curve,-1)
    other_obj=ribbon("Collar outer right • lower lapel",other,shadow,seat_front((shell,lining,*linen_layers),.004))
    bpy.context.view_layer.update()
    ribbon("Collar outer left • top lapel",ol[::-1],slate,
           seat_front((shell,lining,*linen_layers,tree(other_obj)),.0045))
    ribbon("Collar outer left • nape",back(False,ol[0],other[0]),slate,seat_back)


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
    scene["Asset state"]="Static Low Poly V11 • fitted two-layer crossed neckline"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v11-render.png"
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
    {"neck":neck,"collar":collar}[args.stage]()
    save()
