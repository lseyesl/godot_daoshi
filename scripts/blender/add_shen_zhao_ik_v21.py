"""Extend the existing V20 FK rig with independent hand and foot IK."""
import argparse
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

parser = argparse.ArgumentParser()
parser.add_argument("destination", type=Path)
args = parser.parse_args(sys.argv[sys.argv.index("--")+1:])
scene=bpy.context.scene
rig=bpy.data.objects["Shen Zhao • FK Rig"]
asset=bpy.data.collections["Shen Zhao | low poly"]
all_meshes=list(asset.objects)
settings="CTRL-Root"
definitions=[]
for side in ("R","L"):
    for chain,upper,lower,end,pole,base in (
        ("Leg","Thigh","Shin","Foot","Knee","Pelvis"),
        ("Arm","UpperArm","Forearm","Hand","Elbow",f"Clavicle.{side}"),
    ):
        definitions.append(dict(side=side,kind=chain,upper=f"{upper}.{side}",lower=f"{lower}.{side}",
            end=f"{end}.{side}",base=base,effector=f"IK-{end}.{side}",pole=f"IK-{pole}.{side}",
            switch=f"{chain}_{side}_IK",toe=f"Toes.{side}" if chain=="Leg" else None))


def origins():
    dep=bpy.context.evaluated_depsgraph_get()
    evaluated=rig.evaluated_get(dep)
    return {b.name:b.matrix.copy() for b in evaluated.pose.bones if b.bone.use_deform}


def points(obj):
    e=obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return [e.matrix_world@v.co for v in e.data.vertices]


baseline=origins()
rest={obj:points(obj) for obj in all_meshes}
if bpy.context.mode!="OBJECT":
    bpy.ops.object.mode_set(mode="OBJECT")
bpy.context.view_layer.objects.active=rig
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
edit=rig.data.edit_bones

for item in definitions:
    a=edit[item["upper"]].head.copy()
    b=edit[item["lower"]].head.copy()
    c=edit[item["end"]].head.copy()
    reach=(c-a).normalized()
    bend=b-(a+reach*(b-a).dot(reach))
    if bend.length<.002:
        raise ValueError(f"Unable to identify rest bend for {item['kind']} {item['side']}")
    pole_pos=b+bend.normalized()*(.40 if item["kind"]=="Leg" else .29)
    chain_names=[item["upper"],item["lower"],item["end"]]
    if item["toe"]:
        chain_names.append(item["toe"])
    parent=edit[item["base"]]
    for name in chain_names:
        old=edit[name]
        mech=edit.new("MCH-IK-"+name)
        mech.head=old.head.copy()
        mech.tail=old.tail.copy()
        mech.roll=old.roll
        mech.parent=parent
        mech.use_deform=False
        if parent.name.startswith("MCH-IK") and (mech.head-parent.tail).length<.0001:
            mech.use_connect=True
        parent=mech
    original=edit[item["end"]]
    goal=edit.new(item["effector"])
    goal.head=original.head.copy()
    goal.tail=original.tail.copy()
    goal.roll=original.roll
    goal.parent=edit[settings]
    goal.use_deform=False
    pole=edit.new(item["pole"])
    pole.head=pole_pos
    pole.tail=pole_pos+Vector((0,0,.075))
    pole.parent=edit[settings]
    pole.use_deform=False
bpy.ops.object.mode_set(mode="OBJECT")
iktargets=rig.data.collections.new("IK Controls")
ikmech=rig.data.collections.new("IK Mechanisms")
ikmech.is_visible=False
widgets=bpy.data.collections["Rig widget sources"]


def make_widget(name,coords,faces=None):
    data=bpy.data.meshes.new(name)
    edges=[(i,(i+1)%len(coords)) for i in range(len(coords))] if faces is None else faces
    data.from_pydata(coords,edges,[])
    obj=bpy.data.objects.new(name,data)
    widgets.objects.link(obj)
    obj.hide_set(True)
    obj.hide_render=True
    return obj


diamond=make_widget("WGT IK pole",[(0,0,.86),(.75,0,0),(0,0,-.86),(-.75,0,0)])
hand_shape=make_widget("WGT IK hand",[(-1,-.63,0),(1,-.63,0),(1,1.3,0),(-1,1.3,0)])
foot_shape=make_widget("WGT IK foot",[(-.75,-.65,0),(.75,-.65,0),(.86,1.78,0),(-.86,1.78,0)])


def influence(constraint,key):
    driver=constraint.driver_add("influence").driver
    driver.type="SCRIPTED"
    variable=driver.variables.new()
    variable.name="switch"
    variable.type="SINGLE_PROP"
    variable.targets[0].id=rig
    variable.targets[0].data_path=f'pose.bones["{settings}"]["{key}"]'
    driver.expression="switch"


def update():
    rig.update_tag(refresh={"OBJECT"})
    bpy.context.view_layer.update()


root=rig.pose.bones[settings]
for item in definitions:
    key=item["switch"]
    root[key]=0
    root.id_properties_ui(key).update(min=0,max=1,soft_min=0,soft_max=1,
              description=f"{item['kind']} {item['side']}: 0 = FK, 1 = IK. Match controls before switching a posed limb.")
    chain=[item["upper"],item["lower"],item["end"]]
    if item["toe"]:
        chain.append(item["toe"])
    for name in chain:
        mech=rig.pose.bones["MCH-IK-"+name]
        mech.ik_stretch=0
        ikmech.assign(mech.bone)
        link=rig.pose.bones[name].constraints.new("COPY_TRANSFORMS")
        link.name="Use IK when enabled"
        link.target=rig
        link.subtarget=mech.name
        link.target_space=link.owner_space="POSE"
        link.influence=0
        influence(link,key)
    for name in (item["effector"],item["pole"]):
        p=rig.pose.bones[name]
        iktargets.assign(p.bone)
        p.bone.color.palette="THEME04" if item["side"]=="L" else "THEME01"
        p.rotation_mode="XYZ"
        p.lock_scale=(True,)*3
        p.lock_rotation=(name==item["pole"],)*3
        p.use_custom_shape_bone_size=False
        p.custom_shape=diamond if name==item["pole"] else foot_shape if item["kind"]=="Leg" else hand_shape
        size=.035 if name==item["pole"] else .078 if item["kind"]=="Leg" else .061
        p.custom_shape_scale_xyz=(size,)*3

    lower=rig.pose.bones["MCH-IK-"+item["lower"]]
    solve=lower.constraints.new("IK")
    solve.name="Two-bone IK"
    solve.target=rig
    solve.subtarget=item["effector"]
    solve.pole_target=rig
    solve.pole_subtarget=item["pole"]
    solve.chain_count=2
    solve.use_stretch=False
    solve.iterations=128
    end=rig.pose.bones["MCH-IK-"+item["end"]]
    orient=end.constraints.new("COPY_ROTATION")
    orient.name="Goal orientation"
    orient.target=rig
    orient.subtarget=item["effector"]
    orient.owner_space=orient.target_space="POSE"
    if item["toe"]:
        toe=rig.pose.bones["MCH-IK-"+item["toe"]]
        follow=toe.constraints.new("COPY_ROTATION")
        follow.target=rig
        follow.subtarget="CTRL-"+item["toe"]
        follow.owner_space=follow.target_space="LOCAL"

    # Rest bend places the pole in the original plane; find the solver's
    # roll convention for this chain with fixed endpoints and pole.
    joint=baseline[item["lower"]].translation
    def error(angle):
        solve.pole_angle=angle
        bpy.context.view_layer.update()
        solved=rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        return (solved.pose.bones[lower.name].head-joint).length
    angle=min((math.radians(a) for a in range(-180,180,10)),key=error)
    for step in (1,.1,.01):
        angle=min((angle+math.radians(step*j) for j in range(-10,11)),key=error)
    error(angle)

# Restore FK after checking each chain can reproduce the bound rest pose.
base_delta={}
for item in definitions:
    root[item["switch"]]=1
    update()
    activated=origins()
    for name in (item["upper"],item["lower"],item["end"]):
        delta=(activated[name].translation-baseline[name].translation).length
        base_delta[name]=delta
        if delta>.001:
            raise ValueError(f"Rest IK joint moved by {delta:.5f} m: {name}")
    root[item["switch"]]=0
update()
rest_delta=max(max((p-q).length for p,q in zip(points(obj),before)) for obj,before in rest.items())
assert rest_delta<.00002,rest_delta
rig["Rig scope"]="Independent FK/IK switches on CTRL-Root. 0=FK, 1=IK. Goal and pole controls live in IK Controls."
scene["Asset state"]="V21 • four-limb FK and IK"
bpy.ops.object.mode_set(mode="POSE")
active=rig.data.bones["IK-Foot.R"]
for b in rig.data.bones:
    b.select=(b==active)
rig.data.bones.active=active
args.destination.parent.mkdir(parents=True,exist_ok=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))
bpy.ops.object.mode_set(mode="OBJECT")

# Export only the rest deform hierarchy in the disposable publishing scene.
runtime=bpy.data.collections.new("Temporary runtime export")
scene.collection.children.link(runtime)
bells=("Left bell","Left hip","Bell clapper","Clapper pin")
pouch=("Right hip","Pouch","Visible talisman","Simple charm","Cinnabar","Tied cord")
groups={"Character":[],"Bell":[],"TalismanPouch":[]}
for obj in all_meshes:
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
        body=next(o for o in all_meshes if o.name.startswith("Shen Zhao body"))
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
record={"rest_ik_joint_delta_m":base_delta,"fk_rest_mesh_delta_m":rest_delta,"switches":[d["switch"] for d in definitions]}
args.destination.with_name("ik-verification.json").write_text(json.dumps(record,indent=2)+"\n")
print(record)
