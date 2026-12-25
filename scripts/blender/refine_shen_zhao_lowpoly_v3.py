"""Refine V2 from a frozen scene; bake region-filtered reference colors to UVs."""
from pathlib import Path
from math import sin, pi, ceil
import json
import bpy
import bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

ROOT=Path(__file__).resolve().parents[2]
ART=ROOT/"art/characters"
OUT=ART/"shen_zhao_lowpoly_v3"
BASE=ART/"shen_zhao_lowpoly_v2/shen-zhao-lowpoly-v2.blend"
REFERENCE=ART/"shen_zhao_lowpoly/shen-zhao-lowpoly-reference.png"
if Path(bpy.data.filepath)!=BASE:
    bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False)
scene=bpy.context.scene
asset=bpy.data.collections["Shen Zhao | low poly"]

def warp(obj, function):
    world=obj.matrix_world.copy()
    inverse=world.inverted()
    for vertex in obj.data.vertices:
        vertex.co=inverse@Vector(function(*world@vertex.co))
    obj.data.update()

def shell(name,points,faces,materials):
    data=bpy.data.meshes.new(name)
    data.from_pydata(points,[],faces)
    data.update()
    obj=bpy.data.objects.new(name,data)
    asset.objects.link(obj)
    for material in materials:
        data.materials.append(material)
    return obj

def mat_of(name):
    return bpy.data.objects[name].data.materials[0]

def norm(a):
    return max(0,min(1,a))

# Pull the sleeve caps into the shoulder instead of letting them meet at a
# horizontal ledge. Increase elbow depth slightly and preserve cuff contact.
for side,label in [(-1,"R"),(1,"L")]:
    sleeve=asset.objects["Angular robe sleeve "+label]
    def sleeve_fit(x,y,z):
        at_shoulder=norm((z-1.25)/.16)
        arm_mid=max(0,1-abs(z-1.18)/.18)
        dx=side*(-.024*at_shoulder+.006*arm_mid)
        return x+dx,y+.009*arm_mid,z+.008*at_shoulder-side*.43*at_shoulder*(x-side*.159)
    warp(sleeve,sleeve_fit)
    for obj in asset.objects:
        if obj.name=="Arm and palm "+label:
            def hand_fit(x,y,z):
                lower=norm((.90-z)/.10)
                center=side*.340
                x2=center+(x-center)*(1-.14*lower)
                return x2-side*.003*lower,y-.005*lower,z-.010*lower
            warp(obj,hand_fit)
        if obj.name.startswith(("Finger "+label,"Thumb "+label)):
            def digit_fit(x,y,z):
                tip=norm((.813-z)/.042)
                return x-side*(.004+.010*tip), y-.008*tip, z-.012-.009*tip
            warp(obj,digit_fit)

# Dress the upper rim of each rolled cuff back against the sleeve.
bpy.context.view_layer.update()
cuff_graph=bpy.context.evaluated_depsgraph_get()
for label in ("R","L"):
    sleeve=asset.objects["Angular robe sleeve "+label]
    cuff=asset.objects["Rolled linen cuff "+label]
    cloth=BVHTree.FromObject(sleeve,cuff_graph)
    transform=cuff.matrix_world.copy()
    inverse=transform.inverted()
    for vertex in list(cuff.data.vertices)[-10:]:
        position=transform@vertex.co
        nearest,normal,_,distance=cloth.find_nearest(position)
        if nearest is not None and distance<.061:
            direction=(position-nearest).normalized()
            vertex.co=inverse@(position.lerp(nearest+direction*.003,.83))
    cuff.data.update()

coat=asset.objects["Upper robe"]
def coat_fit(x,y,z):
    shoulder=norm((z-1.32)/.19)
    z2=z+shoulder*.008
    volume=max(0,1-abs(z-1.255)/.16)
    return x+sign(x)*.006*volume,y* (1+.031*volume),z2
def sign(x):
    return 1 if x>=0 else -1
warp(coat,coat_fit)
for obj in asset.objects:
    if obj.name.startswith(("Crossing wide","Under collar edge","Cream linen")):
        warp(obj,coat_fit)

# Keep the head truly three-dimensional, with a less projecting nasal tip
# and a short angular beard that follows the underside of the jaw.
face=asset.objects["Angular head"]
def head_fit(x,y,z):
    ridge=max(0,1-abs(z-1.612)/.037)*max(0,1-abs(x)/.022)
    cheek=max(0,1-abs(z-1.619)/.045)*max(0,1-abs(abs(x)-.045)/.029)
    brow=max(0,1-abs(z-1.648)/.028)*max(0,1-abs(x)/.072)
    tip=norm(1-abs(z-1.611)/.021)*norm(1-abs(x)/.036)
    bridge=norm(1-abs(z-1.646)/.024)*norm(1-abs(x)/.042)
    return x,y+.010*tip+.006*bridge+.007*cheek+.012*brow,z-.001*ridge
warp(face,head_fit)
beard=asset.objects["Tapered pointed beard"]
warp(beard,lambda x,y,z:(x*.87,y+.011+.013*norm((1.564-z)/.04),z+.008*norm((1.560-z)/.043)))

# Shape the knots and tails instead of leaving ribbon ends as straight strips.
for obj in asset.objects:
    if obj.name.startswith(("Long sash tail","Short sash tail")):
        direction=1 if obj.name.startswith("Long") else -1
        def tail_fit(x,y,z):
            t=norm((1.074-z)/.32)
            return x+direction*.008*sin(2.9*t),y+.008*t+.008*sin(pi*t),z+.006*sin(x*65)*t
        warp(obj,tail_fit)
    if obj.name.startswith("Waist sash winding"):
        def sash_fit(x,y,z):
            return x,y+.004*sin(z*91+x*25),z+.006*sin(x*35+z*20)+.066*x*sin(64*z)
        warp(obj,sash_fit)
    if obj.name.startswith("Split robe panel"):
        def skirt_fit(x,y,z):
            amount=norm((.85-z)/.38)
            return x+.005*sin(z*14+sign(x))*amount,y+.006*sin(38*x+z*7)*amount,z+.010*sin(20*x)*amount
        warp(obj,skirt_fit)
    if obj.name.startswith("Full trouser leg"):
        def trouser_fit(x,y,z):
            volume=norm(1-abs(z-.39)/.13)
            return x+sign(x)*.006*volume,y+.006*sin(x*38+z*16)*volume,z
        warp(obj,trouser_fit)

# Re-seat the shoulder patch after changing the arm. Fit the existing cape
# to the revised hull, then put visible ochre tabs on the front and back seam.
patch=asset.objects["Patched right shoulder"]
thread=next((obj.data.materials[0] for obj in asset.objects if obj.name.startswith("Ochre shoulder tack")),None)
for obj in list(asset.objects):
    if obj.name.startswith("Ochre shoulder tack"):
        bpy.data.objects.remove(obj,do_unlink=True)
bpy.context.view_layer.update()
graph=bpy.context.evaluated_depsgraph_get()
sources=[BVHTree.FromObject(o,graph) for o in [coat,asset.objects["Angular robe sleeve R"]]]
def patch_fit(x,y,z):
    center=Vector((x,.023,z-.038))
    direction=Vector((-.10,y-.023,.038)).normalized()
    st=center+direction*.29
    hits=[tree.ray_cast(st,-direction)[0] for tree in sources]
    found=min((p for p in hits if p is not None),key=lambda p:(p-st).length,default=None)
    base=Vector((x,y,z))
    if found is not None and (base-found).length<.052:
        displacement=(found-base).dot(direction)
        base+=direction*max(-.013,min(.027,displacement+.008))
    top=norm((z-1.385)/.09)
    if top>0:
        nearby=[tree.find_nearest(base) for tree in sources]
        matches=[hit for hit in nearby if hit[0] is not None]
        if matches:
            point,_,_,distance=min(matches,key=lambda hit:hit[3])
            if distance<.063:
                separation=(base-point).normalized()
                base=base.lerp(point+separation*.003,top*.84)
    base.x+=.008*top
    return base
warp(patch,patch_fit)
bpy.context.view_layer.update()
patch_surface=BVHTree.FromObject(patch,bpy.context.evaluated_depsgraph_get())
for side in (-1,1):
    for i in range(4):
        z=1.312+i*.038
        # Fit each stitch near the cloth's inner edge at this height.
        hits=[]
        for x in np.linspace(-.092,-.255,45):
            p,_,_,_=patch_surface.ray_cast((x,side*.35,z),(0,-side,0))
            if p is not None:
                hits.append(p)
        if len(hits)<3 or thread is None:
            continue
        p=hits[1]
        q=hits[min(len(hits)-1,4)]
        p=p+Vector((.004,side*.004,.004))
        q=q+Vector((0,side*.005,-.003))
        width=Vector((0,0,.004))
        shell("Raised ochre patch stitch",[p-width,p+width,q+width,q-width],[(0,1,2,3)],[thread])

bpy.context.view_layer.update()
graph=bpy.context.evaluated_depsgraph_get()
selected_groups=[
    (("Upper robe","Angular robe sleeve","Split robe panel","Layered side vent","Inner cross-collar"),"robe"),
    (("Dark stand","Crossing wide","Under collar edge","Dark inset"),"lapel"),
    (("Rolled linen","Cream linen","Narrow linen"),"linen"),
    (("Patched right",),"patch"),
    (("Waist sash","Flat sash","Long sash","Short sash","Twisted front"),"sash"),
    (("Full trouser",),"pants"),
    (("Oblique boot","Thin heel"),"boot"),
    (("Layered graphite",),"gaiter"),
    (("Folded navy","Navy headcloth","Cloth tie","Low charcoal bun"),"hat"),
    (("Arm and palm",),"skin"),
]
def region(name):
    for prefixes,kind in selected_groups:
        if name.startswith(prefixes):
            return kind
    if name=="Angular head":
        return "face"
    return None

# Freeze the evaluated fabric geometry for the bake, keeping all clothing
# parts independently editable. The V2 source retains its construction modifiers.
for obj in asset.objects:
    if region(obj.name) is None:
        continue
    evaluated=obj.evaluated_get(graph)
    baked=bpy.data.meshes.new_from_object(evaluated,depsgraph=graph)
    obj.modifiers.clear()
    obj.data=baked
    bm=bmesh.new()
    bm.from_mesh(baked)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(baked)
    bm.free()
    baked.update()

bpy.context.view_layer.update()
graph=bpy.context.evaluated_depsgraph_get()
reference=bpy.data.images.load(str(REFERENCE),check_existing=True)
reference.use_fake_user=True
reference.pack()
W,H=reference.size
pixels=np.empty(W*H*4,dtype=np.float32)
reference.pixels.foreach_get(pixels)
source=pixels.reshape(H,W,4)[::-1,:,:3]
views=[
    (0, 294, 0, 1, 1, 1, (0,540)),
    (1,1241, 0,-1, 1,-1, (990,1536)),
    (2, 752, 1,-1, 0, 1, (620,935)),
    (3, 752, 1,-1, 0,-1, (620,935)),
]
def projection(world,view):
    _,center,axis,orient,depth_axis,depth_sign,_=view
    return np.column_stack((center+554*orient*world[:,axis],
                            1001-554*world[:,2],depth_sign*world[:,depth_axis]))

# A small software depth buffer suppresses the opposite layer, body or
# accessory where a source direction cannot see a given surface.
depths=np.full((4,H,W),10,dtype=np.float32)
for obj in asset.objects:
    evaluated=obj.evaluated_get(graph)
    mesh=evaluated.to_mesh()
    mesh.calc_loop_triangles()
    world=np.asarray([obj.matrix_world@v.co for v in mesh.vertices])
    for view in views:
        i=view[0]
        proj=projection(world,view)
        for tri in mesh.loop_triangles:
            a,b,c=proj[list(tri.vertices)]
            xmin=max(view[6][0],int(np.floor(min(a[0],b[0],c[0]))))
            xmax=min(view[6][1]-1,int(np.ceil(max(a[0],b[0],c[0]))))
            ymin=max(0,int(np.floor(min(a[1],b[1],c[1]))))
            ymax=min(H-1,int(np.ceil(max(a[1],b[1],c[1]))))
            if xmin>xmax or ymin>ymax:
                continue
            bx,by,bz=b-a
            cx,cy,cz=c-a
            det=bx*cy-by*cx
            if abs(det)<1.e-05:
                continue
            x=np.arange(xmin,xmax+1)[None,:]-a[0]
            y=np.arange(ymin,ymax+1)[:,None]-a[1]
            u=(cy*x-cx*y)/det
            v=(-by*x+bx*y)/det
            mask=(u>=-.02)&(v>=-.02)&(u+v<=1.02)
            current=depths[i,ymin:ymax+1,xmin:xmax+1]
            np.minimum(current,np.where(mask,a[2]+u*bz+v*cz,10),out=current)
    evaluated.to_mesh_clear()

def eligibility(c,kind):
    r,g,b=c.T
    light=c.max(axis=1)
    neutral=c.max(axis=1)-c.min(axis=1)
    if kind=="robe":
        return (g-r>-.014)&(b-r>-.033)&(b-r<.17)&(light<.58)&(light>.10)
    if kind=="lapel":
        return (neutral<.17)&(light<.49)&(light>.10)
    if kind=="linen":
        return (r-b>.035)&(r-b<.30)&(r>.35)&(r<.76)&(g>.27)
    if kind=="patch":
        return (r-b>.13)&(r-g>.04)&(r>.31)&(r<.79)
    if kind=="sash":
        return (r-g>.055)&(r-b>.11)&(g<.44)&(r<.67)&(r>.17)
    if kind=="pants":
        return (neutral<.13)&(light<.45)&(light>.10)
    if kind in ("boot","gaiter"):
        return (neutral<.13)&(light<.37)&(light>.058)
    if kind=="hat":
        return (neutral<.18)&(b>=r-.02)&(light<.41)&(light>.09)
    return (r-g>.075)&(g-b>.034)&(r>.36)&(r<.92)

def srgb(linear):
    linear=np.asarray(linear)
    return np.where(linear<=.0031308,12.92*linear,1.055*linear**(1/2.4)-.055)

tile=19
size=2048
per_row=size//tile
atlas=np.zeros((size,size,4),dtype=np.float32)
atlas[:,:,3]=1
img=bpy.data.images.new("Shen Zhao • filtered reference palette atlas",size,size,alpha=False)
mat=bpy.data.materials.new("Low-poly painted fabric and hands")
mat.use_nodes=True
bsdf=mat.node_tree.nodes.get("Principled BSDF")
bsdf.inputs["Roughness"].default_value=.86
tex=mat.node_tree.nodes.new("ShaderNodeTexImage")
tex.image=img
mat.node_tree.links.new(tex.outputs["Color"],bsdf.inputs["Base Color"])
ix,iy=np.meshgrid(np.arange(tile),np.arange(tile))
u=np.clip((ix.ravel()-2)/(tile-5),0,1)
v=np.clip((iy.ravel()-2)/(tile-5),0,1)
total=np.maximum(1,u+v)
u/=total
v/=total
bary=np.column_stack((1-u-v,u,v))
index=0
stats={}
weights_applied={}
for obj in asset.objects:
    kind=region(obj.name)
    if not kind:
        continue
    data=obj.data
    world=np.asarray([obj.matrix_world@p.co for p in data.vertices])
    normal_matrix=obj.matrix_world.to_3x3().inverted().transposed()
    base_colors=[srgb(m.diffuse_color[:3]) for m in data.materials]
    uv=data.uv_layers.new(name="Painted atlas")
    data.uv_layers.active=uv
    uv.active_render=True
    if kind=="face":
        for previous in list(data.uv_layers):
            if previous.name!=uv.name:
                data.uv_layers.remove(previous)
    for f in data.polygons:
        n=normal_matrix@f.normal
        n.normalize()
        points=bary@world[list(f.vertices)]
        acc=np.zeros((len(points),3),dtype=np.float32)
        conf=np.zeros(len(points),dtype=np.float32)
        for view in views:
            k,_,_,_,depth_axis,depth_sign,(left,right)=view
            facing=max(0,-n[depth_axis]*depth_sign)
            if (facing<.22 and kind!="face") or (k==3 and kind=="patch"):
                continue
            coord=projection(points,view)
            x=np.clip(np.rint(coord[:,0]).astype(int),0,W-1)
            y=np.clip(np.rint(coord[:,1]).astype(int),0,H-1)
            sample=source[y,x]
            valid=eligibility(sample,kind)&(x>=left)&(x<right)
            if kind=="face":
                level=sample.max(axis=1)
                if k==0:
                    inner=(x>=264)&(x<=327)&(y>=61)&(y<=144)
                    valid|=inner&(level<.50)
                elif k in (2,3):
                    # Eyelid and mouth details are allowed only in the narrow
                    # profile window. The rest of the side uses skin tones.
                    eye=(x>=794)&(x<=812)&(y>=76)&(y<=94)
                    mouth=(x>=800)&(x<=821)&(y>=103)&(y<=139)
                    valid|=(eye|mouth)&(level<.42)
                else:
                    continue
            diff=np.abs(depths[k,y,x]-coord[:,2])
            visibility=np.clip(1-(diff-.015)/.025,0,1)
            w=(facing**2.1)*valid*visibility
            if kind=="face":
                side_weight=np.clip((np.abs(points[:,0])-.034)/.034,0,1)
                skin_front=np.clip((-points[:,1]-.037)/.031,0,1)
                front_weight=(1-side_weight)*skin_front
                if k==0:
                    w=front_weight*valid
                elif k==1:
                    w=np.zeros(len(points),dtype=np.float32)
                else:
                    correct_side=(points[:,0]<0) if k==2 else (points[:,0]>0)
                    w=side_weight*correct_side*valid*np.clip(1-(diff-.03)/.040,0,1)
            if k==3:
                w*=.73
            acc+=sample*w[:,None]
            conf+=w
        base=base_colors[f.material_index]
        # Color transfer preserves source fabric folds without wrapping background
        # or baking the other objects onto a garment in occluded areas.
        val=acc/np.maximum(conf[:,None],1e-6)
        strength={"robe":.92,"patch":.88,"sash":.88,"pants":.86,"boot":.74,
                  "hat":.84,"lapel":.74,"linen":.76,"gaiter":.75,"skin":.64,"face":.95}[kind]
        blend=np.clip(conf*(1.35 if kind=="face" else 1.45),0,1)**.78*strength
        rgb=base[None,:]*(1-blend[:,None])+np.clip(val*1.05,0,1)*blend[:,None]
        tint={"robe":(.78,.75,.71),"patch":(.78,.76,.73),"hat":(.77,.77,.77),
              "sash":(.96,.98,.98),"linen":(.83,.84,.86),"pants":(1.11,1.10,1.09),
              "lapel":(.85,.85,.86),"face":(.94,.92,.91)}.get(kind,(1,1,1))
        rgb=np.clip(rgb*tint,0,1)
        x=(index%per_row)*tile
        y=(index//per_row)*tile
        if y+tile>size:
            raise ValueError("Texture atlas overflow")
        atlas[y:y+tile,x:x+tile,:3]=rgb.reshape(tile,tile,3)
        for loop,(du,dv) in zip(f.loop_indices,[(2,2),(tile-3,2),(2,tile-3)]):
            uv.data[loop].uv=((x+du+.5)/size,(y+dv+.5)/size)
        weights_applied[kind]=weights_applied.get(kind,0)+float(np.sum(blend))
        stats[kind]=stats.get(kind,0)+len(blend)
        index+=1
    data.materials.clear()
    data.materials.append(mat)
    for face in data.polygons:
        face.material_index=0
img.pixels.foreach_set(atlas.ravel())
img.pack()
img.use_fake_user=True
print("Painted atlas",index,"triangular charts")
print("Mean applied transfer:",json.dumps({k:round(weights_applied[k]/n,3) for k,n in stats.items()}))

# The editable source keeps separate outfit pieces. The static Godot
# variant joins geometry into the same three named tools/body groups.
scene["Asset state"]="Static low poly likeness series V3"
scene["Fabric palette source"]="Packed UV atlas sampled from approved front/right/back concept with material and occlusion filtering"
scene.render.filepath="//shen-zhao-lowpoly-v3-render.png"
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"shen-zhao-lowpoly-v3.blend"))
temp=bpy.data.collections.new("Temporary export")
scene.collection.children.link(temp)
groups={"Character":[],"Bell":[],"TalismanPouch":[]}
bell=("Left bell","Left hip bronze","Bell clapper","Clapper pin")
pouch=("Right hip flat","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")
bpy.context.view_layer.update()
graph=bpy.context.evaluated_depsgraph_get()
for obj in asset.objects:
    kind="Bell" if obj.name.startswith(bell) else "TalismanPouch" if obj.name.startswith(pouch) else "Character"
    copied=bpy.data.objects.new(obj.name+" export",bpy.data.meshes.new_from_object(obj.evaluated_get(graph),depsgraph=graph))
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
bpy.ops.export_scene.gltf(filepath=str(OUT/"shen-zhao-lowpoly-v3.glb"),export_format="GLB",
                         use_selection=True,export_animations=False,export_yup=True)
