"""Bind the v06 innkeeper to an editable FK rig and export a linear glTF skin."""

import argparse
import json
from pathlib import Path
import sys

import bpy
from mathutils import Vector

PROJECT = Path(__file__).resolve().parents[2]
SKILL = PROJECT / ".agents/skills/blender-python-modeling/scripts"
sys.path.insert(0, str(SKILL))
from character_rig import build_rig, rig_inventory  # noqa: E402

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("output", type=Path)
parser.add_argument(
    "--source",
    type=Path,
    default=PROJECT
    / "art/characters/innkeeper_ghost/model_v06/innkeeper-ghost-lowpoly.blend",
)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
args.output.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(args.source))
scene = bpy.context.scene
body = bpy.data.objects["Innkeeper | continuous full body"]
character = next(c for c in body.users_collection if c.name.startswith("CHARACTER"))
effects = next(c for c in bpy.data.collections if c.name.startswith("FX"))
bones = []
digits = {
    # Centres sampled from the fitted full-resolution hand, in metres.
    "Thumb": [
        (0.444, -0.018, 0.871),
        (0.442, -0.038, 0.851),
        (0.436, -0.062, 0.837),
        (0.437, -0.079, 0.824),
    ],
    "Index": [
        (0.482, -0.041, 0.816),
        (0.477, -0.058, 0.797),
        (0.471, -0.065, 0.781),
        (0.473, -0.074, 0.769),
    ],
    "Middle": [
        (0.484, -0.024, 0.807),
        (0.485, -0.039, 0.785),
        (0.485, -0.049, 0.766),
        (0.486, -0.057, 0.744),
    ],
    "Ring": [
        (0.475, -0.005, 0.802),
        (0.482, -0.017, 0.781),
        (0.481, -0.025, 0.761),
        (0.480, -0.032, 0.741),
    ],
    "Little": [
        (0.469, 0.008, 0.800),
        (0.472, 0.007, 0.783),
        (0.475, 0.007, 0.766),
        (0.478, 0.007, 0.748),
    ],
}
digit_chains = {}


def bone(name, head, tail, parent=None, *, forward=(0, -1, 0), deform=True):
    bones.append(
        dict(
            name=name,
            head=head,
            tail=tail,
            parent=parent,
            forward=forward,
            deform=deform,
        )
    )
    return name


bone("Root", (0, 0, 0.005), (0, 0, 0.18), deform=False)
bone("Hips", (0, 0.012, 0.846), (0, 0.005, 1.004), "Root")
bone("Spine", (0, 0.005, 1.004), (0, 0.008, 1.157), "Hips")
bone("Chest", (0, 0.008, 1.157), (0, 0.015, 1.278), "Spine")
bone("UpperChest", (0, 0.015, 1.278), (0, 0.011, 1.395), "Chest")
bone("Neck", (0, 0.011, 1.395), (0, -0.025, 1.505), "UpperChest")
bone("Head", (0, -0.025, 1.505), (0, -0.007, 1.700), "Neck")

for side, sign in (("Left", 1), ("Right", -1)):

    def mirror(pos):
        return (pos[0] * sign, pos[1], pos[2])

    shoulder = mirror((0.171, 0.007, 1.363))
    elbow = mirror((0.291, 0.024, 1.132))
    wrist = mirror((0.426, -0.004, 0.888))
    palm = mirror((0.468, -0.013, 0.814))
    hip = mirror((0.091, 0.006, 0.852))
    knee = mirror((0.090, -0.026, 0.469))
    ankle = mirror((0.123, 0.013, 0.128))
    ball = mirror((0.144, -0.093, 0.035))
    toe = mirror((0.154, -0.155, 0.021))
    bone(side + "Shoulder", mirror((0.040, 0.012, 1.373)), shoulder, "UpperChest")
    bone(side + "UpperArm", shoulder, elbow, side + "Shoulder")
    bone(side + "LowerArm", elbow, wrist, side + "UpperArm")
    bone(side + "Hand", wrist, palm, side + "LowerArm", forward=(sign, 0, 0))
    bone(side + "UpperLeg", hip, knee, "Hips")
    bone(side + "LowerLeg", knee, ankle, side + "UpperLeg")
    bone(side + "Foot", ankle, ball, side + "LowerLeg", forward=(0, 0, 1))
    bone(side + "Toes", ball, toe, side + "Foot", forward=(0, 0, 1))
    digit_chains[side] = {}
    for digit, path in digits.items():
        roles = (
            ("Metacarpal", "Proximal", "Distal")
            if digit == "Thumb"
            else ("Proximal", "Intermediate", "Distal")
        )
        parent = side + "Hand"
        segments = []
        for role, a, b in zip(roles, path, path[1:]):
            head, tail = mirror(a), mirror(b)
            parent = bone(side + digit + role, head, tail, parent, forward=(sign, 0, 0))
            segments.append((parent, Vector(head), Vector(tail)))
        digit_chains[side][digit] = segments

bone(
    "SocketLedger",
    (0.365, -0.040, 1.008),
    (0.394, -0.048, 0.961),
    "LeftLowerArm",
    deform=False,
)
bone(
    "SocketLampHook",
    (-0.466, -0.021, 0.828),
    (-0.468, -0.022, 0.771),
    "RightHand",
    deform=False,
)


def ease(lo, hi, value):
    t = max(0.0, min(1.0, (value - lo) / (hi - lo)))
    return t * t * (3.0 - 2.0 * t)


def mix(a, b, value):
    return {
        key: a.get(key, 0) * (1 - value) + b.get(key, 0) * value
        for key in a.keys() | b.keys()
    }


def clean(row):
    ordered = sorted(row.items(), key=lambda item: (-item[1], item[0]))
    kept = [(name, value) for name, value in ordered[:4] if value > 0.0001]
    total = sum(value for _, value in kept)
    return {name: value / total for name, value in kept}


def profile(value, stops):
    for (lo, left), (hi, right) in zip(stops, stops[1:]):
        if value <= hi:
            return mix({left: 1}, {right: 1}, ease(lo, hi, value))
    return {stops[-1][1]: 1}


def torso(pos):
    return profile(
        pos.z,
        (
            (0.917, "Hips"),
            (1.065, "Spine"),
            (1.204, "Chest"),
            (1.343, "UpperChest"),
        ),
    )


def axis_parameter(point, a, b):
    d = b - a
    return (point - a).dot(d) / d.length_squared


def finger_weights(pos, side):
    best = None
    for digit, chain in digit_chains[side].items():
        for index, (_, a, b) in enumerate(chain):
            t = axis_parameter(pos, a, b)
            if index == 0 and t < -0.36:
                continue
            closest = a.lerp(b, min(1.0, max(0.0, t)))
            distance = (pos - closest).length
            if best is None or distance < best[0]:
                best = (distance, digit, index, t)
    if best is None:
        return {side + "Hand": 1}
    distance, digit, index, t = best
    threshold = 0.016 if digit == "Thumb" else 0.014
    coverage = 1 - ease(threshold, threshold + 0.005, distance)
    chain = digit_chains[side][digit]
    if index == 0:
        previous = side + "Hand"
        onset = ease(-0.30, 0.27, t)
    else:
        previous = chain[index - 1][0]
        onset = ease(-0.28, 0.24, t)
    weights = mix({previous: 1}, {chain[index][0]: 1}, onset)
    if index < len(chain) - 1:
        weights = mix(weights, {chain[index + 1][0]: 1}, 0.5 * ease(0.75, 1.05, t))
    return mix({side + "Hand": 1}, weights, coverage)


def arm(pos, side, *, fingers=False):
    row = profile(
        pos.z,
        (
            (0.861, side + "Hand"),
            (0.917, side + "LowerArm"),
            (1.085, side + "LowerArm"),
            (1.185, side + "UpperArm"),
            (1.305, side + "UpperArm"),
            (1.400, side + "Shoulder"),
        ),
    )
    if fingers and pos.z < 0.886:
        row = mix(row, finger_weights(pos, side), 1 - ease(0.849, 0.883, pos.z))
    return row


def leg(pos, side):
    if pos.z < 0.082:
        return mix(
            {side + "Foot": 1}, {side + "Toes": 1}, 1 - ease(-0.122, -0.065, pos.y)
        )
    return profile(
        pos.z,
        (
            (0.078, side + "Foot"),
            (0.176, side + "LowerLeg"),
            (0.408, side + "LowerLeg"),
            (0.542, side + "UpperLeg"),
        ),
    )


def underbody(pos):
    side = "Left" if pos.x > 0 else "Right"
    if pos.z > 1.391:
        neck = mix({"UpperChest": 1}, {"Neck": 1}, ease(1.391, 1.46, pos.z))
        return mix(neck, {"Head": 1}, ease(1.455, 1.513, pos.z))
    begin = 0.145 if pos.z > 1.23 else 0.186
    arms = ease(begin, begin + 0.067, abs(pos.x)) * ease(0.675, 0.725, pos.z)
    if arms:
        return mix(torso(pos), arm(pos, side, fingers=True), arms)
    if pos.z < 0.875:
        influence = 1 - ease(0.695, 0.875, pos.z)
        return mix({"Hips": 1}, leg(pos, side), influence)
    return torso(pos)


def skirt(pos):
    # One shared drape field prevents seams between overlapping panels from splitting.
    fall = (0.74 + 0.18 * (1 - ease(0.15, 0.54, pos.z))) * (
        1 - ease(0.57, 0.985, pos.z)
    )
    knee = 0.89 * (1 - ease(0.36, 0.66, pos.z))
    left = mix({"LeftUpperLeg": 1}, {"LeftLowerLeg": 1}, knee)
    right = mix({"RightUpperLeg": 1}, {"RightLowerLeg": 1}, knee)
    return mix({"Hips": 1}, mix(right, left, ease(-0.105, 0.105, pos.x)), fall)


def weights(obj, pos):
    name = obj.name
    if obj == body or name.startswith("Fitted inner tunic"):
        return underbody(pos)
    if name.startswith("Wide sleeve"):
        side = "Left" if name.endswith(".L") else "Right"
        blend = (1 - ease(1.2, 1.415, pos.z)) * ease(0.085, 0.240, abs(pos.x))
        return mix(torso(pos), arm(pos, side), blend)
    if name.startswith(("Low cloth shoe", "Ankle wrap")):
        return leg(pos, "Left" if name.endswith(".L") else "Right")
    if name.startswith(("Inner long robe", "Outer left", "Outer right", "Outer back")):
        return skirt(pos)
    if name.startswith(("Double waist", "Front sash", "Sash wide", "Sash long")):
        return {"Hips": 1}
    if name.startswith(
        ("Wrapped upper robe", "Continuous crossed collar", "Back collar")
    ):
        return torso(pos)
    if name.startswith(
        (
            "Blue reflection",
            "Dark inset",
            "Dull pupil",
            "Raised brow",
            "Moustache",
            "Short grey sideburn",
            "Small pointed beard",
            "Hair",
            "Faceted topknot",
            "Copper-russet",
        )
    ):
        return {"Head": 1}
    if name.startswith("Low translucent"):
        return {"Hips": 1}
    raise ValueError(f"No binding policy for {name}")


meshes = [
    o
    for collection in (character, effects)
    for o in collection.objects
    if o.type == "MESH"
]
rest_positions = {
    obj: [obj.matrix_world @ v.co for v in obj.data.vertices] for obj in meshes
}
bindings = {
    obj: [clean(weights(obj, pos)) for pos in rest_positions[obj]] for obj in meshes
}
rig = build_rig(scene, "Innkeeper_FK", bones, bindings)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for spec in bones:
    edit = rig.data.edit_bones[spec["name"]]
    edit.align_roll(Vector(spec["forward"]))
    edit.use_deform = spec["deform"]
    if edit.parent and (edit.head - edit.parent.tail).length < 0.0001:
        edit.use_connect = True
bpy.ops.object.mode_set(mode="OBJECT")
for obj in meshes:
    transform = obj.matrix_world.copy()
    obj.parent = rig
    obj.matrix_world = transform
    used = {name for row in bindings[obj] for name in row}
    for group in list(obj.vertex_groups):
        if group.name not in used and group.name in rig.data.bones:
            obj.vertex_groups.remove(group)
rig.show_in_front = True
rig.data.display_type = "STICK"
collections = {
    name: rig.data.collections.new(name)
    for name in ("Body FK", "Hand FK", "Prop sockets")
}
for b in rig.data.bones:
    collection = (
        "Prop sockets"
        if b.name.startswith("Socket")
        else ("Hand FK" if any(digit in b.name for digit in digits) else "Body FK")
    )
    collections[collection].assign(b)
bpy.context.view_layer.update()
depsgraph = bpy.context.evaluated_depsgraph_get()
max_rest_error = 0
for obj, expected in rest_positions.items():
    target = obj.evaluated_get(depsgraph)
    actual = [target.matrix_world @ v.co for v in target.data.vertices]
    max_rest_error = max(
        max_rest_error, max((a - b).length for a, b in zip(actual, expected))
    )
assert max_rest_error < 0.00001
report = rig_inventory(meshes, rig)
assert report["weights_valid"], report
report["rest_max_error_m"] = max_rest_error
report["joint_specs"] = bones
report["scope"] = "editable FK / neutral A pose / tested representative poses"
(args.output / "innkeeper-rig-validation.json").write_text(
    json.dumps(report, indent=2) + chr(10)
)
scene["Asset stage"] = "Skinned FK innkeeper, neutral A pose, with prop sockets"
rig["Instructions"] = (
    "Pose Mode: Body FK and Hand FK. Rotation only; Root may be translated."
)
rig["Prop sockets"] = (
    "SocketLedger belongs to LeftLowerArm; SocketLampHook belongs to RightHand."
)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(args.output / "innkeeper-ghost-rigged.blend"))
for obj in meshes:
    obj.select_set(True)
bpy.ops.export_scene.gltf(
    filepath=str(args.output / "innkeeper-ghost-rigged.glb"),
    export_format="GLB",
    use_selection=True,
    export_animations=False,
    export_extras=True,
    export_skins=True,
    export_def_bones=False,
    export_all_influences=False,
)
