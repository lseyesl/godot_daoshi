"""Refine the existing V3 sculpt and dress against the packed concept sheet."""
from math import atan2, cos, exp, pi, sin
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/characters/shen_zhao"
BASELINE = OUT / "shen-zhao-v3.blend"
if Path(bpy.data.filepath) != BASELINE:
    bpy.ops.wm.open_mainfile(filepath=str(BASELINE), load_ui=False)

scene = bpy.context.scene
character = bpy.data.collections["Shen Zhao"]
reference = bpy.data.images.load(str(OUT / "shen-zhao-reference-regenerated.png"), check_existing=True)
reference.use_fake_user = True
reference.pack()
body = character.objects["Body | connected human base"]

# Source pixels were read from the reference head crop. Destination pixels
# were read from the fixed 430 × 480 orthographic head camera on the V3 mesh.
# Pair the forehead, lids, nose, lips, chin and cheeks before changing geometry.
anchors = [
    ((115, 249), (272, 80)), ((315, 249), (334, 80)),
    ((127, 197), (276, 58)), ((301, 197), (330, 58)),
    ((158, 166), (289, 49)), ((269, 166), (318, 49)),
    ((168, 223), (287, 66)), ((257, 223), (321, 66)),
    ((169, 252), (284, 76)), ((257, 252), (323, 76)),
    ((193, 253), (294, 76)), ((236, 253), (315, 76)),
    ((187, 308), (295, 99)), ((242, 308), (312, 99)),
    ((214, 306), (304, 94)), ((212, 267), (304, 77)),
    ((170, 349), (293, 111)), ((260, 350), (319, 111)),
    ((179, 330), (290, 108)), ((248, 330), (319, 108)),
    ((213, 347), (305, 113)), ((214, 362), (305, 118)),
    ((214, 407), (305, 133)), ((154, 385), (284, 121)),
    ((276, 385), (327, 121)), ((139, 312), (278, 98)),
    ((291, 312), (330, 98)), ((215, 440), (305, 146)),
]
target = np.asarray([a for a, _ in anchors], dtype=float) / 480
source = np.asarray([b for _, b in anchors], dtype=float)

def distances(a, b):
    squared = np.sum((a[:,None,:] - b[None,:,:]) ** 2, axis=2)
    return squared * np.log(np.maximum(squared, 1e-12))

poly = np.column_stack((np.ones(len(target)), target))
weights = np.linalg.solve(
    np.block([[distances(target,target)+np.eye(len(target))*.00001, poly],
              [poly.T, np.zeros((3,3))]]),
    np.vstack((source,np.zeros((3,2)))),
)
old_world = body.matrix_world.copy()
world = np.asarray([old_world @ v.co for v in body.data.vertices])
xy = np.column_stack((215+world[:,0]*480/.34,240-(world[:,2]-1.582)*480/.34))
normalized = xy / 480
projected = np.column_stack((distances(normalized,target), np.ones(len(xy)), normalized)) @ weights
uvs = np.column_stack((projected[:,0]/1536, 1-projected[:,1]/1024))
uv = body.data.uv_layers.new(name="Reference face landmarks")
for loop in body.data.loops:
    uv.data[loop.index].uv = uvs[loop.vertex_index]

mask = body.data.attributes.new("Reference skin blend","FLOAT","POINT")
for i,(x,y,z) in enumerate(world):
    front = min(1,max(0,(-y-.033)/.045))
    side = min(1,max(0,(.078-abs(x))/.024))
    upper = min(1,max(0,(1.668-z)/.027))
    lower = min(1,max(0,(z-1.434)/.036))
    mask.data[i].value = front * side * upper * lower * .86

skin = body.data.materials[0]
nodes = skin.node_tree.nodes
links = skin.node_tree.links
shader = nodes.get("Principled BSDF")
uv_node = nodes.new("ShaderNodeUVMap")
uv_node.uv_map = uv.name
photo = nodes.new("ShaderNodeTexImage")
photo.image = reference
photo.interpolation = "Linear"
photo.extension = "EXTEND"
blend = nodes.new("ShaderNodeMixRGB")
blend.inputs[1].default_value = (.229,.114,.071,1)
strength = nodes.new("ShaderNodeAttribute")
strength.attribute_name = mask.name
links.new(uv_node.outputs[0], photo.inputs["Vector"])
links.new(photo.outputs["Color"], blend.inputs[2])
links.new(strength.outputs["Fac"], blend.inputs[0])
links.new(blend.outputs[0], shader.inputs["Base Color"])

for obj in tuple(character.objects):
    if obj.name.startswith(("Weathered brow", "Slender moustache", "Short chin beard",
                            "Black folded headcloth", "Diagonal headcloth fold",
                            "Low tied bun", "Headcloth rear knot", "Wound waist cloth")):
        bpy.data.objects.remove(obj, do_unlink=True)

def head_lift(z):
    if not 1.43 < z < 1.715:
        return 0
    return .035*sin(pi*(z-1.43)/.285)

for v,(x,y,z) in zip(body.data.vertices,world):
    above_neck = max(0, 1-abs(z-1.555)/.107)
    pinch = exp(-((abs(x)-.048)/.019)**2 - ((z-1.535)/.032)**2)
    v.co.x *= 1-.06*above_neck
    v.co.y += .009*pinch if y<-.071 else 0
    v.co.z += head_lift(z)
body.data.update()
for obj in character.objects:
    if ".eye." in obj.name:
        obj.location.z += head_lift(obj.location.z)-.0022
        obj.location.x *= .96
        obj.location.y += .005
        obj.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=(.229,.185,.148,1)
        direction=obj.matrix_world.to_3x3()
        for face in obj.data.polygons:
            point=sum((direction @ obj.data.vertices[i].co for i in face.vertices),Vector())/len(face.vertices)
            radial=((point.x*.98)**2+(point.z+.0005)**2)**.5
            face.material_index=int(point.y<-.006 and radial<.0047)

def material(label):
    return bpy.data.materials[label+" | V3"]

def add_mesh(name, vertices, faces, mat, thickness=0):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    obj = bpy.data.objects.new(name,data)
    character.objects.link(obj)
    data.materials.append(mat)
    for face in data.polygons:
        face.use_smooth = True
    if thickness:
        modifier = obj.modifiers.new("Cloth thickness","SOLIDIFY")
        modifier.thickness = thickness
    return obj

def wrap_rings(name, rows, mat, thickness=0, count=96):
    vertices = [row(2*pi*i/count) for row in rows for i in range(count)]
    faces = [(j*count+i,j*count+(i+1)%count,(j+1)*count+(i+1)%count,(j+1)*count+i)
             for j in range(len(rows)-1) for i in range(count)]
    return add_mesh(name,vertices,faces,mat,thickness)

black = material("Black headcloth and wraps")
hair = material("Black tied hair")
sash = material("Brown waist cloth")
# Lower edge curves from a high front hairline to the knot at the nape.
def cloth_ring(rx,ry,z,flank,stretch=0):
    def sample(a):
        ripple=.003*sin(5*a+.5)+.002*cos(9*a+z*45)
        return ((rx+ripple)*cos(a)+.003*sin(a),
                -.017+(ry+ripple)*sin(a),
                z-flank*sin(a)+stretch*cos(2*a+.3)+.0015*cos(7*a))
    return sample
wrap_rings("Folded black cloth cap",[
    cloth_ring(.082,.088,1.626,.034),
    cloth_ring(.085,.092,1.636,.032),
    cloth_ring(.083,.091,1.651,.026),
    cloth_ring(.077,.083,1.669,.020),
    cloth_ring(.085,.075,1.690,.012,.012),
    cloth_ring(.087,.064,1.704,.007,.017),
    cloth_ring(.072,.053,1.716,.004,.015),
    cloth_ring(.04,.036,1.72,.002,.005),
    cloth_ring(.005,.006,1.729,0),
],black,.003)

def cap_band(label,z,tilt,scale):
    rows = [cloth_ring(.083+scale,.091+scale,z+offset,tilt) for offset in (0,.008,.015)]
    wrap_rings(label,rows,black,.002)
cap_band("Crossed headcloth fold A",1.631,.032,.003)
cap_band("Crossed headcloth fold B",1.645,.027,.003)

def oval(name, at, size, mat):
    a,b,c=at
    x,y,z=size
    def row(t):
        return lambda p:(a+x*cos(t)*cos(p),b+y*cos(t)*sin(p),c+z*sin(t))
    return wrap_rings(name,[row(-pi/2+.002+i*(pi-.004)/20) for i in range(21)],mat,count=36)
oval("Tied nape bun",(0,.062,1.593),(.046,.030,.035),hair)
oval("Rear headcloth knot",(0,.079,1.632),(.027,.017,.015),black)

# Overlapping fabric strips sit on a continuous flattened sash core.
def belt_ring(z,rx,ry, phase=0, bias=0):
    return lambda a: (rx*cos(a),.009+ry*sin(a),
                      z+bias*sin(a+phase)+.003*sin(5*a+phase))
wrap_rings("Flat sash foundation",[
    belt_ring(1.014,.177,.139),belt_ring(1.028,.181,.146),
    belt_ring(1.081,.169,.143),belt_ring(1.112,.167,.141),
],sash,.006)
for i in range(4):
    z=1.026+.019*i
    phase=i*1.51
    rx=.178-.003*i
    ry=.144-.001*i
    wrap_rings("Folded sash strip", [
        belt_ring(z,rx,ry,phase,.020),
        belt_ring(z+.010,rx+.003,ry+.003,phase,.016),
        belt_ring(z+.024,rx-.002,ry-.001,phase,.017),
    ],sash,.003)

# Damaged hem, non-uniform gravity folds and flatter ankle bindings.
for obj in character.objects:
    name=obj.name
    if name.startswith(("Wide sleeve ","Sleeve cuff binding ","Split coat panel ")):
        for v in obj.data.vertices:
            x,y,z=v.co
            if name.startswith("Split coat panel "):
                stretch=max(0,min(1,(1.04-z)/.35))
                a=atan2((y-.01)/.17,x/.22)
                fold=stretch*(.007*sin(11*a+z*3)+.004*sin(23*a-z*5))
                v.co.x+=fold*cos(a)
                v.co.y+=fold*sin(a)
                if z<.459:
                    v.co.z+=max(0,min(1,(.459-z)/.031))*(.003*sin(37*a)+.002*sin(69*a))
            else:
                w=exp(-((z-1.082)/.095)**2)
                v.co.y+=w*(.004*sin(z*111+x*63)+.003*sin(z*158-x*50))
    if name.startswith(("Gathered trouser leg ","Cloth boot ","Dusty sole ","Flat crossed gaiter ")):
        for v in obj.data.vertices:
            x,y,z=v.co
            center=.134 if x>0 else -.134
            v.co.x=center+(x-center)*(.91 if z<.20 else .97)
            if z<.105:
                v.co.y=.91*y
            elif .105 < z < .45:
                v.co.z=z+.060*sin(pi*(z-.105)/.345)
            if name.startswith("Flat crossed gaiter "):
                v.co.x=center+(v.co.x-center)*.963
                v.co.y=.024+(v.co.y-.024)*.963
    if name.startswith("Sash ") or name.startswith(("L |","R |")):
        obj.location.z+=.063 if name.startswith("Sash ") else .049
    if obj.type=="MESH":
        obj.data.update()

# Extract cloth grain from an unoccluded patch at the center of the reference's
# rear skirt. Remove slow illumination and mirror the patch for seamless tiling.
pixels=np.empty(1536*1024*4,dtype=np.float32)
reference.pixels.foreach_get(pixels)
pixels=pixels.reshape(1024,1536,4)
sample=pixels[1024-724:1024-545,738:810,:3].mean(axis=2)
low=sum(np.roll(sample,(i,j),axis=(0,1)) for i in (-7,-3,0,3,7)
        for j in (-7,-3,0,3,7))/25
grain=np.clip(.5+(sample-low)/(low+.02)*.35,.15,.85)
tile=np.concatenate((grain,grain[:,::-1]),axis=1)
tile=np.concatenate((tile,tile[::-1,:]),axis=0)
fabric=bpy.data.images.new("Reference hemp grain • rear skirt",tile.shape[1],tile.shape[0],alpha=False)
fabric.colorspace_settings.name="Non-Color"
rgba=np.ones((*tile.shape,4),dtype=np.float32)
rgba[:,:,:3]=tile[:,:,None]
fabric.pixels.foreach_set(rgba.ravel())
fabric.pack()
fabric.use_fake_user=True
robe=material("Faded indigo hemp")
nodes=robe.node_tree.nodes
links=robe.node_tree.links
fabric_shader=nodes.get("Principled BSDF")
tex=nodes.new("ShaderNodeTexImage")
tex.image=fabric
tex.projection="BOX"
tex.projection_blend=.25
coordinates=nodes.new("ShaderNodeTexCoord")
scale=nodes.new("ShaderNodeVectorMath")
scale.operation="SCALE"
scale.inputs[3].default_value=3.75
links.new(coordinates.outputs["Object"],scale.inputs[0])
links.new(scale.outputs[0],tex.inputs["Vector"])
relief=nodes.new("ShaderNodeBump")
relief.inputs["Strength"].default_value=.23
relief.inputs["Distance"].default_value=.0012
links.new(tex.outputs[0],relief.inputs["Height"])
links.new(fabric_shader.inputs["Normal"].links[0].from_socket,relief.inputs["Normal"])
links.new(relief.outputs[0],fabric_shader.inputs["Normal"])

# Fine tapered fibres follow the actual face surface rather than hovering
# as graphic strokes. Keep the tip detached only below the chin contour.
from mathutils.bvhtree import BVHTree
from random import Random
bpy.context.view_layer.update()
bvh=BVHTree.FromObject(body,bpy.context.evaluated_depsgraph_get())
inv=body.matrix_world.inverted()
inverse_rotation=inv.to_3x3()
def face_point(x,z):
    hit,normal,_,_=bvh.ray_cast(inv@Vector((x,-.35,z)),inverse_rotation@Vector((0,1,0)))
    if hit is None:
        return None
    return body.matrix_world@(hit+normal*.0008)
def fibers(label, strands, mat):
    data=bpy.data.curves.new(label,"CURVE")
    data.dimensions="3D"
    data.bevel_depth=.00043
    data.bevel_resolution=1
    for points in strands:
        spline=data.splines.new("POLY")
        spline.points.add(len(points)-1)
        for i,(vertex,point) in enumerate(zip(spline.points,points)):
            vertex.co=(*point,1)
            vertex.radius=1-.76*i/(len(points)-1)
    obj=bpy.data.objects.new(label,data)
    character.objects.link(obj)
    data.materials.append(mat)
rng=Random(23)
strands=[]
for side in (-1,1):
    for i in range(63):
        distance=rng.uniform(.003,.030)
        x=side*distance
        z=1.536-.24*distance+rng.uniform(-.0026,.0026)
        points=[face_point(x+side*k*.0015,z-k*.0019) for k in range(4)]
        if all(point is not None for point in points):
            strands.append(points)
fibers("Individual moustache fibres",strands,hair)
strands=[]
for i in range(92):
    x=rng.uniform(-.017,.017)
    z=1.494+rng.uniform(-.010,.007)-.18*abs(x)
    root=face_point(x,z)
    if root is not None:
        drop=rng.uniform(.006,.012)*(1-.35*abs(x)/.017)
        strands.append([root,root+Vector((-.09*x,-.0018,-.52*drop)),
                        root+Vector((-.25*x,-.0011,-drop))])
fibers("Sparse chin beard fibres",strands,hair)

# Tie the surface variation to wear points along cuffs and hem.
position=nodes.new("ShaderNodeNewGeometry")
axes=nodes.new("ShaderNodeSeparateXYZ")
links.new(position.outputs["Position"],axes.inputs[0])
wear=nodes.new("ShaderNodeMapRange")
wear.inputs["From Min"].default_value=.416
wear.inputs["From Max"].default_value=.56
wear.inputs["To Min"].default_value=.31
wear.inputs["To Max"].default_value=0
links.new(axes.outputs["Z"],wear.inputs["Value"])
weathered=nodes.new("ShaderNodeMixRGB")
weathered.inputs[2].default_value=(.104,.081,.059,1)
links.new(wear.outputs[0],weathered.inputs[0])
links.new(fabric_shader.inputs["Base Color"].links[0].from_socket,weathered.inputs[1])
links.new(weathered.outputs[0],fabric_shader.inputs["Base Color"])

def cloth_trace(object_name, points, from_back=False, offset=.0010):
    obj=character.objects[object_name]
    bvh=BVHTree.FromObject(obj,bpy.context.evaluated_depsgraph_get())
    inv=obj.matrix_world.inverted()
    y=1 if from_back else -1
    result=[]
    for x,z in points:
        p,n,_,_=bvh.ray_cast(inv@Vector((x,y,z)),inv.to_3x3()@Vector((0,-y,0)))
        if p is not None:
            # A depth offset toward the camera keeps the sewing flush.
            result.append(obj.matrix_world@p+Vector((0,y*offset,0)))
    return result

seam_points=[(.004+.001*sin(i*.34),.46+i*.014) for i in range(42)]
surface=cloth_trace("Split coat panel back",seam_points,True,.0009)
fibers("Back panel center stitch",[surface],material("Worn indigo edges"))
strand_set=[]
for i in range(16):
    x=-.084+i*.011
    z=.461+.005*sin(i*1.37)
    stitch=cloth_trace("Split coat panel front",[(x-.002,z),(x+.002,z+.002)])
    if len(stitch)==2:
        strand_set.append(stitch)
for i in range(6):
    z=.548+i*.005
    stitch=cloth_trace("Split coat panel front",[(.077,z),(.088,z+.004)])
    if len(stitch)==2:
        strand_set.append(stitch)
fibers("Darned hem and small front repair",strand_set,material("Old linen thread"))

# Turn the existing pouch and its hardware together toward the front-right.
from mathutils import Matrix
hinge=Vector((-.196,-.039,.958))
rotation=Matrix.Rotation(.44,4,"Z")
transform=Matrix.Translation(hinge)@rotation@Matrix.Translation(-hinge)
for obj in character.objects:
    if obj.name.startswith("R |"):
        obj.matrix_world=transform@obj.matrix_world

# The source ankles use flat fabric spread over most of the shin. Remove the
# old cord-like wraps after keeping the trouser and boot meshes.
for obj in tuple(character.objects):
    if obj.name.startswith("Flat crossed gaiter "):
        bpy.data.objects.remove(obj,do_unlink=True)
for side in (-1,1):
    center=.134*side
    label="R" if side<0 else "L"
    boot=character.objects["Cloth boot "+label]
    sole=character.objects["Dusty sole "+label]
    trouser=character.objects["Gathered trouser leg "+label]
    for obj in (boot,sole,trouser):
        for vertex in obj.data.vertices:
            x,y,z=vertex.co
            shift=.020*max(0,min(1,(.55-z)/.23))
            vertex.co.x-=side*shift
            if obj in (boot,sole) and z<.085:
                taper=.90+.10*z/.085
                vertex.co.x=(center-side*shift)+(vertex.co.x-(center-side*shift))*taper
        obj.data.update()
    anchor=center-side*.020
    for direction in (-1,1):
        verts=[]
        count=144
        for i in range(count+1):
            t=i/count
            a=direction*(2*pi*3.15*t)+side*.52
            z=.116+.191*t+(.005 if direction==1 else 0)
            depth=.0023 if direction<0 else .0054
            radius=.052+.016*t
            for edge_sign in (-1,1):
                wiggle=.0015*sin(3*a+side)+.001*sin(t*39)
                verts.append(((anchor+(radius+depth)*cos(a))*.92,
                              .024+(.063+.017*t+depth)*sin(a),
                              z+edge_sign*(.013+wiggle)))
        add_mesh("Lapped calf binding "+label,verts,
                 [(2*i,2*i+1,2*i+3,2*i+2) for i in range(count)],
                 material("Dusty flat leg bindings"),.0018)
# Re-seat the collar edges against the updated neck and coat profile.
bpy.context.view_layer.update()
graph=bpy.context.evaluated_depsgraph_get()
targets=[]
for label in ("Coat body","Back standing collar","Body | connected human base"):
    obj=character.objects[label]
    targets.append((BVHTree.FromObject(obj,graph),obj.matrix_world.copy()))
for label in ("Linen collar left","Linen collar right","Crossed indigo facing"):
    obj=character.objects[label]
    world=obj.matrix_world.copy()
    local=world.inverted()
    inset=.0045 if label.startswith("Linen") else .0065
    for vertex in obj.data.vertices:
        point=world@vertex.co
        candidates=[]
        for tree,matrix in targets:
            transform=matrix.inverted()
            hit,_,_,_=tree.ray_cast(transform@Vector((point.x,-.4,point.z)),
                                     transform.to_3x3()@Vector((0,1,0)))
            if hit is not None:
                y=(matrix@hit).y
                if abs(y-point.y)<.06:
                    candidates.append(y)
        if candidates:
            point.y=min(candidates)-inset
            vertex.co=local@point
    obj.data.update()

scene["Asset stage"]="Static likeness refinement"
scene["Reference landmarks"]="Reference front image pixels fitted against V3 face. Pose and oblique angle checked separately."
scene.render.filepath="//shen-zhao-v4-orthographic.png"
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"shen-zhao-v4.blend"))
