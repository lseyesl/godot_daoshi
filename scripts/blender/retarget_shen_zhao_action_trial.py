"""Trial transfer of the installed action library onto the current Shen Zhao mesh."""

import argparse
from pathlib import Path
import json
import statistics
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("library_path", type=Path)
parser.add_argument("catalog_path", type=Path)
parser.add_argument("output_path", type=Path)
parser.add_argument("--clip", choices=("walk", "run", "fast_run"))
parser.add_argument("--fit-shoulders", action="store_true")
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
if args.fit_shoulders and args.clip not in {"walk", "run"}:
    parser.error("--fit-shoulders requires the production walk or run clip")
library_path, catalog_path, output_path = args.library_path, args.catalog_path, args.output_path
if bpy.data.filepath and output_path.resolve() == Path(bpy.data.filepath).resolve():
    raise ValueError("Use a separate output file for the retarget trial")
output_path.parent.mkdir(parents=True, exist_ok=True)
catalog = json.loads(catalog_path.read_text())
selected = (args.clip,) if args.clip else ("walk", "run", "fast_run")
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


def fit_shoulders(poses, skeleton):
    """Center the clip's clavicle swing on the fitted shoulder of this character."""
    chest_rest = skeleton.bones["Chest"].matrix_local
    metrics = {}
    for side in ("R", "L"):
        clavicle, upper_arm, forearm, hand = (f"{part}.{side}" for part in (
            "Clavicle", "UpperArm", "Forearm", "Hand"
        ))
        clavicle_rest = skeleton.bones[clavicle].matrix_local
        shoulder_rest = skeleton.bones[upper_arm].head_local
        shoulder_on_clavicle = clavicle_rest.inverted() @ shoulder_rest
        shoulder_on_chest = chest_rest.inverted() @ shoulder_rest
        neutral = (chest_rest.inverted() @ clavicle_rest).to_quaternion()
        motion = [(frame["Chest"].inverted() @ frame[clavicle]).to_quaternion()
                  for frame in poses]
        # Ignore the duplicated loop endpoint when measuring the clip's neutral.
        reference = motion[0]
        aligned = [q if reference.dot(q) >= 0 else -q for q in motion[:-1]]
        center = Quaternion(tuple(sum(q[i] for q in aligned) for i in range(4))).normalized()
        recenter = neutral @ center.inverted()
        before, after = [], []
        for frame, orientation in zip(poses, motion):
            chest = frame["Chest"]
            anchor = chest @ shoulder_on_chest
            previous = frame[upper_arm].translation.copy()
            clavicle_rotation = chest.to_quaternion() @ recenter @ orientation
            frame[clavicle] = Matrix.LocRotScale(frame[clavicle].translation, clavicle_rotation, None)
            fitted = frame[clavicle] @ shoulder_on_clavicle
            shift = fitted - previous
            # Carry the mapped arm trajectory with its shoulder. The arm
            # rotations and distances between its joints remain source-driven.
            for name in (upper_arm, forearm, hand):
                frame[name].translation += shift
            before.append((previous - anchor).length)
            after.append((fitted - anchor).length)
        metrics[side] = {
            "max_neutral_distance_before_m": max(before),
            "max_neutral_distance_after_m": max(after),
            "mean_neutral_distance_before_m": statistics.mean(before),
            "mean_neutral_distance_after_m": statistics.mean(after),
        }
    return metrics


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

    shoulder_fit = fit_shoulders(poses, runtime.data) if args.fit_shoulders else None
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
    if shoulder_fit is not None:
        report[clip]["shoulder_fit"] = shoulder_fit
    trials[clip] = action

preview = selected[0]
anim.action = trials[preview]
scene.frame_start = catalog["clips"][preview]["frame_start"]
scene.frame_end = catalog["clips"][preview]["frame_end"]
scene.frame_set(scene.frame_start)
scene["Retarget motions"] = json.dumps({key: act.name for key, act in trials.items()})
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(output_path))
output_path.with_suffix(".json").write_text(json.dumps(report, indent=2) + "\n")
print(json.dumps(report, indent=2))
