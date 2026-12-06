"""Remodel the sleeve roots and replace the visible hair on the fitted Shen Zhao asset."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

parser = argparse.ArgumentParser()
parser.add_argument("stage", choices=("shoulder", "hair", "export"))
parser.add_argument("destination", type=Path)
parser.add_argument("--robe-source", type=Path)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
scene = bpy.context.scene
asset = bpy.data.collections["Shen Zhao | low poly"]
body = asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(lo, hi, value):
    t=max(0,min(1,(value-lo)/(hi-lo)))
    return t*t*(3-2*t)


def save():
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))


def shoulder():
    """Refit the upper sleeve ring before applying the inset repair panel."""
    objects=("Main robe with continuous sleeves",)
    with bpy.data.libraries.load(str(args.robe_source), link=False) as (_, target):
        target.objects=list(objects)
    garment,=target.objects
    assert len(garment.data.vertices)==242
    bpy.data.objects.remove(asset.objects[objects[0]],do_unlink=True)
    asset.objects.link(garment)
    garment.name=objects[0]
    vertices=garment.data.vertices
    for side, upper, mids in ((-1,range(132,142),range(122,132)),
                              (1,range(212,222),range(202,212))):
        # The original ring rises on its inner side. Fit a cross-section whose
        # outer edge rises from the deltoid and inner edge falls into the axilla.
        center_x = .198 if side<0 else .190
        for i in upper:
            p=vertices[i].co
            old_out=abs(p.x)
            x=center_x+(old_out-.151)*.79
            z=1.314+(x-center_x)*.60 + .006*ramp(.0,.074,p.y)
            y=.020+(p.y-.020)*.93
            clearance=.166 if side<0 else .157
            p.x,p.y,p.z=side*max(clearance,x),y,z
        for i in mids:
            p=vertices[i].co
            # Blend toward the adjacent unmodified lower sleeve section.
            influence=ramp(.147,.238,abs(p.x))
            clearance=.169 if side<0 else .162
            p.x=side*max(clearance,abs(p.x)+.008*influence)
            p.z+=.007*(1-influence)

    for index, dx, dy, dz in (
        (55,.004,-.001,-.015),(56,.007,.003,-.012),
        (66,-.003,-.005,.004),(67,-.007,0,.004),(68,-.004,.003,.004),
        (50,-.004,.003,-.008),(51,-.003,-.003,-.010),
        (60,-.005,.002,-.014),(61,-.008,.001,-.013),(62,-.006,-.002,-.012),
    ):
        vertices[index].co += Vector((dx,dy,dz))
    garment.data.update()
    relax_armholes(garment)
    fit_underarm_lining()
    garment["Shoulder fit"]="Reoriented deltoid cross-sections and eased front/back sleeve folds."



def fit_underarm_lining():
    lining=asset.objects["Inner cross-collar tunic"]
    matrix=lining.matrix_world.copy()
    inverse=matrix.inverted()
    for vertex in lining.data.vertices:
        point=matrix@vertex.co
        side=ramp(.071,.132,abs(point.x))
        lower_band=ramp(1.134,1.205,point.z)*(1-ramp(1.33,1.431,point.z))
        point.x += math.copysign(.025*side*lower_band,point.x)
        point.y += .020*side*lower_band*ramp(.015,.054,point.y)
        point.y -= .010*side*lower_band*(1-ramp(-.038,.005,point.y))
        vertex.co=inverse@point
    lining.data.update()


def connect_rings(points, inner, outer):
    # Find a short, regular strip without assuming equal angular spacing.
    from functools import lru_cache
    best = None
    for order in (outer, tuple(reversed(outer))):
        for offset in range(len(order)):
            ring = order[offset:] + order[:offset]
            m,n=len(inner),len(ring)

            @lru_cache(None)
            def path(i,j):
                if (i,j)==(m,n):
                    return (0.0,())
                a,b=inner[i%m],ring[j%n]
                moves=[]
                if i<m:
                    r=inner[(i+1)%m]
                    moves.append((i+1,j,(a,r,b),r,b))
                if j<n:
                    r=ring[(j+1)%n]
                    moves.append((i,j+1,(a,r,b),a,r))
                options=[]
                for ni,nj,face,u,v in moves:
                    edge=points[u]-points[v]
                    area=((points[face[1]]-points[face[0]]).cross(points[face[2]]-points[face[0]])).length
                    cost,tail=path(ni,nj)
                    # Penalize narrow, long triangles and avoid pinching at the seam.
                    rating=cost+edge.length_squared*(1+min(.65,.00008/max(area,.000004)))
                    options.append((rating,(face,)+tail))
                return min(options,key=lambda option:option[0])

            candidate=path(0,0)
            if best is None or candidate[0]<best[0]:
                best=candidate
    return best[1]


def relax_armholes(garment):
    old=garment.data
    points=[v.co.copy() for v in old.vertices]
    uv=old.uv_layers.active
    copies=[]
    for p in old.polygons:
        ids=tuple(p.vertices)
        if any(i<82 for i in ids) and any(i>120 for i in ids):
            continue
        copies.append((ids,{i:uv.data[j].uv.copy() for i,j in zip(ids,p.loop_indices)}))
    old.calc_loop_triangles()
    tree=BVHTree.FromPolygons(points,[tuple(t.vertices) for t in old.loop_triangles],all_triangles=True)
    for inner,outer in (((44,45,46,56,68,67,66,55),tuple(range(132,142))),
                        ((38,39,40,51,62,61,60,50),tuple(range(212,222)))):
        for face in connect_rings(points,inner,outer):
            center=sum((points[i] for i in face),Vector())/3
            _,_,hit,_=tree.find_nearest(center)
            source=old.polygons[old.loop_triangles[hit].polygon_index]
            paint=sum((uv.data[i].uv for i in source.loop_indices),Vector((0,0)))/len(source.loop_indices)
            copies.append((face,dict.fromkeys(face,paint)))

    data=bpy.data.meshes.new("Upper robe with realigned sleeve-root panels")
    data.from_pydata(points,[],[f for f,coords in copies])
    data.materials.append(old.materials[0])
    new_uv=data.uv_layers.new(name=uv.name)
    for p,(_,coords) in zip(data.polygons,copies):
        for i,j in zip(p.vertices,p.loop_indices):
            new_uv.data[j].uv=coords[i]
    import bmesh
    bm=bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(data)
    bm.free()
    data.update()
    garment.data=data


def matte(name, color, roughness=.83):
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=(*color,1)
    mat.use_nodes=True
    bsdf=mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value=(*color,1)
    bsdf.inputs["Roughness"].default_value=roughness
    return mat


def mesh(name, points, faces, materials):
    data=bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    ob=bpy.data.objects.new(name,data)
    asset.objects.link(ob)
    for m in materials:
        data.materials.append(m)
    return ob


def evaluated_head():
    obj=body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    data=obj.data
    data.calc_loop_triangles()
    return BVHTree.FromPolygons([obj.matrix_world@v.co for v in data.vertices],
                               [tuple(t.vertices) for t in data.loop_triangles],all_triangles=True)


def hair():
    for ob in list(asset.objects):
        if ob.name.startswith(("Temple hair","Low charcoal bun","Cloth tie behind bun","Fine angular sideburn")):
            bpy.data.objects.remove(ob,do_unlink=True)
    scalp=evaluated_head()
    mats=[matte("Hair • "+str(i+1),c) for i,c in enumerate(
        ((.026,.019,.014),(.035,.025,.018),(.045,.033,.022),(.020,.014,.011),(.055,.038,.026)))]
    hair_cap(scalp,mats)
    gathered_bun(mats)
    for label,side in (("R",-1),("L",1)):
        side_lock(label,side,mats)


def hair_cap(scalp,mats):
    # Temple rises over the ear; the back comes down to the gathered nape.
    edges=((0,1.689),(30,1.687),(52,1.674),(68,1.652),(83,1.658),
           (100,1.642),(116,1.621),(132,1.606),(153,1.597),(180,1.592))
    def edge_height(degrees):
        for (a,za),(b,zb) in zip(edges,edges[1:]):
            if degrees<=b:
                return za+(zb-za)*(degrees-a)/(b-a)
        return edges[-1][1]
    count=32
    rows=(0,.19,.43,.69,.86)
    points=[]
    for row,t in enumerate(rows):
        for i in range(count):
            source_angle=math.tau*i/count
            around=abs(math.degrees(math.atan2(math.sin(source_angle),math.cos(source_angle))))
            back=ramp(82,140,around)
            # Longer strips at the back point toward the knot. The short
            # temple sections retain clearance for the ears.
            angle=source_angle+math.sin(source_angle)*(.16+.13*back)*(1-t)
            jitter=(.041*math.sin(3*source_angle+.7*row)+.028*math.cos(5*source_angle)) * back
            progress=max(0,t+jitter*(1 if row else .24))
            z=edge_height(around)+(1.730-edge_height(around))*progress
            radial=Vector((math.sin(angle),-math.cos(angle),0))
            center=Vector((0,.004,z))
            p,_,_,_=scalp.ray_cast(center+radial*.29,-radial)
            if p is None:
                raise RuntimeError(f"Scalp not found at {around:.1f} degrees and z={z:.3f}")
            lift=.0036+.0048*math.sin(math.pi*t)
            lift+=back*(.0027+.0015*math.sin(11*source_angle+.65*row))
            points.append(p+radial*lift)
    faces=[]
    slots=[]
    for row in range(len(rows)-1):
        for i in range(count):
            a=row*count+i
            b=row*count+(i+1)%count
            tone=(0,1,1,0,3,0,1,2,1,0,3)[i%11]
            if row<3 and i%2==0:
                faces.extend(((a,b,b+count),(a,b+count,a+count)))
                slots.extend((tone, (tone+1)%3 if i%5==0 else tone))
            else:
                faces.append((a,b,b+count,a+count))
                slots.append(tone)
    faces.append(tuple(range((len(rows)-1)*count,len(rows)*count)))
    slots.append(3)
    ob=mesh("Hair cap • temple to nape",points,faces,mats)
    for f,slot in zip(ob.data.polygons,slots):
        f.material_index=slot


def gathered_bun(mats):
    # Compact polygonal bun growing from the same exposed rear hair underneath.
    sections=((.056,1.620,.024,.025),(.077,1.612,.030,.029),
              (.094,1.608,.035,.031),(.113,1.607,.027,.024),(.121,1.611,.012,.014))
    count=12
    points=[]
    for j,(y,z,rx,rz) in enumerate(sections):
        for i in range(count):
            angle=math.tau*(i+.3*j)/count
            ripple=1+.06*math.sin(3*angle+.5*j)
            points.append((-.002+rx*math.cos(angle)*ripple,y,z+rz*math.sin(angle)*ripple))
    faces=[tuple(range(count-1,-1,-1))]
    for row in range(len(sections)-1):
        for i in range(count):
            a=row*count+i
            b=row*count+(i+1)%count
            faces.extend(((a,b,b+count),(a,b+count,a+count)))
    faces.append(tuple(range(len(points)-count,len(points))))
    ob=mesh("Gathered low bun",points,[tuple(reversed(f)) for f in faces],mats)
    for face in ob.data.polygons:
        face.material_index=(1,0,0,2,3,0,1,0,2)[(face.index*7)%9]


def side_lock(label, side,mats):
    stations=((.061,-.020,1.674,.0100,.0065),(.065,-.028,1.655,.0075,.0058),
              (.062,-.036,1.628,.0050,.0043),(.063,-.036,1.608,.0034,.0028),
              (.069,-.031,1.590,.0005,.0006))
    points=[]
    for x,y,z,rx,ry in stations:
        for i in range(6):
            angle=math.tau*i/6
            points.append((side*(x+rx*math.cos(angle)),y+ry*math.sin(angle),z))
    faces=[tuple(reversed(range(6)))]
    for row in range(len(stations)-1):
        for i in range(6):
            a=row*6+i
            b=row*6+(i+1)%6
            faces.append((a,b,b+6,a+6))
    faces.append(tuple(range(len(points)-6,len(points))))
    if side>0:
        faces=[tuple(reversed(face)) for face in faces]
    ob=mesh("Tapered side lock "+label,points,faces,mats)
    for face in ob.data.polygons:
        face.material_index=(1,2,1,0,3,0)[face.index%6]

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
    scene["Asset state"]="Static Low Poly V9 • sleeve-root topology and low gathered hair"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v9-render.png"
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
    {"shoulder":shoulder,"hair":hair}[args.stage]()
    save()
