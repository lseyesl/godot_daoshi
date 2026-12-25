"""Exercise GLB skinning, not a rendered impostor or the source rig."""

import json
import os
import sys
from pathlib import Path

import bpy as B
import bmesh
import numpy as np
from mathutils import Matrix

sys.path[:0] = [
    str(Path(__file__).parent.resolve()),
    str(Path(__file__).parent.parent.resolve() / "recast"),
    str(Path(".agents/skills/blender-python-modeling/scripts").resolve()),
]
from gnm_triposg import contact_counts
from profiles import P
from studio import shoot

w = Path(os.environ.get("RECAST_DIR", ".local/recast/v02")).resolve() / "models"


def check(key):
    B.ops.wm.read_factory_settings(use_empty=True)
    B.ops.import_scene.gltf(filepath=str(w / (key + ".glb")))
    rig = next(o for o in B.context.scene.objects if o.type == "ARMATURE")
    body = B.data.objects["Body"]
    coat = B.data.objects.get("Tailored_" + key) or B.data.objects["Coat"]
    sleeves = [B.data.objects["Sleeve" + str(i)] for i in range(2)] if coat.name == "Coat" else []
    h = P[key].height
    result = {"bones": len(rig.data.bones), "samples": []}
    for obj in [body, coat, *sleeves]:
        assert all(
            abs(sum(g.weight for g in v.groups) - 1) < 0.002 for v in obj.data.vertices
        )
    if not sleeves:
        # Isolate the outer arms in rest space, then deform them with the imported rig.
        arms = body.copy()
        arms.data = body.data.copy()
        B.context.collection.objects.link(arms)
        bm = bmesh.new()
        bm.from_mesh(arms.data)
        central = [v for v in bm.verts if abs((arms.matrix_world @ v.co).x) < 0.24]
        bmesh.ops.delete(bm, geom=central, context="VERTS")
        assert len(bm.faces)
        bm.to_mesh(arms.data)
        bm.free()
        arms.hide_render = True
        B.context.view_layer.update()
        rest = np.array([v.co for v in coat.data.vertices])
        _, indices, inverse = np.unique(rest, axis=0, return_index=True, return_inverse=True)
        twins = indices[inverse.ravel()]
        assert len(indices) < len(rest)
    walking = w.parent.name in ("v04", "v05", "v06", "v07")
    poses = [(0, 0), (0.5, 0), (1, 0)]
    if walking:
        poses.extend([(0.55, -1), (0.55, 1)])
    for t, step in poses:
        for b in rig.pose.bones:
            b.matrix_basis = Matrix.Identity(4)
        B.context.view_layer.update()
        for label, angle, axis in [
            ("left_arm", -0.48, "Y"),
            ("right_arm", 0.48, "Y"),
            ("left_elbow", -0.72, "X"),
            ("right_elbow", -0.72, "X"),
            ("head", 0.28, "Z"),
            ("left_leg", -step*0.63, "X"),
            ("right_leg", step*0.63, "X"),
            ("left_knee", -0.42*abs(step), "X"),
            ("right_knee", -0.42*abs(step), "X"),
        ]:
            b = rig.pose.bones[label]
            a = Matrix.Translation(b.matrix.translation)
            b.matrix = a @ Matrix.Rotation(angle * t, 4, axis) @ a.inverted() @ b.matrix
            B.context.view_layer.update()
        row = {"amount": t, "step": step}
        for obj in sleeves:
            row[obj.name] = contact_counts([1], obj, [body])[0]["garment_faces"]["Body"]
        dg = B.context.evaluated_depsgraph_get()
        if not sleeves:
            hits = contact_counts([1], coat, [body, arms])[0]["garment_faces"]
            row["whole_outfit_contacts"] = hits["Body"]
            row["arm_contacts"] = hits[arms.name]
        for obj in [body, coat, *sleeves]:
            ev = obj.evaluated_get(dg)
            pts = np.array([ev.matrix_world @ v.co for v in ev.data.vertices])
            assert np.isfinite(pts).all()
            if not sleeves and obj == coat:
                gap = np.linalg.norm(pts - pts[twins], axis=1).max()
                row["max_split_gap_m"] = float(gap)
                assert gap < 1e-5
            row[obj.name + "-span"] = float(np.ptp(pts[:, 0]))
        result["samples"].append(row)
        if walking and t == 1 and "--fast" not in sys.argv:
            shoot(w / (key + "-pose.png"), (0, 0, .50*h), 1.18*h, -.44, 740)
        if "--fast" not in sys.argv and not t and key == "shen-zhao":
            shoot(w / (key + "-rear.png"), (0, 0, 0.50 * h), 1.18 * h, 2.78, 820)
    assert abs(result["samples"][0]["Body-span"] - row["Body-span"]) > 0.02
    print(key, result, flush=True)
    (w / (key + "-qa.json")).write_text(json.dumps(result, indent=2))
    if "--fast" in sys.argv:
        return
    if walking:
        shoot(w / (key + "-step.png"), (0, 0, 0.50 * h), 1.18 * h, 1.10, 740)
    else:
        shoot(w / (key + "-pose.png"), (0, 0, 0.50 * h), 1.18 * h, -0.44, 740)


for k in sys.argv[sys.argv.index("--") + 1 :]:
    if k != "--fast":
        check(k)
