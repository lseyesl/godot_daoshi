"""Refit headwear, earside hair and facial planes on the registered Shen Zhao asset."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

parser=argparse.ArgumentParser()
parser.add_argument("stage", choices=("hat","hair","planes","nose","eyes","export"))
parser.add_argument("destination",type=Path)
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene=bpy.context.scene
asset=bpy.data.collections["Shen Zhao | low poly"]
body=asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(low,high,v):
    t=max(0,min(1,(v-low)/(high-low)))
    return t*t*(3-2*t)


def band(center,width,v):
    return 1-ramp(0,width,abs(v-center))


def material(name,rgb):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    bsdf=m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value=(*rgb,1)
    bsdf.inputs["Roughness"].default_value=.9
    bsdf.inputs["Specular IOR Level"].default_value=.12
    return m


def build(name,points,faces,palette,slots):
    data=bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    ob=bpy.data.objects.new(name,data)
    asset.objects.link(ob)
    for mat in palette:
        data.materials.append(mat)
    for p,i in zip(data.polygons,slots):
        p.material_index=i
    return ob


def move(ob,warp):
    matrix=ob.matrix_world.copy()
    inv=matrix.inverted()
    for v in ob.data.vertices:
        v.co=inv@Vector(warp(*(matrix@v.co)))
    ob.data.update()


def save():
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))


def crown():
    for ob in list(asset.objects):
        if ob.name.startswith(("Folded navy headcloth","Navy headcloth")):
            bpy.data.objects.remove(ob,do_unlink=True)
    ink=tuple(material("Head wrap • indigo facet "+str(i),c) for i,c in enumerate(
        ((.025,.029,.049),(.017,.020,.038),(.028,.031,.054),(.035,.037,.057),(.012,.014,.025))))
    brim=[
        (.001,-.101,1.696),(.046,-.095,1.692),(.077,-.059,1.676),
        (.080,.001,1.655),(.059,.076,1.648),(.002,.100,1.650),
        (-.056,.079,1.650),(-.082,.006,1.661),(-.077,-.049,1.681),(-.047,-.093,1.691)]
    mid=[
        (.002,-.113,1.714),(.058,-.101,1.713),(.081,-.057,1.707),
        (.089,.004,1.698),(.066,.083,1.687),(.001,.104,1.685),
        (-.069,.090,1.689),(-.088,.015,1.700),(-.085,-.046,1.708),(-.060,-.097,1.713)]
    top=[
        (-.011,-.079,1.747),(.049,-.082,1.737),(.107,-.043,1.748),
        (.096,.012,1.750),(.047,.063,1.771),(-.019,.052,1.784),
        (-.064,.060,1.769),(-.106,.028,1.747),(-.093,-.046,1.743),(-.050,-.077,1.743)]
    points=brim+mid+top+[(-.012,-.004,1.756)]
    faces=[]
    slots=[]
    count=len(brim)
    for section in range(2):
        for i in range(count):
            j=(i+1)%count
            a=section*count+i
            b=section*count+j
            faces.extend(((a,b,b+count),(a,b+count,a+count)))
            slots.extend(((section+i)%3,(2+2*i+section)%4))
    for i in range(count):
        faces.append((20+i,20+(i+1)%count,30))
        slots.append((i+1)%4)
    faces.append(tuple(reversed(range(10))))
    slots.append(4)
    build("Folded navy headcloth • rebuilt crown",points,faces,ink,slots)

    # The crown folds to a point at the nape in the side and rear views.
    flap=[top[4],top[5],top[6],(.050,.099,1.715),(-.019,.106,1.722),
          (-.074,.097,1.711),(-.047,.120,1.687),(.038,.108,1.699)]
    for sign,label in ((-1,"R"),(1,"L")):
        # The tucked fabric turns underneath at the outer corners.
        corner=[(sign*.097,-.036,1.739),(sign*.091,.001,1.731),
                (sign*.092,-.006,1.718),(sign*.089,-.037,1.724),
                (sign*.105,-.019,1.729)]
        folds=[(0,1,4),(0,4,3),(3,4,2),(2,4,1)]
        if sign<0:
            folds=[tuple(reversed(face)) for face in folds]
        build(f"Navy headcloth • tucked corner {label}",corner,folds,ink,[1,0,1,1])

    panel=build("Navy headcloth • descending rear fold",flap,
        [(0,3,4),(0,4,1),(1,4,5),(1,5,2),(3,7,4),(4,7,6),(4,6,5)],
        ink,[0,0,1,1,0,1,2])
    hem=panel.modifiers.new("Turned rear cloth edge","SOLIDIFY")
    hem.thickness=.0024


def tree(ob):
    e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh=e.data
    mesh.calc_loop_triangles()
    return BVHTree.FromPolygons([e.matrix_world@v.co for v in mesh.vertices],
                                [tuple(t.vertices) for t in mesh.loop_triangles],all_triangles=True)


def hair():
    cap=next(o for o in asset.objects if o.name.startswith("Hair cap"))
    for i,v in enumerate(cap.data.vertices):
        if i>=64:
            break
        x,y,z=v.co
        t=ramp(.017,.053,y)*ramp(.019,.045,abs(x))
        phase=math.sin((i%32)*1.88+1.3)
        lock=band(.043,.022,y)*ramp(.038,.057,abs(x))
        v.co.z+=(t*(.003+.003*phase)-.010*lock)*(1 if i<32 else .42)
        v.co.x*=1-.025*t+.048*lock
    cap.data.update()
    for m in cap.data.materials:
        rgb=tuple(v*.67 for v in m.diffuse_color[:3])
        m.diffuse_color=(*rgb,1)
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(*rgb,1)
    bpy.context.view_layer.update()
    shell=tree(cap)
    scalp=tree(body)
    dark=[material("Ear-back hair • carved strand "+str(i),c) for i,c in enumerate(
        ((.015,.011,.008),(.018,.013,.009),(.022,.016,.011),(.012,.009,.006)))]
    for label,side in (("R",-1),("L",1)):
        ribbons=(
            ((.033,1.655,.010),(.047,1.636,.013),(.057,1.617,.010),(.059,1.601,.002)),
            ((.053,1.654,.010),(.057,1.633,.012),(.065,1.613,.008),(.067,1.597,.0015)),
            ((.067,1.649,.009),(.070,1.629,.011),(.075,1.611,.008),(.076,1.598,.002)),
        )
        for num,rows in enumerate(ribbons,1):
            points=[]
            for k,(y,z,w) in enumerate(rows):
                for j,t in enumerate((-.5,0,.5)):
                    yy=y+w*t
                    origin=(side*.22,yy,z)
                    hits=[b.ray_cast(origin,(-side,0,0),.22)[0] for b in (shell,scalp)]
                    candidates=[side*p.x for p in hits if p is not None]
                    x=max(candidates,default=.030)
                    ridge=(.0010 if j!=1 else .0030)*(1 if k<3 else .55)
                    points.append((side*(x+ridge),yy,z))
            faces=[(x,x+1,x+4,x+3) for x in range(9) if x%3!=2]
            if side==1:
                faces=[tuple(reversed(face)) for face in faces]
            build(f"Hair cap • earside strand {label}{num}",points,faces,dark,
                  [(i+num)%4 for i in range(len(faces))])



def skin_slots(name, colors):
    base=len(body.data.materials)
    for i,rgb in enumerate(colors):
        body.data.materials.append(material(f"Face • {name} {i+1}",rgb))
    return base


def planes():
    def reshape(x,y,z):
        a=abs(x)
        outer=ramp(.024,.043,a)*(1-ramp(.053,.075,a))
        front=1-ramp(-.073,-.012,y)
        cheek_line=1.602+(a-.036)*.82
        cheekbone=band(cheek_line+.012,.018,z)
        recess=band(cheek_line-.013,.023,z)
        depth=outer*front*(-.0048*cheekbone+.0043*recess)
        return x,y+depth,z

    move(body,reshape)
    base=skin_slots("cheek plane",((.374,.193,.101),(.321,.155,.072),
                                  (.239,.104,.047),(.299,.141,.065)))
    for polygon in body.data.polygons:
        x,y,z=polygon.center
        a=abs(x)
        if .025<a<.064 and -.108<y<-.024 and 1.570<z<1.642:
            edge=1.603+(a-.036)*.82+(y+.063)*.17
            offset=z-edge
            if offset>.011:
                slot=0
            elif offset>-.004:
                slot=1
            elif offset>-.021:
                slot=2
            else:
                slot=3
            polygon.material_index=base+slot


def nose():
    def reshape(x,y,z):
        a=abs(x)
        lateral=ramp(.007,.013,a)*(1-ramp(.019,.029,a))
        front=1-ramp(-.104,-.079,y)
        ala=band(1.617,.012,z)
        crease=band(1.611,.007,z)
        return x*(1+.085*front*lateral*ala),y+front*lateral*(.0045*crease-.0022*ala),z

    move(body,reshape)
    base=skin_slots("nasal plane",((.396,.206,.109),(.322,.151,.075),(.240,.095,.042)))
    for polygon in body.data.polygons:
        x,y,z=polygon.center
        a=abs(x)
        if y<-.090 and a<.024 and 1.603<z<1.648:
            if z<1.613 and a>.006:
                slot=2
            elif a<.0085:
                slot=0
            else:
                slot=1
            polygon.material_index=base+slot


def eyes():
    def hood(x,y,z):
        a=abs(x)
        socket=band(.029,.017,a)*(1-ramp(-.083,-.061,y))
        upper=band(1.655,.010,z)
        return x,y,z-.0023*socket*upper

    move(body,hood)
    for ob in asset.objects:
        if ob.name.startswith("Brow •"):
            def frown(x,y,z):
                inner=band(.014,.014,abs(x))
                return x,y,z+.0016*inner
            move(ob,frown)
        elif ob.name.startswith("Upper lid •"):
            move(ob,hood)
        elif ob.name.startswith(("Human base eye","Fitted iris")):
            move(ob,lambda x,y,z:(x,y+.0016,z-.0006))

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
    scene["Asset state"]="Static Low Poly V14 • headcloth, hair and facial planes"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v14-render.png"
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
    {"hat":crown,"hair":hair,"planes":planes,"nose":nose,"eyes":eyes}[args.stage]()
    save()
