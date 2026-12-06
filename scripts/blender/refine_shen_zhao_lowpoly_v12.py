"""Refine the fitted Shen Zhao head using registered front and profile landmarks."""
import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

parser=argparse.ArgumentParser()
parser.add_argument("stage", choices=("shape","features","export"))
parser.add_argument("destination", type=Path)
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene=bpy.context.scene
asset=bpy.data.collections["Shen Zhao | low poly"]
body=asset.objects["Shen Zhao body • fitted Human Base Meshes"]


def ramp(lo,hi,value):
    t=max(0,min(1,(value-lo)/(hi-lo)))
    return t*t*(3-2*t)


def band(center,width,value):
    return 1-ramp(0,width,abs(value-center))


def move(ob,deform):
    matrix=ob.matrix_world.copy()
    inverse=matrix.inverted()
    for v in ob.data.vertices:
        v.co=inverse@Vector(deform(*(matrix@v.co)))
    ob.data.update()


def save():
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))


def shape_face():
    def deform(x,y,z):
        side=-1 if x<0 else 1
        a=abs(x)
        frontal=1-ramp(-.045,-.013,y)
        lower=band(1.572,.061,z)*ramp(1.535,1.558,z)
        curve=band(.038,.036,a)
        x*=1-.076*lower*curve*frontal
        # The cheekbone retains a plane, with a recessed hollow below it.
        cheekbone=band(1.624,.028,z)*band(.044,.019,a)*frontal
        hollow=band(1.596,.031,z)*band(.044,.018,a)*frontal
        y+=.0060*hollow-.0032*cheekbone
        # Broaden the end of the nose while reducing the needle-like tip.
        nasal_zone=band(1.621,.022,z)*ramp(.087,.112,-y)
        x*=1+.10*nasal_zone*band(.012,.017,a)
        y+=.0047*nasal_zone*(1-ramp(.006,.020,a))
        y-=.0015*band(1.611,.015,z)*band(.017,.010,a)*frontal
        ear=band(1.639,.055,z)*ramp(.053,.065,a)*band(.003,.047,y)
        x+=side*.0065*ear
        z+=(z-1.638)*.10*ear
        y-=.004*ear
        lip=band(1.587,.025,z)*(1-ramp(.031,.043,a))*frontal
        x*=1-.035*lip
        y-=.0018*band(1.59,.005,z)*lip
        return x,y,z
    move(body,deform)
    for ob in asset.objects:
        if ob.name.startswith(("Moustache sweep","Pointed chin beard","Upper lid contour","Tapered angular")):
            move(ob,deform)


def material(name,rgb):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1)
    m.use_nodes=True
    principled=m.node_tree.nodes.get("Principled BSDF")
    principled.inputs["Base Color"].default_value=(*rgb,1)
    principled.inputs["Roughness"].default_value=.83
    return m


def surface_tree(ob):
    ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m=ev.data
    m.calc_loop_triangles()
    return BVHTree.FromPolygons([ev.matrix_world@v.co for v in m.vertices],
        [tuple(t.vertices) for t in m.loop_triangles],all_triangles=True)


def create(name,points,faces,materials):
    data=bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    for mat in materials:
        data.materials.append(mat)
    data.update()
    ob=bpy.data.objects.new(name,data)
    asset.objects.link(ob)
    return ob


def build_features():
    # Carve the opening into the original lid loops. The eye and brown iris
    # remain separate meshes so the socket keeps a real depth in profile.
    def lid(x,y,z):
        a=abs(x)
        frontal=1-ramp(-.079,-.056,y)
        across=band(.028,.018,a)*ramp(.011,.019,a)
        distance=z-1.6488
        eye_window=band(1.6488,.016,z)*across*frontal
        corner=1-ramp(.010,.015,abs(a-.028))
        z+=eye_window*(.0014+math.copysign(.0018*corner,distance)*ramp(0,.0026,abs(distance)))
        x+=math.copysign(.0009*eye_window,x)
        return x,y,z
    move(body,lid)
    for ob in asset.objects:
        if ob.name.startswith(("Human base eye","Fitted iris")):
            pupil=ob.name.startswith("Fitted iris")
            sign=1 if ob.name.endswith("L") else -1
            xc=sign*.0278
            def gaze(x,y,z):
                return (xc+(x-xc)*(1.035 if pupil else 1.060)+sign*.0008,
                        y-.0008,z+.0015)
            move(ob,gaze)
            for m in ob.data.materials:
                if not m or not m.use_nodes:
                    continue
                node=m.node_tree.nodes.get("Principled BSDF")
                if node is None:
                    continue
                node.inputs["Roughness"].default_value=.86
                node.inputs["Specular IOR Level"].default_value=.18
                if m.name.startswith("Dark umber iris"):
                    node.inputs["Base Color"].default_value=(.040,.022,.013,1)
                if m.name.startswith("Aged ivory"):
                    node.inputs["Base Color"].default_value=(.324,.253,.193,1)
            if pupil:
                for face in ob.data.polygons:
                    face.use_smooth=True
    for ob in list(asset.objects):
        if ob.name.startswith(("Tapered angular eyebrow","Upper lid contour","Moustache sweep",
                               "Pointed chin beard")):
            bpy.data.objects.remove(ob,do_unlink=True)
    bpy.context.view_layer.update()
    surface=surface_tree(body)
    makeup()
    brow=material("Face • ash brow",(.028,.018,.012))
    brow_tip=material("Face • faded brow tip",(.044,.029,.019))
    crease=material("Face • upper eyelid shade",(.126,.064,.036))
    moustache=material("Face • soot moustache",(.034,.022,.014))
    whisker=material("Face • weathered hair edge",(.056,.038,.025))
    mouth=material("Face • closed mouth line",(.147,.069,.039))

    def on_skin(x,z,offset):
        point,*_=surface.ray_cast(Vector((x,-.48,z)),Vector((0,1,0)))
        if point is None:
            raise ValueError(f"Facial feature anchor falls outside skin {(x,z)}")
        return x,point.y-offset,z

    def band_mesh(name,stations,mats,raise_by=.0012):
        samples=[]
        for a,b in zip(stations,stations[1:]):
            steps=max(3,math.ceil(abs(b[0]-a[0])/.0012))
            for i in range(steps):
                t=i/steps
                samples.append(tuple(a[j]+(b[j]-a[j])*t for j in range(3)))
        samples.append(stations[-1])
        widths=(.5,.25,0,-.25,-.5)
        points=[on_skin(x,z+t*w,raise_by) for x,z,w in samples for t in widths]
        n=len(widths)
        faces=[(r*n+i,r*n+i+1,(r+1)*n+i+1,(r+1)*n+i)
               for r in range(len(samples)-1) for i in range(n-1)]
        ob=create(name,points,faces,mats)
        for face in ob.data.polygons:
            face.material_index=int(len(mats)>1 and face.index>len(faces)*.89)
        return ob

    for sign,label in ((-1,"R"),(1,"L")):
        band_mesh("Brow • angular "+label,[(sign*x,z,w) for x,z,w in (
            (.008,1.666,.0065),(.019,1.668,.0092),(.034,1.672,.0083),
            (.047,1.671,.0080),(.055,1.663,.0015))],[brow,brow_tip],.00165)
        band_mesh("Upper lid • taper "+label,[(sign*x,z,w) for x,z,w in (
            (.015,1.652,.0006),(.020,1.655,.0010),(.027,1.656,.0011),
            (.034,1.6558,.0012),(.041,1.653,.0007))],[crease],.00055)
        band_mesh("Moustache • taper "+label,[(sign*x,z,w) for x,z,w in (
            (.001,1.604,.0040),(.010,1.604,.0074),(.020,1.600,.0065),
            (.029,1.593,.0047),(.033,1.586,.0012))],[moustache,whisker])
    band_mesh("Mouth • joined dry lips",[
        (-.023,1.5856,.0005),(-.016,1.5875,.0009),(-.007,1.589,.0013),
        (0,1.5883,.00125),(.009,1.5891,.0012),(.018,1.587,.00085),
        (.024,1.5857,.0004)],[mouth],.0008)

    # This tapered chin piece follows the jaw towards a distinct lower tip.
    rim=[on_skin(x,z,.0013) for x,z in (
        (-.021,1.559),(-.016,1.555),(-.008,1.560),(0,1.571),
        (.008,1.560),(.016,1.556),(.021,1.560))]
    core=on_skin(0,1.555,.004)
    pts=rim+[(-.014,-.076,1.543),core,(.013,-.075,1.544),
             (-.006,-.076,1.533),(.001,-.081,1.520),(.007,-.075,1.534)]
    faces=[(0,1,7),(1,2,8,7),(2,3,8),(3,4,8),(4,5,9,8),
           (5,6,9),(7,8,10),(8,11,10),(8,9,12,11),(9,12,11)]
    beard=create("Goatee • tapered split facets",pts,faces,[moustache,whisker])
    for p in beard.data.polygons:
        p.material_index=int(p.index in (0,4,6))


def makeup():
    # Discrete warm colour facets follow anatomical planes, without projecting
    # a frontal texture that would distort the cheeks in the side views.
    base=(.405,.212,.123)
    colors=(base,(.409,.217,.127),(.366,.185,.108),(.328,.157,.085),
            (.302,.140,.074),(.435,.233,.136),(.327,.155,.096),(.390,.199,.119))
    indices=[]
    for i,rgb in enumerate(colors):
        m=material(f"Face ochre • calibrated facet {i+1}",rgb)
        indices.append(len(body.data.materials))
        body.data.materials.append(m)
    for p in body.data.polygons:
        x,y,z=p.center
        if z<1.550 or z>1.705 or y>-.027:
            continue
        a=abs(x)
        cheek=band(.044,.021,a)*band(1.608+(a-.041)*.44,.034,z)
        socket=band(.032,.022,a)*band(1.648,.025,z)
        lower=band(.046,.018,a)*band(1.582,.031,z)
        lips=band(1.587,.008,z)*(1-ramp(.011,.024,a))
        nose=(1-ramp(.007,.020,a))*band(1.629,.028,z)
        shadow=.76*cheek+.47*socket+.26*lower
        if lips>.50:
            pick=6
        elif nose>.52:
            pick=5
        elif shadow>.67:
            pick=4
        elif shadow>.49:
            pick=3
        elif shadow>.29:
            pick=2
        elif shadow>.12:
            pick=7
        else:
            pick=1
        p.material_index=indices[pick]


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
    scene["Asset state"]="Static Low Poly V12 • facial shape, eyelids and facial hair"
    scene["Hand attribution"]=body["Hand credit"]
    scene.render.filepath="//shen-zhao-lowpoly-v12-render.png"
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
    {"shape":shape_face,"features":build_features}[args.stage]()
    save()
