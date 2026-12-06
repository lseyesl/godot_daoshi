"""Build the editable FK and skinned runtime versions of Shen Zhao V19."""
import argparse
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

project = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(project / ".agents/skills/blender-python-modeling/scripts"))
from character_rig import build_rig, rig_inventory

parser = argparse.ArgumentParser()
parser.add_argument("destination", type=Path)
args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene = bpy.context.scene
asset = bpy.data.collections["Shen Zhao | low poly"]
body = asset.objects["Shen Zhao body • fitted Human Base Meshes"]
rig_name = "Shen Zhao • FK Rig"
skins = list(asset.objects)


def smooth(a, b, x):
    t = max(0, min(1, (x-a)/(b-a)))
    return t*t*(3-2*t)


def lookup(stations, z):
    if z <= stations[0][0]:
        return stations[0][1]
    for (a, p), (b, q) in zip(stations, stations[1:]):
        if z <= b:
            return p+(q-p)*(z-a)/(b-a)
    return stations[-1][1]


def blend(a, b, amount):
    values = {name: w*(1-amount) for name,w in a.items()}
    for name,w in b.items():
        values[name] = values.get(name,0)+w*amount
    significant = sorted(((w,name) for name,w in values.items() if w>.0001),reverse=True)[:4]
    total = sum(w for w,_ in significant)
    return {name:w/total for w,name in significant}


def bone(name,head,tail,parent):
    return dict(name=name,head=head,tail=tail,parent=parent)


center = [
    bone("Root",(0,0,.004),(0,0,.185),None),
    bone("Pelvis",(0,.017,.940),(0,.012,1.094),"Root"),
    bone("Spine",(0,.012,1.094),(0,.010,1.267),"Pelvis"),
    bone("Chest",(0,.010,1.267),(0,.018,1.455),"Spine"),
    bone("Neck",(0,.018,1.455),(0,.008,1.553),"Chest"),
    bone("Head",(0,.008,1.553),(0,.004,1.720),"Neck"),
]
for side,sign in (("R",-1),("L",1)):
    clavicle=(sign*.037,.014,1.449)
    shoulder=(sign*.144,.014,1.392)
    elbow=(sign*.221,.028,1.231)
    wrist=(sign*(.349 if side=="R" else .366),.021,.925)
    knuckles=(sign*(.351 if side=="R" else .366),.011,.822)
    hip=(sign*.083,.018,.973)
    knee=(sign*.101,-.001,.548)
    ankle=(sign*.138,.027,.119)
    foot=(sign*.161,-.069,.049)
    toe=(sign*.176,-.146,.031)
    center.extend([
        bone(f"Clavicle.{side}",clavicle,shoulder,"Chest"),
        bone(f"UpperArm.{side}",shoulder,elbow,f"Clavicle.{side}"),
        bone(f"Forearm.{side}",elbow,wrist,f"UpperArm.{side}"),
        bone(f"Hand.{side}",wrist,knuckles,f"Forearm.{side}"),
        bone(f"Thigh.{side}",hip,knee,"Pelvis"),
        bone(f"Shin.{side}",knee,ankle,f"Thigh.{side}"),
        bone(f"Foot.{side}",ankle,foot,f"Shin.{side}"),
        bone(f"Toes.{side}",foot,toe,f"Foot.{side}"),
    ])
controls=[dict(item,name="CTRL-"+item["name"],
               parent="CTRL-"+item["parent"] if item["parent"] else None) for item in center]


def torso(z):
    if z>=1.505:
        return blend({"Neck":1},{"Head":1},smooth(1.515,1.567,z))
    if z>=1.387:
        return blend({"Chest":1},{"Neck":1},smooth(1.432,1.522,z))
    if z>=1.205:
        return blend({"Spine":1},{"Chest":1},smooth(1.219,1.351,z))
    return blend({"Pelvis":1},{"Spine":1},smooth(1.084,1.205,z))


def arms(x,z):
    side="L" if x>=0 else "R"
    upper=f"UpperArm.{side}"
    fore=f"Forearm.{side}"
    hand=f"Hand.{side}"
    if z<1.05:
        return blend({hand:1},{fore:1},smooth(.891,.949,z))
    if z<1.31:
        return blend({fore:1},{upper:1},smooth(1.174,1.286,z))
    return blend({f"Clavicle.{side}":1},{upper:1},
                 max(smooth(.122,.175,abs(x)),1-smooth(1.309,1.401,z)))


def legs(x,y,z):
    side="L" if x>=0 else "R"
    thigh,shin,foot,toes=[f"{name}.{side}" for name in ("Thigh","Shin","Foot","Toes")]
    if z<.093:
        return blend({toes:1},{foot:1},smooth(-.125,-.071,y))
    if z<.225:
        return blend({foot:1},{shin:1},smooth(.086,.173,z))
    if z<.751:
        return blend({shin:1},{thigh:1},smooth(.473,.612,z))
    return blend({thigh:1},{"Pelvis":1},smooth(.888,1.052,z))


def torso_arms(x,z,robe=False):
    offset = lookup(((.72,.217),(1.0,.216),(1.13,.194),(1.29,.149),(1.40,.110),(1.47,.112)),z)
    amount=smooth(offset-.018,offset+.016,abs(x))
    amount*=1-smooth(1.465,1.514,z)
    neutral = torso(min(z,1.452) if robe else z)
    return blend(neutral,arms(x,z),amount)


def weights(obj,p):
    x,y,z=p
    name=obj.name
    if obj==body:
        if z<1.015 and abs(x)<.213:
            return legs(x,y,z)
        return torso_arms(x,z)
    if name.startswith(("Full trouser","Oblique boot","Thin heel","Layered graphite")):
        return legs(x,y,z)
    if name.startswith(("Split robe","Layered side vent","Dark inset")):
        side="L" if x>=0 else "R"
        if name.endswith((" L"," R")):
            side=name[-1]
        influence=.72*(1-smooth(.55,.99,z))
        if name.startswith("Dark inset"):
            influence*=smooth(.012,.065,abs(x))
        return blend({"Pelvis":1},{f"Thigh.{side}":1},influence)
    if name.startswith("Rolled linen cuff"):
        return {f"Forearm.{name[-1]}":1}
    if name.startswith(("Main robe","Patch stitch")):
        return torso_arms(x,z,robe=True)
    if name.startswith("Inner cross-collar"):
        return torso(min(z,1.445))
    if name.startswith("Collar"):
        return {"Chest":1}
    if name.startswith(("Hair cap","Gathered low bun","Tapered side lock","Folded navy","Human base eye",
                        "Fitted iris","Upper lid","Mouth","Chin beard","Moustache","Brow")):
        return {"Head":1}
    if name.startswith(("Waist sash","Twisted front sash","Long sash","Short sash",
                        "Left bell","Left hip","Bell clapper","Clapper pin",
                        "Right hip","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")):
        return {"Pelvis":1}
    raise ValueError(f"Receipt needed for unrecognized object {name}")


def snapshot(obj):
    evaluated=obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return [evaluated.matrix_world@v.co for v in evaluated.data.vertices]


# Freeze existing rest-time mesh modifiers on this derived copy. The original
# V19 sources stay editable, and the game mesh binds at the verified density.
before={obj:snapshot(obj) for obj in skins}
for obj in skins:
    if not obj.modifiers:
        continue
    old=obj.data
    obj.data=bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    obj.modifiers.clear()
    if old.users==0:
        bpy.data.meshes.remove(old)
bpy.context.view_layer.update()
# The fully covered upper-arm faces also form a thin under-sleeve lining
# at the axilla when the coarse outer sleeve is flexed.
lining = bpy.data.materials.new("Under-sleeve • dark lining")
lining.diffuse_color = (.044,.061,.067,1)
lining.use_nodes=True
shader=lining.node_tree.nodes["Principled BSDF"]
shader.inputs["Base Color"].default_value=lining.diffuse_color
shader.inputs["Roughness"].default_value=.95
lining_slot=len(body.data.materials)
body.data.materials.append(lining)
lining_faces=0
for face in body.data.polygons:
    x,_,z=body.matrix_world@face.center
    if .109<abs(x)<.265 and 1.168<z<1.433:
        face.material_index=lining_slot
        lining_faces+=1
body.data.update()
bpy.context.view_layer.update()
bindings={obj:[weights(obj,obj.matrix_world@v.co) for v in obj.data.vertices] for obj in skins}
rig=build_rig(scene,rig_name,center+controls,bindings,influence_limit=4,preserve_volume=False)

rig.show_in_front=True
rig.data.display_type="OCTAHEDRAL"
deform=rig.data.collections.new("Deform Bones")
ctrl=rig.data.collections.new("FK Controls")
widgets=bpy.data.collections.new("Rig widget sources")
scene.collection.children.link(widgets)
widgets.hide_render=True


def widget(name,shapes):
    coords=[]
    edges=[]
    for loop in shapes:
        start=len(coords)
        coords.extend(loop)
        edges.extend((start+i,start+(i+1)%len(loop)) for i in range(len(loop)))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(coords,edges,[])
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    widgets.objects.link(obj)
    obj.hide_set(True)
    obj.hide_render=True
    return obj


def circle(radius,y=0,count=24):
    return [(radius*math.cos(i*math.tau/count), y,radius*math.sin(i*math.tau/count)) for i in range(count)]


ring=widget("WGT joint ring",[circle(1)])
plate=widget("WGT control plate",[[(-1,0,-.64),(-1,0,.64),(1,0,.64),(1,0,-.64)]])
root=widget("WGT root ground",[circle(1),[(-.23,0,.92),(0,0,1.25),(.23,0,.92)]])
for item in center:
    name=item["name"]
    bone_data=rig.data.bones[name]
    control=rig.pose.bones["CTRL-"+name]
    control.bone.use_deform=False
    deform.assign(bone_data)
    ctrl.assign(control.bone)
    control.lock_scale=(True,True,True)
    control.lock_location=(name not in ("Root","Pelvis"),)*3
    control.rotation_mode="XYZ"
    control.use_custom_shape_bone_size=False
    control.custom_shape=ring
    radius={"Root":.28,"Pelvis":.142,"Spine":.128,"Chest":.145,
            "Neck":.072,"Head":.104}.get(name,
            .050 if name.startswith(("Hand","Toes")) else .064)
    control.custom_shape_scale_xyz=(radius,)*3
    control.custom_shape_rotation_euler.z=math.pi/2
    if name=="Root":
        control.custom_shape=root
        control.custom_shape_rotation_euler=(0,0,0)
    elif name.startswith(("Hand","Foot")):
        control.custom_shape=plate
        control.custom_shape_rotation_euler=(0,0,0)
    control.bone.color.palette="THEME04" if name.endswith(".L") else "THEME01" if name.endswith(".R") else "THEME03"
    constraint=rig.pose.bones[name].constraints.new("COPY_TRANSFORMS")
    constraint.name="Follow FK control"
    constraint.target=rig
    constraint.subtarget=control.name
    constraint.owner_space=constraint.target_space="POSE"

for collection in rig.data.collections:
    if collection!=ctrl:
        collection.is_visible=False
rig["Rig scope"]="Editable FK controls in Blender; deform bones only in GLB"
rig["Hand mode"]="Hand bones rotate the complete posed palm and fingers of V19"
rig["Asset axis"]="Blender Z up, -Y forward, meter scale"
scene["Asset state"]="V20 • editable FK and skinned Godot asset"
for obj in skins:
    matrix=obj.matrix_world.copy()
    obj.parent=rig
    obj.matrix_world=matrix
bpy.context.view_layer.update()

stats=rig_inventory(skins,rig)
assert stats["weights_valid"], stats
maximum=0
for obj in skins:
    rest=snapshot(obj)
    assert len(rest)==len(before[obj]),obj.name
    maximum=max(maximum,max((a-b).length for a,b in zip(rest,before[obj])))
assert maximum<.00002,maximum
print("Weighted meshes:",len(skins),"deform bones:",len(center),"control bones:",len(controls),
      "maximum rest delta:",maximum,"covered lining faces:",lining_faces)

bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode="POSE")
active_control=rig.data.bones["CTRL-Hand.R"]
for item in rig.data.bones:
    item.select=(item==active_control)
rig.data.bones.active=active_control
review_camera=bpy.data.objects["04 Front three-quarter"]
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type!="VIEW_3D":
            continue
        space=area.spaces.active
        if space.region_3d is not None:
            space.region_3d.view_location=(0,0,.90)
            space.region_3d.view_rotation=review_camera.rotation_euler.to_quaternion()
            space.region_3d.view_distance=2.9
            space.region_3d.view_perspective="ORTHO"
        space.overlay.show_bones=True
        space.shading.color_type="MATERIAL"
args.destination.parent.mkdir(parents=True,exist_ok=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))
bpy.ops.object.mode_set(mode="OBJECT")

# Package three runtime meshes in the current disposable process. The
# saved project retains named meshes, controls and the showroom cameras.
runtime=bpy.data.collections.new("Temporary runtime export")
scene.collection.children.link(runtime)
bells=("Left bell","Left hip","Bell clapper","Clapper pin")
pouch=("Right hip","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")
groups={"Character":[],"Bell":[],"TalismanPouch":[]}
for obj in skins:
    clone=obj.copy()
    clone.data=obj.data.copy()
    runtime.objects.link(clone)
    name="Bell" if obj.name.startswith(bells) else "TalismanPouch" if obj.name.startswith(pouch) else "Character"
    groups[name].append(clone)
joined=[]
for name,objects in groups.items():
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.object.join()
    obj=bpy.context.object
    obj.name=name
    joined.append(obj)
    if name=="Character":
        for key in ("Body library","Hand credit","Hand source","Hand license","Changes"):
            obj[key]=body[key]
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
for obj in joined:
    obj.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(args.destination.with_suffix(".glb")),export_format="GLB",
                          use_selection=True,export_def_bones=True,export_animations=False,
                          export_skins=True,export_all_influences=False,export_extras=True)
summary={"weighted_meshes":len(skins),"deform_bones":len(center),"control_bones":len(controls),
         "maximum_rest_delta_m":maximum,"covered_lining_faces":lining_faces,"weights_valid":stats["weights_valid"]}
args.destination.with_name("rig-verification.json").write_text(json.dumps(summary,indent=2)+"\n")
