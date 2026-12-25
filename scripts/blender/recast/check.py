"""Test the actual exported meshes in Blender at rest and two arm poses."""

import sys, json
from pathlib import Path

sys.path[:0] = [
    str(Path(__file__).parent.resolve()),
    str(Path(".agents/skills/blender-python-modeling/scripts").resolve()),
]
from studio import B, w, files, load, bones, meshes, shoot
from gnm_triposg import contact_counts
from mathutils import Matrix
from math import radians
import numpy as np

out = w / "delivery"


def pose(rig, amount):
    rig.data.pose_position = "POSE"
    for b in rig.pose.bones:
        b.matrix_basis = Matrix.Identity(4)
    B.context.view_layer.update()
    for segment in ("upperarm", "forearm", "head"):
        for b in rig.pose.bones:
            if b.name.lower().replace("_", "").split(".")[0] != segment:
                continue
            axis, angle = {
                "upperarm": ("Y", -34 if b.name.endswith(".L") else 34),
                "forearm": ("X", -51),
                "head": ("Z", 19),
            }[segment]
            t = Matrix.Translation(b.matrix.translation)
            b.matrix = (
                t
                @ Matrix.Rotation(radians(angle * amount), 4, axis)
                @ t.inverted()
                @ b.matrix
            )
        B.context.view_layer.update()


def check(f):
    load(f)
    labels = set(bones())

    def keys():
        return [
            k.name
            for o in meshes()
            if o.data.shape_keys
            for k in o.data.shape_keys.key_blocks[1:]
        ]

    expected = keys()
    load(out / f.name)
    assert set(bones()) == labels and keys() == expected
    rig = next(o for o in B.context.scene.objects if o.type == "ARMATURE")
    body = B.data.objects["GNM Body"]
    sleeve = B.data.objects["Sleeves"]
    report = {"keys": expected, "poses": []}
    for obj in (body, sleeve):
        assert all(
            abs(sum(g.weight for g in v.groups) - 1) < 0.001 for v in obj.data.vertices
        )
    for t in [0, 0.5, 1]:
        pose(rig, t)
        row = contact_counts([1], sleeve, [body])[0]
        row["amount"] = t
        dg = B.context.evaluated_depsgraph_get()
        for obj in (body, sleeve):
            evaluated = obj.evaluated_get(dg)
            points = np.array(
                [evaluated.matrix_world @ v.co for v in evaluated.data.vertices]
            )
            assert np.isfinite(points).all()
            row[obj.name] = float(np.ptp(points[:, 0]))
        report["poses"].append(row)
    assert abs(report["poses"][2]["GNM Body"] - report["poses"][0]["GNM Body"]) > 0.015
    print("QA", f.stem, report["poses"], flush=True)
    (out / (f.stem + "-check.json")).write_text(json.dumps(report, indent=2))
    j = bones()
    h = (j["neck"].z - j["foot.l"].z) / 1.32
    shoot(
        out / (f.stem + "-pose.png"),
        (0, 0, j["foot.l"].z + 0.766 * h),
        2.13 * h,
        -0.41,
        768,
    )


for f in files:
    if f.stem in sys.argv:
        check(f)
