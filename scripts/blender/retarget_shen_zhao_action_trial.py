"""Trial transfer of the installed action library onto the current Shen Zhao mesh."""

from pathlib import Path
import json
import statistics
import sys

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1 :]
library_path, catalog_path, output_path = map(Path, args)
if bpy.data.filepath and output_path.resolve() == Path(bpy.data.filepath).resolve():
    raise ValueError("Use a separate output file for the retarget trial")
output_path.parent.mkdir(parents=True, exist_ok=True)
catalog = json.loads(catalog_path.read_text())
selected = ("walk", "run", "fast_run")
scene = bpy.context.scene
if bpy.context.mode != "OBJECT":
    bpy.ops.object.mode_set(mode="OBJECT")
original = bpy.data.objects["Shen Zhao • FK Rig"]
asset = bpy.data.collections["Shen Zhao | low poly"]
with bpy.data.libraries.load(str(library_path), link=False) as (source, data):
    data.objects = [catalog["rig"]]
    data.actions = [catalog["clips"][clip]["action"] for clip in selected]
source = data.objects[0]
source.name = "Motion source"
scene.collection.objects.link(source)
source.hide_render = True
actions = dict(zip(selected, data.actions))
runtime = original.copy()
runtime.data = original.data.copy()
runtime.name = "Shen Zhao Retarget Trial"
runtime.animation_data_clear()
scene.collection.objects.link(runtime)
for bone in runtime.pose.bones:
    for constraint in list(bone.constraints):
        bone.constraints.remove(constraint)
bpy.ops.object.select_all(action="DESELECT")
runtime.select_set(True)
bpy.context.view_layer.objects.active = runtime
bpy.ops.object.mode_set(mode="EDIT")
for bone in list(runtime.data.edit_bones):
    if not bone.use_deform:
        runtime.data.edit_bones.remove(bone)
bpy.ops.object.mode_set(mode="OBJECT")
for mesh in asset.objects:
    world = mesh.matrix_world.copy()
    mesh.parent = runtime
    mesh.matrix_world = world
    for modifier in mesh.modifiers:
        if modifier.type == "ARMATURE":
            modifier.object = runtime
bpy.data.objects.remove(original, do_unlink=True)
bpy.context.view_layer.update()

mapping = {
    "Pelvis": "Hips",
    "Spine": "Spine",
    "Chest": "Spine2",
    "Neck": "Neck",
    "Head": "Head",
}
aligned = set()
for suffix, side in (("L", "Left"), ("R", "Right")):
    for destination, origin in (
        ("Clavicle", "Shoulder"),
        ("UpperArm", "Arm"),
        ("Forearm", "ForeArm"),
        ("Hand", "Hand"),
        ("Thigh", "UpLeg"),
        ("Shin", "Leg"),
        ("Foot", "Foot"),
        ("Toes", "ToeBase"),
    ):
        name = f"{destination}.{suffix}"
        mapping[name] = side + origin
        if destination in ("UpperArm", "Forearm", "Hand", "Thigh", "Shin"):
            aligned.add(name)
mapping = {name: "mixamorig:" + src for name, src in mapping.items()}
source_rs = {
    t: (source.matrix_world @ source.data.bones[o].matrix_local).to_quaternion()
    for t, o in mapping.items()
}
axis = Vector((0, 1, 0))
offsets = {}
for t, q in source_rs.items():
    rest = runtime.data.bones[t].matrix_local.to_quaternion()
    correction = (
        (rest @ axis).rotation_difference(q @ axis)
        if t in aligned
        else Matrix.Identity(3).to_quaternion()
    )
    offsets[t] = q.inverted() @ correction @ rest
source_hips = source.matrix_world @ source.data.bones[mapping["Pelvis"]].head_local
scale = sum(runtime.data.bones[n].length for n in ("Thigh.L", "Shin.L")) / (
    sum(source.data.bones[mapping[n]].length for n in ("Thigh.L", "Shin.L"))
    * source.matrix_world.to_scale().x
)
boots = {
    s: [
        asset.objects[f"{prefix} {s}"]
        for prefix in ("Oblique boot", "Thin heel and sole")
    ]
    for s in ("R", "L")
}
anim = runtime.animation_data_create()
report = {}
trials = {}
scene.render.fps = 60
scene.render.fps_base = 1


def sole_height(objects, dg):
    return min(
        (evaluated.matrix_world @ vertex.co).z
        for ob in objects
        for evaluated in [ob.evaluated_get(dg)]
        for vertex in evaluated.data.vertices
    )


for clip in selected:
    src = actions[clip]
    source.animation_data.action = src
    if hasattr(src, "slots") and len(src.slots):
        source.animation_data.action_slot = src.slots[0]
    anim.action = None
    rule = catalog["clips"][clip]
    begin, end = rule["frame_start"], rule["frame_end"]
    poses, contacts = [], []
    for frame in range(begin, end + 1):
        scene.frame_set(frame)
        matrices, source_heights = {}, {}
        for bone in runtime.pose.bones:
            name = bone.name
            bone.rotation_mode = "QUATERNION"
            rest = bone.bone.matrix_local
            local = (
                rest
                if not bone.parent
                else matrices[bone.parent.name]
                @ bone.parent.bone.matrix_local.inverted()
                @ rest
            )
            if name == "Root":
                matrices[name] = local
            else:
                source_bone = source.pose.bones[mapping[name]]
                posed = source.matrix_world @ source_bone.matrix
                point = local.translation
                if name == "Pelvis":
                    point = point + (posed.translation - source_hips) * scale
                rotation = posed.to_quaternion() @ offsets[name]
                matrices[name] = Matrix.LocRotScale(point, rotation, None)
                if name.startswith("Foot."):
                    source_heights[name[-1]] = posed.translation.z
            bone.matrix = matrices[name]
            bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        contact = {side: sole_height(objects, dg) for side, objects in boots.items()}
        poses.append(matrices)
        contacts.append((source_heights, contact))

    floor_samples = [
        height
        for source_h, target_h in contacts
        for side, height in target_h.items()
        if source_h[side] < 0.118
        and source_h[side] <= source_h["R" if side == "L" else "L"] + 0.022
    ]
    floor = statistics.median(floor_samples)
    action = bpy.data.actions.new("Trial " + src.name)
    action.use_fake_user = True
    anim.action = action
    previous = {}
    for frame, mats in enumerate(poses, begin):
        for name, matrix in mats.items():
            if name != "Root":
                matrix.translation.z -= floor
        for bone in runtime.pose.bones:
            kwargs = {}
            if bone.parent:
                kwargs = {
                    "parent_matrix": mats[bone.parent.name],
                    "parent_matrix_local": bone.parent.bone.matrix_local,
                }
            matrix = bone.bone.convert_local_to_pose(
                mats[bone.name], bone.bone.matrix_local, invert=True, **kwargs
            )
            loc, rot, _ = matrix.decompose()
            if bone.name in previous and previous[bone.name].dot(rot) < 0:
                rot.negate()
            previous[bone.name] = rot.copy()
            bone.location = loc
            bone.rotation_quaternion = rot
            bone.scale = (1, 1, 1)
            bone.keyframe_insert(data_path="location", frame=frame)
            bone.keyframe_insert(data_path="rotation_quaternion", frame=frame)
    for fcurve in action.fcurves:
        for key in fcurve.keyframe_points:
            key.interpolation = "LINEAR"
    # Keep the original first and last sample to expose any seam, not artificially flatten it.
    seam = max(
        (poses[0][name].translation - poses[-1][name].translation).length
        for name in poses[0]
    )
    ankle_widths = [
        mat["Foot.L"].translation.x - mat["Foot.R"].translation.x for mat in poses
    ]
    report[clip] = {
        "source_action": src.name,
        "bone_mapping": len(mapping),
        "source_fps": 60,
        "frame_range": [begin, end],
        "seconds": (end - begin) / 60,
        "median_ground_offset_cm": 100 * floor,
        "support_min_cm": 100 * (min(floor_samples) - floor),
        "support_max_cm": 100 * (max(floor_samples) - floor),
        "global_min_sole_cm": 100 * (min(min(c[1].values()) for c in contacts) - floor),
        "min_ankle_spacing_cm": 100 * min(ankle_widths),
        "endpoint_pos_error_cm": 100 * seam,
    }
    trials[clip] = action

anim.action = trials["walk"]
scene.frame_start = 1
scene.frame_end = catalog["clips"]["walk"]["frame_end"]
scene.frame_set(1)
scene["Retarget motions"] = json.dumps({key: act.name for key, act in trials.items()})
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
output_path.with_suffix(".json").write_text(json.dumps(report, indent=2) + "\n")
print(json.dumps(report, indent=2))
