"""Author Shen Zhao locomotion and bake three game-ready deform-bone clips."""

import argparse
import json
import math
from pathlib import Path
import sys

import bpy
import bmesh
from mathutils import Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from refine_shen_zhao_underarms import (
    fit_bare_upper_arm_volume,
    refine_underarms,
    set_weights,
    store_t_pose,
)

parser = argparse.ArgumentParser()
parser.add_argument("destination", type=Path)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
scene = bpy.context.scene
rig = bpy.data.objects["Shen Zhao • FK Rig"]
asset = bpy.data.collections["Shen Zhao | low poly"]
meshes = list(asset.objects)
boot_objects = {
    side: [
        asset.objects[f"Oblique boot {side}"],
        asset.objects[f"Thin heel and sole {side}"],
    ]
    for side in ("R", "L")
}
body = next(ob for ob in meshes if ob.name.startswith("Shen Zhao body"))
# Keep the fitted body available in Blender. Use a display mesh without the
# skin fully covered by the trousers and boots to avoid pop-through at high flexion.
body.data.use_fake_user = True
body.data = body.data.copy()
body.data.name = "Shen Zhao visible skin"
skin_mesh = bmesh.new()
skin_mesh.from_mesh(body.data)
covered = [
    v
    for v in skin_mesh.verts
    if (point := body.matrix_world @ v.co).z < 0.985 and abs(point.x) < 0.235
]
if not covered:
    raise RuntimeError("Could not locate the covered lower-body skin")
bmesh.ops.delete(skin_mesh, geom=covered, context="VERTS")
skin_mesh.to_mesh(body.data)
skin_mesh.free()
body.data.update()

root = rig.pose.bones["CTRL-Root"]
fps = 30
scene.render.fps = fps
scene.render.fps_base = 1
CLIPS = {
    "Walk": {
        "frames": 32,
        "loop": True,
        "speed_m_s": 1.05,
        "duty": 0.61,
        "swing_height": 0.084,
    },
    "Run": {
        "frames": 22,
        "loop": True,
        "speed_m_s": 2.85,
        "duty": 0.38,
        "swing_height": 0.312,
    },
    "Jump": {
        "frames": 44,
        "loop": False,
        "takeoff": 11,
        "land": 31,
        "gravity_m_s2": 9.8,
    },
}
axis_x = Vector((1, 0, 0))
axis_y = Vector((0, 1, 0))
axis_z = Vector((0, 0, 1))
if bpy.context.mode != "OBJECT":
    bpy.ops.object.mode_set(mode="OBJECT")


def update():
    rig.update_tag(refresh={"OBJECT"})
    bpy.context.view_layer.update()


def fit_arm_joints():
    # Measured inside the fitted deltoid in front/back sections. The old
    # pivot at |x|=.144, z=1.392 was beyond the edge of the bare shoulder.
    body_points = [body.matrix_world @ vertex.co for vertex in body.data.vertices]
    shell = BVHTree.FromPolygons(body_points, [face.vertices[:] for face in body.data.polygons])
    shoulders = {}
    elbows = {}
    to_rig = rig.matrix_world.inverted()
    for side, sign in (("R", -1), ("L", 1)):
        # The fitted elbow constriction is below the initial procedural
        # bind's 1.231 m estimate. Center each joint through the skin depth.
        for name, x, z, depth, joints in (
            ("shoulder", .121, 1.412, .045, shoulders),
            ("elbow", .220, 1.181, .025, elbows),
        ):
            near = shell.ray_cast(Vector((sign * x, -1, z)), Vector((0, 1, 0)))[0]
            far = shell.ray_cast(Vector((sign * x, 1, z)), Vector((0, -1, 0)))[0]
            if near is None or far is None or far.y - near.y < depth:
                raise ValueError(f"{side} {name} section does not enclose the pivot")
            joints[side] = to_rig @ ((near + far) * .5)
            print(f"{side} {name} section: {near.y:.4f} to {far.y:.4f} m")

    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    for side, pivot in shoulders.items():
        elbow = elbows[side]
        wrist = bones[f"Hand.{side}"].head.copy()
        for prefix in ("", "CTRL-", "MCH-IK-"):
            upper = bones[f"{prefix}UpperArm.{side}"]
            lower = bones[f"{prefix}Forearm.{side}"]
            upper_roll = upper.z_axis.copy()
            lower_roll = lower.z_axis.copy()
            if prefix != "MCH-IK-":
                bone = bones[f"{prefix}Clavicle.{side}"]
                roll_axis = bone.z_axis.copy()
                bone.tail = pivot
                bone.align_roll(roll_axis)
            upper.head = pivot
            upper.tail = elbow
            upper.align_roll(upper_roll)
            lower.head = elbow
            lower.tail = wrist
            lower.align_roll(lower_roll)
        reach = (wrist - pivot).normalized()
        bend = elbow - (pivot + reach * (elbow - pivot).dot(reach))
        pole = bones[f"IK-Elbow.{side}"]
        pole_vector = pole.tail - pole.head
        pole.head = elbow + bend.normalized() * .29
        pole.tail = pole.head + pole_vector
    bpy.ops.object.mode_set(mode="OBJECT")

    # Set the solver roll against the measured elbow center with both the
    # hand goal and the corrected shoulder anchored in their rest positions.
    for side in shoulders:
        forearm = rig.pose.bones[f"MCH-IK-Forearm.{side}"]
        solve = next(c for c in forearm.constraints if c.type == "IK")
        elbow = forearm.bone.head_local

        def elbow_error(angle):
            solve.pole_angle = (angle + math.pi) % math.tau - math.pi
            update()
            evaluated = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
            return (evaluated.pose.bones[forearm.name].head - elbow).length

        angle = min((math.radians(a) for a in range(-180, 180, 10)), key=elbow_error)
        for step in (1, .1, .01):
            angle = min((angle + math.radians(step * j) for j in range(-10, 11)), key=elbow_error)
        if elbow_error(angle) > .001:
            raise ValueError(f"{side} arm IK could not match the rest elbow")
        switch = f"Arm_{side}_IK"
        goal = rig.pose.bones[f"IK-Hand.{side}"]
        root[switch] = 1
        for offset in (Vector((0, 0, 0)), Vector((0, -.04, .035))):
            goal.location = goal.bone.matrix_local.to_3x3().inverted() @ offset
            update()
            posed = rig.evaluated_get(bpy.context.evaluated_depsgraph_get()).pose.bones
            if (posed[f"Hand.{side}"].head - posed[goal.name].head).length > .001:
                raise ValueError(f"{side} hand IK missed the test target")
        goal.location = (0, 0, 0)
        root[switch] = 0
        update()
    return shoulders


def ease(t):
    t = min(1, max(0, t))
    return t * t * (3 - 2 * t)


def lerp(a, b, f):
    return a + (b - a) * f


def blend_shoulder_weights(shoulders):
    # Use the same transition on the fitted body, robe, and stitches, so
    # the outer shoulder follows the clavicle and the sleeve below follows the arm.
    for obj in meshes:
        if obj != body and not obj.name.startswith(("Main robe", "Patch stitch")):
            continue
        to_rig = rig.matrix_world.inverted() @ obj.matrix_world
        updated = 0
        for vertex in obj.data.vertices:
            x, _, z = to_rig @ vertex.co
            side = "L" if x > 0 else "R"
            pivot = shoulders[side]
            dx, dz = abs(x) - abs(pivot.x), z - pivot.z
            strength = .85 * ease((dz + .150) / .130) * (1 - ease((dz - .057) / .032))
            strength *= ease((dx + .060) / .033)
            if strength < .001:
                continue
            lateral = ease((dx + .050) / .105)
            sleeve = ease((.65 * dx - .74 * dz + .050) / .150)
            target = {
                "Chest": 1 - lateral,
                f"Clavicle.{side}": lateral * (1 - sleeve),
                f"UpperArm.{side}": lateral * sleeve,
            }
            set_weights(obj, vertex, target, strength)
            updated += 1
        print(f"{obj.name}: {updated} shoulder weights refined")


blend_shoulder_weights(fit_arm_joints())
refine_underarms(
    rig,
    body,
    asset.objects["Main robe with continuous sleeves"],
    next(ob for ob in meshes if ob.name.startswith("Inner cross-collar tunic")),
)


def curve(points, t):
    if t <= points[0][0]:
        return points[0][1]
    for (a, x), (b, y) in zip(points, points[1:]):
        if t <= b:
            return lerp(x, y, ease((t - a) / (b - a)))
    return points[-1][1]


def control(name, x=0, y=0, z=0):
    bone = rig.pose.bones[name]
    axes = bone.bone.matrix_local.to_quaternion().inverted()
    q = (
        Quaternion(axes @ axis_z, math.radians(z))
        @ Quaternion(axes @ axis_y, math.radians(y))
        @ Quaternion(axes @ axis_x, math.radians(x))
    )
    bone.rotation_mode = "XYZ"
    bone.rotation_euler = q.to_euler("XYZ")


def move(name, v):
    bone = rig.pose.bones[name]
    bone.location = bone.bone.matrix_local.to_3x3().inverted() @ Vector(v)


def feet_switch():
    for side in ("R", "L"):
        root[f"Leg_{side}_IK"] = 1
        root[f"Arm_{side}_IK"] = 0
    update()


animated = ["CTRL-Pelvis", "CTRL-Spine", "CTRL-Chest", "CTRL-Neck", "CTRL-Head"]
for suffix in ("R", "L"):
    animated.extend(
        f"{name}.{suffix}"
        for name in (
            "IK-Foot",
            "IK-Knee",
            "CTRL-UpperArm",
            "CTRL-Forearm",
            "CTRL-Hand",
            "CTRL-Clavicle",
        )
    )
sole = {}
for side, objects in boot_objects.items():
    points = [ob.matrix_world @ v.co for ob in objects for v in ob.data.vertices]
    sole[side] = [p for p in points if p.z <= 0.030]
    assert sole[side]
contacts_min = {side: min(p.z for p in points) for side, points in sole.items()}
centers = {
    side: rig.pose.bones[f"IK-Foot.{side}"].bone.head_local.copy() for side in sole
}


contact_pivots = {
    side: (
        min(points, key=lambda p: p.y),
        max(points, key=lambda p: p.y),
    )
    for side, points in sole.items()
}


def foot(side, y, height, pitch, spread=0, roll=False):
    pivot = centers[side]
    q = Quaternion(axis_x, math.radians(pitch))
    rotated_min = min((pivot + q @ (p - pivot)).z for p in sole[side])
    adjust = contacts_min[side] - rotated_min
    if roll:
        toe, heel = contact_pivots[side]
        anchor = toe if pitch >= 0 else heel
        offset = anchor - pivot
        y += offset.y - (q @ offset).y
    move(f"IK-Foot.{side}", (spread, y, height + adjust))
    control(f"IK-Foot.{side}", x=pitch)


def step_trajectory(phase, duty, distance, lift):
    if phase <= duty:
        return distance * (phase / duty - 0.5), 0, True
    t = (phase - duty) / (1 - duty)
    carry = (1 - duty) * distance / duty
    s = ease(t)
    y = lerp(distance * 0.5, -distance * 0.5, s) + carry * t * (1 - t) * (1 - 2 * t)
    z = lift * math.sin(math.pi * t) ** 1.42
    return y, z, False


def walk(frame):
    cfg = CLIPS["Walk"]
    phase = (frame % cfg["frames"]) / cfg["frames"]
    stride = cfg["speed_m_s"] * cfg["frames"] / fps
    duty = cfg["duty"]
    half_step = (2 * phase) % 1
    stride_wave = math.tau * phase
    weight_shift = -0.032 * math.sin(stride_wave)
    height = curve(
        [
            (0, -0.055),
            (0.15, -0.062),
            (0.52, -0.018),
            (0.66, -0.012),
            (0.84, -0.025),
            (1, -0.055),
        ],
        half_step,
    )
    yaw = 3.4 * math.cos(stride_wave)
    tilt = 1.7 * math.sin(stride_wave)
    move("CTRL-Pelvis", (weight_shift, 0, height))
    control("CTRL-Pelvis", y=tilt, z=yaw)
    control("CTRL-Spine", x=1.7, y=-tilt * 0.70)
    control("CTRL-Chest", x=0.7, y=-tilt * 0.35, z=-yaw * 1.75)
    control("CTRL-Neck", x=-1.7, z=yaw * 0.44)
    control("CTRL-Head", z=yaw * 0.22)

    support = {}
    for side, step, sign in (("R", phase, -1), ("L", (phase + 0.5) % 1, 1)):
        y, lift, planted = step_trajectory(
            step, duty, stride * duty, cfg["swing_height"]
        )
        pitch = curve(
            [
                (0, -10),
                (0.105, 0),
                (0.39, 0),
                (0.51, 7),
                (duty, 20),
                (0.70, 23),
                (0.83, 1),
                (0.94, -12),
                (1, -10),
            ],
            step,
        )
        # Keep the planted foot on a straight, slightly narrower track.
        foot(side, y, lift, pitch, spread=-sign * 0.029, roll=True)
        move(f"IK-Knee.{side}", (sign * 0.205, 0, 0))
        support[side] = planted
        swing = math.cos(math.tau * (step - 0.055))
        wrist = math.cos(math.tau * (step - 0.095))
        control(f"CTRL-Clavicle.{side}", z=0.75 * swing)
        control(f"CTRL-UpperArm.{side}", x=13 * swing - 1.5, y=sign * 7.5, z=sign * 1.8)
        control(f"CTRL-Forearm.{side}", x=-9 + 4 * swing)
        control(f"CTRL-Hand.{side}", x=-2.5 * wrist)
    return support


def run(frame):
    cfg = CLIPS["Run"]
    period = cfg["frames"]
    p = (frame % period) / period
    duty = cfg["duty"]
    distance = cfg["speed_m_s"] * period / fps * duty
    two = 4 * math.pi * p
    contact_dip = (1 + math.cos(two)) * 0.5
    z = -0.098 - 0.030 * contact_dip
    # Half-cycle exchange keeps a mild lateral shift over the support leg.
    sway = -0.018 * math.sin(2 * math.pi * p)
    move("CTRL-Pelvis", (sway, -0.009, z))
    control("CTRL-Spine", x=7, y=-2.2 * math.sin(2 * math.pi * p))
    control("CTRL-Pelvis", z=3.1 * math.sin(2 * math.pi * p))
    control("CTRL-Chest", x=5, z=-5.6 * math.sin(2 * math.pi * p))
    control("CTRL-Neck", x=-4.1, z=1.6 * math.sin(2 * math.pi * p))
    control("CTRL-Head", x=-3, z=0.8 * math.sin(2 * math.pi * p))
    support = {}
    for side, phase, sign in (("R", p, -1), ("L", (p + 0.5) % 1, 1)):
        y, lift, planted = step_trajectory(phase, duty, distance, cfg["swing_height"])
        pitch = 0.0
        if not planted:
            t = (phase - duty) / (1 - duty)
            pitch = 23 * math.sin(2 * math.pi * t) * math.sin(math.pi * t)
        foot(side, y, lift, pitch, spread=-sign * 0.024)
        # Ease the pole inward briefly at peak swing flexion to avoid a wide arc.
        swing_ease = curve(
            [
                (duty, 0),
                (0.63, 0),
                (0.74, 0.021),
                (0.81, 0.036),
                (0.87, 0.021),
                (0.92, 0),
                (1, 0),
            ],
            phase,
        )
        move(f"IK-Knee.{side}", (sign * (0.190 - swing_ease), 0, 0))
        support[side] = planted
        wave = math.cos(math.tau * (phase - 0.03))
        control(f"CTRL-Clavicle.{side}", z=1.0 * wave)
        control(
            f"CTRL-UpperArm.{side}",
            x=26 * wave,
            y=-5 * sign,
            z=sign * 2,
        )
        control(
            f"CTRL-Forearm.{side}",
            x=-45 + 13 * wave,
        )
        control(f"CTRL-Hand.{side}", x=-2 * wave, z=0)
    return support


def jump(frame):
    f = frame
    pelvis = curve(
        [
            (0, 0),
            (5, -0.075),
            (8, -0.165),
            (11, -0.017),
            (16, -0.055),
            (22, -0.087),
            (29, -0.021),
            (31, -0.037),
            (34, -0.147),
            (37, -0.093),
            (44, 0),
        ],
        f,
    )
    fore = curve(
        [
            (0, 0),
            (8, -0.039),
            (11, -0.018),
            (23, 0.010),
            (31, -0.020),
            (34, -0.036),
            (44, 0),
        ],
        f,
    )
    move("CTRL-Pelvis", (0, fore, pelvis))
    control("CTRL-Pelvis", z=0)
    control(
        "CTRL-Spine",
        x=curve([(0, 0), (8, 9), (11, -4), (22, 4), (31, 1), (34, 10), (44, 0)], f),
    )
    control(
        "CTRL-Chest",
        x=curve([(0, 0), (8, 11), (11, -9), (19, 1), (27, 3), (34, 13), (44, 0)], f),
    )
    control(
        "CTRL-Neck", x=curve([(0, 0), (8, -8), (11, 6), (23, -1), (34, -9), (44, 0)], f)
    )
    control(
        "CTRL-Head", x=curve([(0, 0), (8, -4), (11, 3), (31, 0), (34, -4), (44, 0)], f)
    )
    flight = 11 < f < 31
    air = math.sin(math.pi * (f - 11) / 20) if flight else 0
    for side, sign in (("R", -1), ("L", 1)):
        foot(side, sign * 0.047 * air, 0.135 * air**1.35, sign * 4 * air)
        control(f"CTRL-Clavicle.{side}", z=0)
        control(
            f"CTRL-UpperArm.{side}",
            x=curve(
                [
                    (0, 0),
                    (8, 30),
                    (11, -44),
                    (17, -49),
                    (25, -28),
                    (31, -17),
                    (34, -27),
                    (39, -10),
                    (44, 0),
                ],
                f,
            ),
            y=-sign * 6 * air,
            z=0,
        )
        control(
            f"CTRL-Forearm.{side}",
            x=curve(
                [
                    (0, 0),
                    (8, -12),
                    (11, -22),
                    (19, -34),
                    (26, -26),
                    (31, -8),
                    (35, -16),
                    (44, 0),
                ],
                f,
            ),
        )
        control(
            f"CTRL-Hand.{side}",
            x=curve([(0, 0), (8, 8), (11, -4), (21, -8), (34, 7), (44, 0)], f),
            z=0,
        )
    return dict.fromkeys(("R", "L"), not flight)


def reset():
    for p in rig.pose.bones:
        if p.name.startswith(("CTRL-", "IK-")):
            p.location = (0, 0, 0)
            p.rotation_euler = (0, 0, 0)
    feet_switch()


def evaluated_frames():
    evaluated = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return {p.name: p.matrix.copy() for p in evaluated.pose.bones if p.bone.use_deform}


frames = {}
for clip, cfg in CLIPS.items():
    rig.animation_data_create()
    rig.animation_data.action = None
    reset()
    action = bpy.data.actions.new(clip + " · IK controls")
    action.use_fake_user = True
    rig.animation_data.action = action
    samples = []
    audit = []
    for f in range(cfg["frames"] + 1):
        scene.frame_set(f + 1)
        if clip == "Walk":
            support = walk(f)
        elif clip == "Run":
            support = run(f)
        else:
            support = jump(f)
        update()
        sample = evaluated_frames()
        samples.append(sample)
        dg = bpy.context.evaluated_depsgraph_get()
        er = rig.evaluated_get(dg)
        foot_data = {}
        for side, objects in boot_objects.items():
            low = min(
                (e.matrix_world @ v.co).z
                for ob in objects
                for e in (ob.evaluated_get(dg),)
                for v in e.data.vertices
            )
            p = er.pose.bones[f"Foot.{side}"]
            q = er.pose.bones[f"IK-Foot.{side}"]
            foot_data[side] = {
                "target_error_m": (p.head - q.head).length,
                "lowest_m": low,
                "ankle_y": p.head.y,
                "support": support[side],
            }
        audit.append(foot_data)
        for name in animated:
            p = rig.pose.bones[name]
            for channel in ("location", "rotation_euler"):
                p.keyframe_insert(data_path=channel, frame=f + 1, group=name)
    for fcurve in action.fcurves:
        for key in fcurve.keyframe_points:
            key.interpolation = "LINEAR"
    cfg["duration_s"] = cfg["frames"] / fps
    cfg["action"] = action.name
    frames[clip] = samples
    max_error = max(v["target_error_m"] for row in audit for v in row.values())
    lowest = min(v["lowest_m"] for row in audit for v in row.values())
    max_contact_error = max(
        abs(v["lowest_m"] - contacts_min[side])
        for row in audit
        for side, v in row.items()
        if v["support"]
    )
    print(
        f"{clip}: max IK error {max_error:.6f} m, min ground {lowest:.6f} m, "
        f"max contact error {max_contact_error:.6f} m",
        flush=True,
    )
    if max_error > 0.002 or lowest < -0.001 or max_contact_error > 0.002:
        raise RuntimeError(f"{clip} failed ground contact validation")

args.destination.parent.mkdir(parents=True, exist_ok=True)
scene["Locomotion clips"] = json.dumps(CLIPS)

scene.frame_start = 1
scene.frame_end = CLIPS["Walk"]["frames"] + 1
feet_switch()
store_t_pose(rig, animated)
fit_bare_upper_arm_volume(rig, body)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="POSE")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(args.destination))
bpy.ops.object.mode_set(mode="OBJECT")

# Build a controls-free runtime copy and bake every sampled pose matrix.
runtime = rig.copy()
runtime.data = rig.data.copy()
runtime.name = "Shen Zhao Locomotion"
runtime.animation_data_clear()
scene.collection.objects.link(runtime)
bpy.ops.object.select_all(action="DESELECT")
runtime.select_set(True)
bpy.context.view_layer.objects.active = runtime
for p in runtime.pose.bones:
    for c in list(p.constraints):
        p.constraints.remove(c)
bpy.ops.object.mode_set(mode="EDIT")
for eb in list(runtime.data.edit_bones):
    if not eb.use_deform:
        runtime.data.edit_bones.remove(eb)
bpy.ops.object.mode_set(mode="OBJECT")
for p in runtime.pose.bones:
    p.rotation_mode = "QUATERNION"

stash = runtime.animation_data_create()
for clip, samples in frames.items():
    action = bpy.data.actions.new(clip)
    stash.action = action
    previous = {}
    for f, sample in enumerate(samples, 1):
        for p in runtime.pose.bones:
            extra = {}
            if p.parent:
                extra = {
                    "parent_matrix": sample[p.parent.name],
                    "parent_matrix_local": p.parent.bone.matrix_local,
                }
            basis = p.bone.convert_local_to_pose(
                sample[p.name], p.bone.matrix_local, invert=True, **extra
            )
            loc, quat, scale = basis.decompose()
            if p.name in previous and previous[p.name].dot(quat) < 0:
                quat.negate()
            previous[p.name] = quat.copy()
            p.location = loc
            p.rotation_quaternion = quat
            p.scale = (1, 1, 1)
            for channel in ("location", "rotation_quaternion"):
                p.keyframe_insert(data_path=channel, frame=f, group=p.name)
    for fcurve in action.fcurves:
        for key in fcurve.keyframe_points:
            key.interpolation = "LINEAR"
    stash.action = None
    track = stash.nla_tracks.new()
    track.name = clip
    strip = track.strips.new(clip, 1, action)
    strip.name = clip
    strip.extrapolation = "NOTHING"

export_collection = bpy.data.collections.new("Temporary locomotion export")
scene.collection.children.link(export_collection)
groups = {"Character": [], "Bell": [], "TalismanPouch": []}
bell = ("Left bell", "Left hip", "Bell clapper", "Clapper pin")
pouch = (
    "Right hip",
    "Pouch",
    "Visible talisman",
    "Simple charm",
    "Cinnabar",
    "Tied cord",
)
for ob in meshes:
    clone = ob.copy()
    clone.data = ob.data.copy()
    export_collection.objects.link(clone)
    world = ob.matrix_world.copy()
    clone.parent = runtime
    clone.matrix_world = world
    for modifier in clone.modifiers:
        if modifier.type == "ARMATURE":
            modifier.object = runtime
    group = (
        "Bell"
        if ob.name.startswith(bell)
        else "TalismanPouch"
        if ob.name.startswith(pouch)
        else "Character"
    )
    groups[group].append(clone)
exported = []
for name, row in groups.items():
    bpy.ops.object.select_all(action="DESELECT")
    for ob in row:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = row[0]
    bpy.ops.object.join()
    out = bpy.context.object
    out.name = name
    exported.append(out)
    if name == "Character":
        for key in (
            "Body library",
            "Hand credit",
            "Hand source",
            "Hand license",
            "Changes",
        ):
            out[key] = body[key]

bpy.ops.object.select_all(action="DESELECT")
runtime.select_set(True)
bpy.context.view_layer.objects.active = runtime
for ob in exported:
    ob.select_set(True)
scene.frame_end = max(cfg["frames"] + 1 for cfg in CLIPS.values())
bpy.ops.export_scene.gltf(
    filepath=str(args.destination.with_suffix(".glb")),
    export_format="GLB",
    use_selection=True,
    export_animations=True,
    export_animation_mode="NLA_TRACKS",
    export_force_sampling=True,
    export_anim_slide_to_zero=True,
    export_optimize_animation_size=True,
    export_rest_position_armature=True,
    export_def_bones=True,
    export_skins=True,
    export_all_influences=False,
    export_extras=True,
)
args.destination.with_name("animation-clips.json").write_text(
    json.dumps(CLIPS, indent=2) + "\n"
)
