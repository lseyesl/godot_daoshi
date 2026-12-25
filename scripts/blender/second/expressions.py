"""Blender CLI. Add the project channels to editable V07 characters, export and reread."""
import sys, json, re
from pathlib import Path
import bpy as B
import numpy as np

here = Path(__file__).resolve().parent
sys.path[:0] = [str(here), str(here.parent/"recast")]
from profiles import P
from likeness import sculpt
from studio import shoot, load

root = Path(".local/recast").resolve()
work = root/"v08"
out = work/"models"
keys = np.load(work/"keys.npz")
idx = np.load(work/"index.npy")
src = np.load(root/"body.npz")["bind"]
channels = keys["names"].tolist()
assert len(channels) == 24

def axes(a):
    return a[..., [0,2,1]] * np.array([1,-1,1], "f")

def coords(mesh):
    a = np.empty(len(mesh.vertices)*3, "f")
    mesh.vertices.foreach_get("co", a)
    return a.reshape(-1,3)

def details(mesh,key,p,unit,base):
    # UV offsets measured on the V07 384px orthographic face crop, in pixels.
    mouth = {"trader":-11,"embroiderer":14,"paper-artisan":8,"scholar":6,
             "temple-keeper":11,"elder":3,"keeper":-2}.get(key,0)
    scale = unit*max(146,2.65*(p.chin-p.eye))/384
    center = (p.sole-(p.eye+p.chin)*.5+18)*unit
    x,y,z = base[idx].T
    row = (center-z)/scale+192
    col = abs(x)/scale
    groups = dict(zip(keys["group_names"],keys["groups"]))
    lip = np.median(row[groups["upper_lip"]>.5])
    eye = np.median(row[groups["pupils"]>.5])
    # Keep painted pupils on eyeballs, away from the closing lids.
    band = np.clip((17-abs(row-eye))/11,0,1)*np.clip((24-abs(col-41))/10,0,1)
    shift = np.where(row<eye,-5.,8.)*band*(groups["eyes"]<.5)
    shift += mouth*np.clip((40-abs(row-lip))/31,0,1)*np.clip((53-col)/21,0,1)
    correction = np.zeros(len(base),"f")
    correction[idx] = shift*(y<-.065)*scale/unit/1024
    loops = np.empty(len(mesh.loops),np.int32)
    mesh.loops.foreach_get("vertex_index",loops)
    uv = mesh.uv_layers.active.data
    arr = np.empty((len(loops),2),"f")
    uv.foreach_get("uv",arr.ravel())
    arr[:,1] -= correction[loops]
    uv.foreach_set("uv",arr.ravel())
    # The projection includes a painted pupil. Give the eyeball its own iris
    # so the lid can slide in front of it, even on the squinting portraits.
    eye_mask = groups["eyes"]>.5
    ex,ey,ez = keys["vertices"][eye_mask].T
    radius = np.hypot(abs(ex)-.03085,ey-.3031)
    color = np.tile([.34,.255,.19],(len(ex),1))
    color[radius<.006] = [.046,.021,.010]
    color[radius<.0036] = [.005,.003,.002]
    glint = np.exp(-((ex-np.sign(ex)*.03085+.002)**2+(ey-.3048)**2)/.000002)
    color += glint[:,None]*.58
    layer = mesh.color_attributes["Skin"].data
    for i,rgb in zip(idx[eye_mask],color):
        layer[int(i)].color = (*rgb,1)
    eye_faces = np.zeros(len(base),bool)
    eye_faces[idx[eye_mask]] = True
    for i in np.flatnonzero(eye_faces[loops].reshape(-1,4).all(1)):
        mesh.polygons[int(i)].material_index = 1
    for label,color,parts in [
        ("Mouth",(.064,.012,.009),["mouth_sock","gums","tongue"]),
        ("Ivory",(.47,.36,.26),["teeth"])]:
        mat = B.data.materials.new(label)
        mat.diffuse_color = (*color,1)
        mat.use_nodes = True
        mat.node_tree.nodes.get("Principled BSDF").inputs[0].default_value = (*color,1)
        mesh.materials.append(mat)
        mask = np.zeros(len(base),bool)
        mask[idx] = np.maximum.reduce([groups[g] for g in parts])>.5
        faces = mask[loops].reshape(-1,4).sum(1)>=3
        for i in np.flatnonzero(faces):
            mesh.polygons[int(i)].material_index = len(mesh.materials)-1

def build(key,p):
    B.ops.wm.open_mainfile(filepath=str(root/"v07/models"/(key+".blend")),load_ui=False,use_scripts=False)
    ob = B.data.objects["Body"]
    ob.name = "InnkeeperFace" if key=="keeper" else "SpiritFace"
    mesh = ob.data
    base = coords(mesh)
    assert len(base) == len(src) and not mesh.shape_keys
    unit = p.height/(p.sole-p.skull)
    k = p.height/1.71
    def warp(a):
        q = a.copy()
        q[:,0] *= p.radius*unit/.091
        q[:,1] = (q[:,1]+.002)*k
        q[:,2] = (p.sole-np.interp(a[:,2],[1.395,1.48,1.545,1.605,1.709],
                    [p.neck+23,p.chin,(p.chin+p.eye)*.5,p.eye,p.skull]))*unit
        return sculpt(a,q,k,key)
    rest = axes(src[idx])
    neutral = warp(rest)
    fade = np.clip((rest[:,2]-1.42)/.055,0,1)[:,None]
    moves = [(warp(rest+axes(d))-neutral)*fade for d in keys["deltas"]]
    details(mesh,key,p,unit,base)
    # Join matching facial hair into the driven mesh, with stable jaw anchors.
    extras = [o for o in B.context.scene.objects if o.name.split(".")[0] in ("Whisker","Beard","Chin tuft")]
    anchors = []
    if extras:
        B.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        B.context.view_layer.objects.active = ob
        for part in extras:
            part.select_set(True)
            part.data.uv_layers.active.name = mesh.uv_layers.active.name
            part.vertex_groups.new(name="Visible").add(list(range(len(part.data.vertices))),1,"REPLACE")
            points = coords(part.data)
            mask = (keys["groups"][list(keys["group_names"]).index("skin_exterior")]>.5)
            if key=="keeper":
                anchor = points[np.argmax(points[:,2])]
            else:
                anchor = np.array([0,-.133*k,(p.sole-p.chin+6)*unit])
            nearest = np.argmin(np.linalg.norm(base[idx]-anchor,axis=1)+~mask)
            anchors.extend([nearest]*len(points))
        B.ops.object.join()
        base = coords(mesh)
        for i in range(len(src),len(base)):
            mesh.color_attributes["Skin"].data[i].color = (1,1,1,1)
    def add(ids, points):
        ob.shape_key_add(name="Basis",from_mix=False)
        for name,delta in zip(channels,moves):
            target = points.copy()
            use = ids>=0
            target[use] += delta[ids[use]]
            block = ob.shape_key_add(name=name,from_mix=False)
            block.data.foreach_set("co",target.ravel())
            block.value = 0
    ids = np.full(len(base),-1,np.int32)
    ids[idx] = np.arange(len(idx))
    if anchors:
        ids[len(src):] = anchors
    add(ids,base)
    B.context.preferences.filepaths.save_version=0
    B.ops.wm.save_as_mainfile(filepath=str(out/(key+".blend")),compress=True)
    ob.shape_key_clear()
    attr = mesh.attributes.new("head_index","INT","POINT")
    attr.data.foreach_set("value",ids)
    B.context.view_layer.objects.active = ob
    B.ops.object.modifier_move_up(modifier="Clothing coverage")
    B.ops.object.modifier_apply(modifier="Clothing coverage")
    mesh = ob.data
    ids = np.empty(len(mesh.vertices),np.int32)
    attr = mesh.attributes["head_index"]
    attr.data.foreach_get("value",ids)
    mesh.attributes.remove(attr)
    add(ids,coords(mesh))
    B.ops.export_scene.gltf(filepath=str(out/(key+".glb")),export_format="GLB",
        export_animations=False,export_morph=True,export_morph_normal=True)

def preview(key,p):
    load(out/(key+".glb"))
    face = next(o for o in B.context.scene.objects if o.type=="MESH" and o.data.shape_keys)
    blocks = face.data.shape_keys.key_blocks
    assert list(blocks.keys())[1:] == channels
    assert all(abs(b.value)<1e-6 for b in list(blocks)[1:])
    source = Path("prototypes/gui_deng_town/scripts/characters/innkeeper_expressions.gd").read_text(encoding="utf8")
    presets = {name:json.loads(re.sub(r'(?<!\d)\.(\d)',r'0.\1',re.sub(r'(\d)\.(?!\d)',r'\1.0',values)))
               for name,values in re.findall(r'"(\w+)": (\{[^{}]*\})',source)}
    presets.update(blink={"eyes_closed":1},speech={"jaw_drop":.73,"pucker":.3})
    assert len(presets)==9
    unit = p.height/(p.sole-p.skull)
    center = (0,0,(p.sole-(p.eye+p.chin)*.5+18)*unit)
    size = unit*max(146,2.65*(p.chin-p.eye))
    shoot(work/(key+"-neutral.png"),center,size,0,384)
    sc = B.context.scene
    for name,values in presets.items():
        if name=="neutral":
            continue
        for channel in channels:
            blocks[channel].value = values.get(channel,values.get(channel[:-2],0))
        sc.render.filepath = str(work/(key+"-"+name+".png"))
        B.ops.render.render(write_still=True)

for key in sys.argv[sys.argv.index("--")+1:]:
    p=P[key]
    if key=="trader":
        p=p._replace(sole=1003,chin=184)
    build(key,p)
    preview(key,p)
