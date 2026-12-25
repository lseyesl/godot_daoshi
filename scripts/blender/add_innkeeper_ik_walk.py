"""Install reversible four-limb IK and retarget continuous-action/A_walk."""

import argparse
import json
import math
import statistics
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

PROJECT = Path(__file__).resolve().parents[2]
ASSETS = PROJECT / ".agents/skills/continuous-action/assets"
SOURCE = PROJECT / "art/characters/innkeeper_ghost/rig_v01/innkeeper-ghost-rigged.blend"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("output", type=Path)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
args.output.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
scene = bpy.context.scene
rig = bpy.data.objects["Innkeeper_FK"]
original_names = [b.name for b in rig.data.bones]
meshes = [o for o in scene.objects if o.type == "MESH" and o.parent == rig]
shoe = {
    side: next(
        o
        for o in meshes
        if o.name.startswith("Low cloth shoe") and o.name.endswith(suffix)
    )
    for side, suffix in (("Left", ".L"), ("Right", ".R"))
}
rests = {b.name: b.matrix_local.copy() for b in rig.data.bones}
limbs = []
for side in ("Left", "Right"):
    for kind, chain, parent, pole_name in (
        ("Leg", ("UpperLeg", "LowerLeg", "Foot"), "Hips", "Knee"),
        ("Arm", ("UpperArm", "LowerArm", "Hand"), side + "Shoulder", "Elbow"),
    ):
        names = tuple(side + part for part in chain)
        limbs.append(
            dict(
                side=side,
                kind=kind,
                names=names,
                parent=parent,
                goal="IK_" + names[-1],
                pole=f"IK_{side}{pole_name}",
                switch=f"{side}{kind}IK",
            )
        )


def activate():
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig


def update():
    rig.update_tag(refresh={"OBJECT"})
    bpy.context.view_layer.update()


activate()
bpy.ops.object.mode_set(mode="EDIT")
edit = rig.data.edit_bones
for item in limbs:
    names = item["names"]
    a, b, c = [edit[name].head.copy() for name in names]
    reach = (c - a).normalized()
    bend = b - (a + reach * (b - a).dot(reach))
    if bend.length < 0.001:
        raise ValueError(f"Cannot establish limb plane for {names}")
    parent = edit[item["parent"]]
    for name in names:
        source = edit[name]
        follow = edit.new("MCH_" + name)
        follow.head, follow.tail, follow.roll = source.head, source.tail, source.roll
        follow.parent = parent
        follow.use_deform = False
        follow.use_connect = (follow.head - parent.tail).length < 0.00001
        parent = follow
    tip = edit[names[-1]]
    goal = edit.new(item["goal"])
    goal.head, goal.tail, goal.roll = tip.head, tip.tail, tip.roll
    goal.parent = edit["Root"]
    goal.use_deform = False
    pole = edit.new(item["pole"])
    pole.head = b + bend.normalized() * (0.44 if item["kind"] == "Leg" else 0.30)
    pole.tail = pole.head + Vector((0, 0, 0.075))
    pole.parent = edit["Root"]
    pole.use_deform = False
bpy.ops.object.mode_set(mode="OBJECT")
ik_group = rig.data.collections.new("IK controls")
mch_group = rig.data.collections.new("IK mechanics")
mch_group.is_visible = False
widgets = bpy.data.collections.new("IK control shapes")
scene.collection.children.link(widgets)
widgets.hide_render = True


def widget(name, coords):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(
        coords, [(i, (i + 1) % len(coords)) for i in range(len(coords))], []
    )
    obj = bpy.data.objects.new(name, mesh)
    widgets.objects.link(obj)
    obj.hide_set(True)
    return obj


diamond = widget("IK pole diamond", [(-1, 0, 0), (0, 0, -1), (1, 0, 0), (0, 0, 1)])
foot_shape = widget(
    "IK foot outline",
    [(-0.65, -0.55, 0), (0.65, -0.55, 0), (0.85, 1.65, 0), (-0.85, 1.65, 0)],
)
hand_shape = widget(
    "IK hand outline", [(-1, -0.65, 0), (1, -0.65, 0), (1, 1.2, 0), (-1, 1.2, 0)]
)
root = rig.pose.bones["Root"]
rest_issues = {}
target_trials = {}
for item in limbs:
    key, names = item["switch"], item["names"]
    upper, lower, tip = names
    root[key] = 0.0
    root.id_properties_ui(key).update(
        min=0,
        max=1,
        soft_min=0,
        soft_max=1,
        description="0 = FK, 1 = IK. Match the current pose before switching.",
    )
    for name in names:
        mech = rig.pose.bones["MCH_" + name]
        mech.ik_stretch = 0
        mch_group.assign(mech.bone)
        con = rig.pose.bones[name].constraints.new("COPY_TRANSFORMS")
        con.name = key
        con.target = rig
        con.subtarget = mech.name
        con.target_space = con.owner_space = "POSE"
        driver = con.driver_add("influence").driver
        variable = driver.variables.new()
        variable.name = "switch"
        variable.type = "SINGLE_PROP"
        variable.targets[0].id = rig
        variable.targets[0].data_path = f'pose.bones["Root"]["{key}"]'
        driver.expression = "switch"
    for keyname in ("goal", "pole"):
        control = rig.pose.bones[item[keyname]]
        ik_group.assign(control.bone)
        control.bone.color.palette = "THEME04" if item["side"] == "Left" else "THEME01"
        control.rotation_mode = "QUATERNION"
        control.lock_scale = (True,) * 3
        control.custom_shape = (
            diamond
            if keyname == "pole"
            else (foot_shape if item["kind"] == "Leg" else hand_shape)
        )
        control.use_custom_shape_bone_size = False
        control.custom_shape_scale_xyz = ((0.035 if keyname == "pole" else 0.069),) * 3
    solve = rig.pose.bones["MCH_" + lower].constraints.new("IK")
    solve.name = "Two-bone IK"
    solve.target, solve.subtarget = rig, item["goal"]
    solve.pole_target, solve.pole_subtarget = rig, item["pole"]
    solve.chain_count, solve.iterations, solve.use_stretch = 2, 128, False
    orient = rig.pose.bones["MCH_" + tip].constraints.new("COPY_ROTATION")
    orient.target, orient.subtarget = rig, item["goal"]
    orient.target_space = orient.owner_space = "POSE"

    def knee_error(angle):
        solve.pole_angle = angle
        update()
        return (
            rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
            .pose.bones["MCH_" + lower]
            .head
            - rests[lower].translation
        ).length

    angle = min((math.radians(i) for i in range(-180, 180, 12)), key=knee_error)
    for step in (1, 0.1, 0.01):
        angle = min(
            (angle + math.radians(step * i) for i in range(-12, 13)), key=knee_error
        )
    knee_error(angle)
    root[key] = 1.0
    update()
    rest_issues[key] = max(
        (rig.pose.bones[n].head - rests[n].translation).length for n in names
    )
    assert rest_issues[key] < 0.0015, (key, rest_issues[key])

    goal = rig.pose.bones[item["goal"]]
    original_goal = goal.matrix.copy()
    delta = (
        Vector((0, -0.035, 0.025))
        if item["kind"] == "Leg"
        else Vector((0, -0.055, 0.045))
    )
    moved = original_goal.copy()
    moved.translation += delta
    goal.matrix = moved
    update()
    endpoint = rig.pose.bones[tip].head
    target_trials[key] = {
        "requested_m": delta.length,
        "follow_error_m": (endpoint - moved.translation).length,
        "endpoint_motion_m": (endpoint - rests[tip].translation).length,
    }
    assert target_trials[key]["endpoint_motion_m"] > 0.025
    assert target_trials[key]["follow_error_m"] < 0.005
    goal.matrix = original_goal
    root[key] = 0.0
    update()

catalog = json.loads((ASSETS / "A.catalog.json").read_text())
clip = catalog["clips"]["walk"]
with bpy.data.libraries.load(str(ASSETS / catalog["library"]), link=False) as (
    _,
    imported,
):
    imported.objects = [catalog["rig"]]
    imported.actions = [clip["action"]]
source = imported.objects[0]
source.name = "Walk source | A_walk"
source_group = bpy.data.collections.new("Reference walk source")
scene.collection.children.link(source_group)
source_group.objects.link(source)
source.hide_render = True
source_action = imported.actions[0]
source_action.use_fake_user = True
source_anim = source.animation_data_create()
source_anim.action = source_action
if hasattr(source_action, "slots") and len(source_action.slots):
    source_anim.action_slot = source_action.slots[0]
update()

mapping = {
    "Hips": "Hips",
    "Spine": "Spine",
    "Chest": "Spine1",
    "UpperChest": "Spine2",
    "Neck": "Neck",
    "Head": "Head",
}
for side in ("Left", "Right"):
    for target, m in (
        ("Shoulder", "Shoulder"),
        ("UpperArm", "Arm"),
        ("LowerArm", "ForeArm"),
        ("Hand", "Hand"),
        ("Foot", "Foot"),
        ("Toes", "ToeBase"),
    ):
        mapping[side + target] = side + m
mapping = {k: "mixamorig:" + v for k, v in mapping.items()}
source_rests = {
    k: source.matrix_world @ source.data.bones[n].matrix_local
    for k, n in mapping.items()
}
begin, end = int(clip["frame_start"]), int(clip["frame_end"])
scene.render.fps, scene.render.fps_base = 60, 1
scene.frame_start, scene.frame_end = begin, end
frames = []
for f in range(begin, end + 1):
    scene.frame_set(f)
    frames.append(
        {
            k: source.matrix_world @ source.pose.bones[n].matrix
            for k, n in mapping.items()
        }
    )
source.hide_set(True)
source_group.hide_render = True
span = end - begin
# Target is a measured adaptation for this character's shorter limbs and long hem.
stride, lateral = 0.79, 0.37
source_speed = statistics.median(
    (
        frames[i + 1][side + "Toes"].translation.y
        - frames[i][side + "Toes"].translation.y
    )
    * 60
    for side, region in (("Left", range(42, 80)), ("Right", range(4, 25)))
    for i in region
)
speed = source_speed * stride
ground = 0.001
reference_height = statistics.median(row["Hips"].translation.z for row in frames)
reference_y = statistics.mean(row["Hips"].translation.y for row in frames)

# Contact plateaus inspected against A_walk's heel/toe samples. These frames
# carry the toe/sole lock. The neighboring four frames ease into the lock.
support = {"Left": (41, 86), "Right": (94, 146)}
stance_data = {}
for side, (first, last) in support.items():
    ix = range(first + 2, last - 1)
    centre = statistics.median(
        frames[(f - 1) % span][side + "Toes"].translation.y * stride
        - speed * (f - first) / 60
        for f in ix
    )
    x = (1 if side == "Left" else -1) * 0.129
    stance_data[side] = (centre, x)


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def source_delta(row, name):
    return row[name].to_quaternion() @ source_rests[name].to_quaternion().inverted()


# A standing sole has Foot/Toes influences only. Use those actual shoe vertices
# to compute exact ground clearance with the intended foot pitch.
sole_samples = {}
for side, obj in shoe.items():
    names = {g.index: g.name for g in obj.vertex_groups}
    sole_samples[side] = [
        (
            obj.matrix_world @ v.co,
            [(names[g.group], g.weight) for g in v.groups if g.weight > 0],
        )
        for v in obj.data.vertices
        if v.co.z < 0.028
    ]
    assert sole_samples[side] and all(
        name in (side + "Foot", side + "Toes")
        for _, groups in sole_samples[side]
        for name, _ in groups
    )


def foot_target(row, side, frame):
    foot, toe = side + "Foot", side + "Toes"
    sign = 1 if side == "Left" else -1
    src_pos, src_toe = row[foot].translation, row[toe].translation
    # Soften source foot roll slightly to fit the flat cloth sole.
    damp = 0.82
    raw_foot = (source_delta(row, foot) @ rests[foot].to_quaternion()).normalized()
    foot_q = rests[foot].to_quaternion().slerp(raw_foot, damp)
    toe_q = (source_delta(row, toe) @ rests[toe].to_quaternion()).normalized()
    toe_local = foot_q.inverted() @ toe_q
    foot_matrix = foot_q.to_matrix().to_4x4()
    toe_offset = foot_matrix @ (rests[foot].inverted() @ rests[toe].translation)
    toe_matrix = Matrix.LocRotScale(toe_offset, toe_q, None)
    inverse = {
        foot: foot_matrix @ rests[foot].inverted(),
        toe: toe_matrix @ rests[toe].inverted(),
    }
    low = min(
        sum((inverse[n] @ p).z * w for n, w in weights)
        for p, weights in sole_samples[side]
    )
    first, last = support[side]
    f = frame
    if side == "Right" and f < last - span + 4:
        f += span
    lock = smooth((f - first + 4) / 4) * smooth((last + 4 - f) / 4)
    lift = max(0.0, min(src_toe.z, src_pos.z - 0.112)) * 0.8 * (1 - lock)
    step_x = sign * 0.136 + lateral * (src_pos.x - sign * 0.05)
    step_y = src_pos.y * stride
    intercept, x = stance_data[side]
    toe_y = intercept + speed * (f - first) / 60
    target_x = step_x + (x - toe_offset.x - step_x) * lock
    target_y = step_y + (toe_y - toe_offset.y - step_y) * lock
    return Vector((target_x, target_y, ground + lift - low)), foot_q, toe_local, lock


# Cache the position/angle sequence with exact pose continuity at the repeat.
frames[-1] = frames[0]
poses = []
for i, row in enumerate(frames):
    f = begin + i
    goals = {s: foot_target(row, s, f) for s in ("Left", "Right")}
    hs = row["Hips"].translation
    pelvis = rests["Hips"].translation + Vector(
        (
            (hs.x - 0.027) * 0.50,
            (hs.y - reference_y) * 0.57,
            (hs.z - reference_height) * 0.64 - 0.019,
        )
    )
    for side, (point, _, _, _) in goals.items():
        leg_offset = rests[side + "UpperLeg"].translation - rests["Hips"].translation
        nominal = pelvis + leg_offset
        a, b = side + "UpperLeg", side + "LowerLeg"
        reach = rig.data.bones[a].length + rig.data.bones[b].length - 0.010
        horizontal = (Vector((nominal.x - point.x, nominal.y - point.y, 0))).length
        if horizontal >= reach:
            raise ValueError("Unreachable foot trajectory")
        pelvis.z = min(
            pelvis.z, point.z + math.sqrt(reach**2 - horizontal**2) - leg_offset.z
        )
    poses.append((row, goals, pelvis))
poses[-1] = poses[0]

anim = rig.animation_data_create()
walk = bpy.data.actions.new("Walk | A_walk · IK")
walk.use_fake_user = True
anim.action = walk
previous = {}


def apply_pose(bone, matrix, frame, translate=False):
    bone.rotation_mode = "QUATERNION"
    bone.matrix = matrix
    q = bone.rotation_quaternion
    if bone.name in previous and previous[bone.name].dot(q) < 0:
        q.negate()
    previous[bone.name] = q.copy()
    bone.scale = (1, 1, 1)
    if translate:
        bone.keyframe_insert("location", frame=frame, group=bone.name)
    bone.keyframe_insert("rotation_quaternion", frame=frame, group=bone.name)


for item in limbs:
    root[item["switch"]] = float(item["kind"] == "Leg")
    root.keyframe_insert(
        data_path=f'["{item["switch"]}"]', frame=begin, group="IK modes"
    )
    root.keyframe_insert(data_path=f'["{item["switch"]}"]', frame=end, group="IK modes")

axis_y = Vector((0, 1, 0))
for i, (row, goals, pelvis) in enumerate(poses):
    f = begin + i
    scene.frame_set(f)
    # Transfer the actual source rotations where hands and torso need FK.
    for name in ("Hips", "Spine", "Chest", "UpperChest", "Neck", "Head"):
        b = rig.pose.bones[name]
        rotation = source_delta(row, name) @ rests[name].to_quaternion()
        q = (
            rests[name]
            .to_quaternion()
            .slerp(rotation, 0.60 if name == "Hips" else 0.47)
        )
        anchor = pelvis if name == "Hips" else b.head.copy()
        apply_pose(b, Matrix.LocRotScale(anchor, q, None), f, name == "Hips")
        bpy.context.view_layer.update()
    for side, sign in (("Left", 1), ("Right", -1)):
        for part, strength in (
            ("Shoulder", 0.44),
            ("UpperArm", 0.76),
            ("LowerArm", 0.80),
            ("Hand", 0.67),
        ):
            name = side + part
            bone = rig.pose.bones[name]
            if part == "Shoulder":
                target = source_delta(row, name) @ rests[name].to_quaternion()
            else:
                src_q = row[name].to_quaternion()
                sr = source_rests[name].to_quaternion()
                tr = rests[name].to_quaternion()
                target = (
                    src_q
                    @ sr.inverted()
                    @ (tr @ axis_y).rotation_difference(sr @ axis_y)
                    @ tr
                )
            q = rests[name].to_quaternion().slerp(target, strength)
            apply_pose(bone, Matrix.LocRotScale(bone.head.copy(), q, None), f)
            bpy.context.view_layer.update()
        target, q, toe_local, _ = goals[side]
        foot = rig.pose.bones[f"IK_{side}Foot"]
        apply_pose(foot, Matrix.LocRotScale(target, q, None), f, True)
        pole = rig.pose.bones[f"IK_{side}Knee"]
        dp = (target.x - sign * 0.133) * 0.33
        pole_target = Vector((sign * 0.159 + dp, -0.52 + pelvis.y, 0.465))
        apply_pose(
            pole,
            Matrix.LocRotScale(
                pole_target, rests[side + "LowerLeg"].to_quaternion(), None
            ),
            f,
            True,
        )
        toe = rig.pose.bones[side + "Toes"]
        toe.rotation_mode = "QUATERNION"
        rest_local = (
            rests[side + "Foot"].inverted() @ rests[side + "Toes"]
        ).to_quaternion()
        toe.rotation_quaternion = (rest_local.inverted() @ toe_local).normalized()
        toe.keyframe_insert("rotation_quaternion", frame=f, group=toe.name)
    bpy.context.view_layer.update()
for fc in walk.fcurves:
    for key in fc.keyframe_points:
        key.interpolation = "CONSTANT" if 'IK"' in fc.data_path else "LINEAR"
walk["Source"] = "continuous-action / A_walk / Walking_2.fbx"
walk["InPlace"] = True
walk["ReferenceSpeedMetersPerSecond"] = speed
walk.use_cyclic = True
for marker in clip["phase_markers"]:
    scene.timeline_markers.new(marker["phase"], frame=int(marker["frame"]))

rig["IK setup"] = "Pose Mode > IK controls. Per-limb FK/IK blend lives on Root."
rig["Walk source"] = "continuous-action / A_walk (Walking_2.fbx)"
rig["Walk speed m/s"] = speed
scene["Asset stage"] = "IK-controlled walk, in place, 60 fps"
activate()
scene.frame_set(begin)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(args.output / "innkeeper-ghost-ik-walk.blend"))

# Bake evaluated deform transforms into a disposable runtime scene.
baked = []
metrics = []
for i, (_, goals, _) in enumerate(poses):
    f = begin + i
    scene.frame_set(f)
    update()
    dg = bpy.context.evaluated_depsgraph_get()
    evaluated = rig.evaluated_get(dg)
    matrices = {
        name: evaluated.pose.bones[name].matrix.copy() for name in original_names
    }
    baked.append(matrices)
    row = {"frame": f, "root": list(matrices["Root"].translation)}
    for side in ("Left", "Right"):
        obj = shoe[side].evaluated_get(dg)
        floor = min((obj.matrix_world @ v.co).z for v in obj.data.vertices)
        real = matrices[side + "Foot"].translation
        toe = matrices[side + "Toes"].translation
        knee = matrices[side + "LowerLeg"].translation
        row[side] = {
            "sole_z": floor,
            "goal_error": (real - goals[side][0]).length,
            "toe": list(toe),
            "ankle": list(real),
            "knee": list(knee),
            "lock": goals[side][3],
        }
    metrics.append(row)
rig.animation_data_clear()
for p in rig.pose.bones:
    for constraint in list(p.constraints):
        p.constraints.remove(constraint)
activate()
bpy.ops.object.mode_set(mode="EDIT")
for bone in list(rig.data.edit_bones):
    if bone.name not in original_names:
        rig.data.edit_bones.remove(bone)
bpy.ops.object.mode_set(mode="OBJECT")
runtime_action = bpy.data.actions.new("Walk-loop")
rig.animation_data_create().action = runtime_action
for i, mats in enumerate(baked):
    f = begin + i
    for b in rig.pose.bones:
        kwargs = {}
        if b.parent:
            kwargs = {
                "parent_matrix": mats[b.parent.name],
                "parent_matrix_local": b.parent.bone.matrix_local,
            }
        local = b.bone.convert_local_to_pose(
            mats[b.name], b.bone.matrix_local, invert=True, **kwargs
        )
        b.rotation_mode = "QUATERNION"
        b.location, b.rotation_quaternion, _ = local.decompose()
        b.scale = (1, 1, 1)
        b.keyframe_insert("rotation_quaternion", frame=f, group=b.name)
        if b.name == "Hips":
            b.keyframe_insert("location", frame=f, group=b.name)
for fc in runtime_action.fcurves:
    for key in fc.keyframe_points:
        key.interpolation = "LINEAR"
runtime_action.use_cyclic = True
for a in (walk, source_action):
    bpy.data.actions.remove(a)
scene.frame_set(begin)
activate()
for mesh in meshes:
    mesh.select_set(True)
bpy.ops.export_scene.gltf(
    filepath=str(args.output / "innkeeper-ghost-walk.glb"),
    export_format="GLB",
    use_selection=True,
    export_animations=True,
    export_animation_mode="ACTIONS",
    export_anim_slide_to_zero=True,
    export_skins=True,
    export_def_bones=False,
    export_extras=True,
    export_force_sampling=True,
)
stats = {
    "animation": "Walk-loop",
    "source_clip": clip,
    "fps": 60,
    "speed_m_s": speed,
    "rest_ik_errors_m": rest_issues,
    "target_trials": target_trials,
    "measured_poses": metrics,
}
(args.output / "innkeeper-walk-validation.json").write_text(
    json.dumps(stats, indent=2) + chr(10)
)
