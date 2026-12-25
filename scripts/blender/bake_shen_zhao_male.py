"""Bake HF male_actions onto the production bind pose. Python 3 + scipy, Blender 4.3 and Godot 4.7.
Run from repository root: python scripts/blender/bake_shen_zhao_male.py ./male_actions "${TMPDIR:-$PWD}"/new.res
The output must be separate from the production resource.
"""

import json
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation as Rot

PROJECT = Path("prototypes/gui_deng_town").resolve()
FBX = """
import bpy,json,sys
src,out=sys.argv[-2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=src)
rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
def matrix(b,m):
    return [list(row) for row in rig.matrix_world@m]
data=[{b.name.split(':')[-1]:matrix(b,b.matrix_local) for b in rig.data.bones}]
start,end=rig.animation_data.action.frame_range
for frame in range(round(start),round(end)+1):
    bpy.context.scene.frame_set(frame)
    data.append({b.name.split(':')[-1]:matrix(b,b.matrix) for b in rig.pose.bones})
json.dump(data,open(out,'w'))
"""
C = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]])
I = np.eye(3)
norm = np.linalg.norm


def unit(v):
    return v / norm(v)


def swing(a, b):
    a, b = unit(a), unit(b)
    return Rot.from_quat(np.r_[np.cross(a, b), 1 + a @ b]).as_matrix()


def bind():
    with (PROJECT / "assets/shen-zhao.glb").open("rb") as f:
        f.seek(12)
        data = json.loads(f.read(struct.unpack("<II", f.read(8))[0]))
        f.read(8)
        buf = f.read()

    def read(index):
        a = data["accessors"][index]
        off = data["bufferViews"][a["bufferView"]]["byteOffset"] + a.get(
            "byteOffset", 0
        )
        size = 3 if a["type"] == "VEC3" else 4
        dtype = {5126: "<f4", 5121: "u1", 5123: "<u2"}[a["componentType"]]
        return np.frombuffer(buf, dtype, size * a["count"], off).reshape(-1, size)

    rest, base, parent = {}, {}, {}

    def visit(index, p):
        node = data["nodes"][index]
        k = node["name"]
        parent[k] = p
        base[k] = base.get(p, np.zeros(3)) + rest.get(p, I) @ node.get(
            "translation", [0, 0, 0]
        )
        rest[k] = (
            rest.get(p, I)
            @ Rot.from_quat(node.get("rotation", [0, 0, 0, 1])).as_matrix()
        )
        for child in node.get("children", []):
            visit(child, k)

    visit(next(i for i, v in enumerate(data["nodes"]) if v["name"] == "Root"), None)
    attrs = data["meshes"][1]["primitives"][0]["attributes"]
    verts, weights, joints = [
        read(attrs[k]) for k in ["POSITION", "WEIGHTS_0", "JOINTS_0"]
    ]
    toes = [
        i
        for i, k in enumerate(data["skins"][0]["joints"])
        if data["nodes"][k]["name"].startswith("Toes.")
    ]
    toe_weight = np.sum(weights * np.isin(joints, toes), axis=1)
    return rest, base, parent, np.column_stack([verts, toe_weight])[verts[:, 1] < 0.115]


REST, B, PARENT, BOOTS = bind()


def pose(frame, rest, run, phase):
    pos = {k: C @ np.array(v)[:3, 3] for k, v in frame.items()}

    def delta(key):
        cur = np.array(frame[key])[:3, :3]
        ref = np.array(rest[key])[:3, :3]
        return Rot.from_matrix(C @ cur @ np.linalg.inv(ref) @ C.T).as_matrix()

    rot = {
        "Root": I,
        "Pelvis": delta("Hips"),
        "Spine": delta("Spine"),
        "Chest": delta("Spine2"),
        "Neck": delta("Neck"),
        "Head": delta("Head"),
    }
    # In-place pelvis travel, with vertical offset solved from both boot soles below.
    hips = pos["Hips"]
    pelvis = np.array(
        [
            hips[0] - (0 if run else 0.018),
            0.91 + 0.88 * (hips[1] - (0.95 if run else 0.99)),
            hips[2] - 0.032,
        ]
    )
    legs = []
    for side, src, sign, contact in [
        ("L", "Left", 1, 0.35 if run else 0.30),
        ("R", "Right", -1, 0.85 if run else 0.80),
    ]:
        cl, arm, fore, hand, th, shin, foot, toe = [
            name + "." + side
            for name in [
                "Clavicle",
                "UpperArm",
                "Forearm",
                "Hand",
                "Thigh",
                "Shin",
                "Foot",
                "Toes",
            ]
        ]
        rot[cl] = delta(src + "Shoulder")
        # Preserve axial roll while aligning each A-pose segment to the source T-pose.
        for k, end, key, child in [
            (arm, fore, "Arm", "ForeArm"),
            (fore, hand, "ForeArm", "Hand"),
        ]:
            target = pos[src + child] - pos[src + key]
            target[0] += sign * (0.04 if k == arm else 0.012)
            r = delta(src + key)
            rot[k] = swing(r @ (B[end] - B[k]), target) @ r
        rot[hand] = delta(src + "Hand") @ delta(src + "ForeArm").T @ rot[fore]
        rot[foot] = delta(src + "Foot")
        rot[toe] = delta(src + "ToeBase")
        source = pos[src + "Foot"]
        points = BOOTS[sign * BOOTS[:, 0] > 0]
        boot = points[:, :3] - B[foot]
        # The front of the shoe rolls around the toe pivot, not the ankle.
        toe_offset = points[:, :3] - B[toe]
        low = (
            boot @ rot[foot].T + points[:, 3:] * (toe_offset @ (rot[toe] - rot[foot]).T)
        )[:, 1].min()
        # Source toe and heel heights decide airborne clearance, including flight.
        air = max(0.0, min(source[1] - 0.09, pos[src + "ToeBase"][1] - 0.006))
        t = (phase - contact + 0.25) % 1 - 0.25
        # No flight in the walk. Ease lift and heel strike around the support window.
        end = 0.20 if run else 0.51
        lift = np.clip(max(-t, t - end) / 0.09, 0.0, 1.0)
        air *= lift * lift * (3 - 2 * lift)
        stride = 2.223 if run else 1.449
        span = 0.202 if run else 0.446
        blend = np.clip(min(t + 0.115, span + 0.115 - t) / 0.115, 0.0, 1.0)
        blend = blend * blend * (3.0 - 2.0 * blend)
        z = source[2] * (0.756 if run else 0.81) - 0.018
        planted = (0.23 if run else 0.306) - stride * t
        x = sign * max(0.078, sign * (source[0] - (0 if run else 0.018)) + 0.031)
        ankle = np.array(
            [
                x * (1 - blend) + sign * 0.106 * blend,
                0.005 - low + air * 0.82,
                z * (1 - blend) + planted * blend,
            ]
        )
        offset = rot["Pelvis"] @ (B[th] - B["Pelvis"])
        a, b = norm(B[shin] - B[th]), norm(B[foot] - B[shin])
        gap = ankle - pelvis - offset
        limit = (
            ankle[1]
            + np.sqrt((a + b - 0.002) ** 2 - gap[0] ** 2 - gap[2] ** 2)
            - offset[1]
        )
        pelvis[1] = min(limit, pelvis[1])
        legs.append((th, shin, foot, offset, ankle, a, b, src, sign))
    for th, shin, foot, offset, ankle, a, b, src, sign in legs:
        hip = pelvis + offset
        axis = unit(ankle - hip)
        distance = norm(ankle - hip)
        along = (a * a - b * b + distance * distance) / (2 * distance)
        pole = pos[src + "Leg"] - pos[src + "UpLeg"]
        pole[0] = 0.013 * sign
        pole[2] += 0.069
        knee = (
            hip
            + axis * along
            + unit(pole - axis * (axis @ pole)) * np.sqrt(max(0, a * a - along * along))
        )
        rot[th] = swing(B[shin] - B[th], knee - hip)
        rot[shin] = swing(B[foot] - B[shin], ankle - knee)
    result = {"Pelvis.pos": (pelvis - B["Root"]).tolist()}
    for k, p in PARENT.items():
        if p is None:
            continue
        local = (rot[p] @ REST[p]).T @ rot[k] @ REST[k]
        result[k] = Rot.from_matrix(local).as_quat().tolist()
        if k.startswith(("Thigh", "Shin")):
            result[k + ".pos"] = (REST[p].T @ (B[k] - B[p])).tolist()
    return result


def bake(src, tmp, run):
    out = tmp / "source.json"
    subprocess.run(
        [
            "blender",
            "-b",
            "-t",
            "3",
            "--python-exit-code",
            "1",
            "--python-expr",
            FBX,
            "--",
            src,
            out,
        ],
        check=True,
    )
    rest, *frames = json.loads(out.read_text())
    n = len(frames) - 1
    assert n == (42 if run else 61)
    # Rotate the run cycle to put landing on the existing audio and IK phase.
    keys = [
        pose(frames[(i + (2 if run else 0)) % n], rest, run, i / n) for i in range(n)
    ]
    return dict(clip=src.name, seconds=0.78 if run else 1.38, keys=keys + [keys[0]])


if __name__ == "__main__":
    folder = Path(sys.argv[1]).resolve()
    dest = Path(sys.argv[2]).resolve()
    assert dest.suffix == ".res" and PROJECT not in dest.parents
    with tempfile.TemporaryDirectory() as work:
        tmp = Path(work)
        data = {
            k: bake(folder / f, tmp, k == "Run")
            for k, f in [("Walk", "Walking.fbx"), ("Run", "Running (1).fbx")]
        }
        path = tmp / "keys.json"
        path.write_text(json.dumps(data, allow_nan=False))
        script = Path("scripts/godot/bake_shen_zhao_male.gd").resolve()
        subprocess.run(
            ["godot", "--headless", "--script", script, "--", path, dest],
            cwd=PROJECT,
            check=True,
        )
