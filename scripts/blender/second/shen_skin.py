"""Transfer Blender garment binds to pristine v13, preserving animation bases,
sparse facial deltas, materials and original vertex ordering byte-for-byte.
"""

import json
import sys
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.spatial import cKDTree
from runtime import Asset

src, weights, dst = map(Path, sys.argv[1:])
a = Asset(src)
assert len(a.joints) == 93 and src.resolve() != dst.resolve()
data = json.loads(weights.read_text())
inverse = list(a.array(a.skin["inverseBindMatrices"]))
basis = np.eye(4)
basis[:3, :3] = Rotation.from_euler("x", -90, degrees=True).as_matrix()
index = {a.nodes[j]["name"]: i for i, j in enumerate(a.joints)}
for name, (parent, matrix) in data["bones"].items():
    parent_id = a.by_name[parent]
    frame = basis @ matrix
    local = np.linalg.solve(a.frame[parent_id], frame)
    index[name] = len(a.joints)
    a.nodes[parent_id].setdefault("children", []).append(len(a.nodes))
    a.joints.append(len(a.nodes))
    a.nodes.append(
        dict(
            name=name,
            translation=local[:3, 3].tolist(),
            rotation=Rotation.from_matrix(local[:3, :3]).as_quat().tolist(),
        )
    )
    inverse.append(np.linalg.inv(frame).T.flatten())
a.skin["inverseBindMatrices"] = a.add(inverse, "MAT4")
assert len(index) == 103
for name, vertices in data["parts"].items():
    # Import splits by material and removes unused vertices. Require matching
    # weights on every duplicated point instead of a nearest-surface transfer.
    table = {}
    for point, groups, pos in vertices:
        key = tuple(point)
        previous = table.setdefault(key, (groups, pos))
        assert previous == (groups, pos)
    keys = list(table)
    tree = cKDTree(keys)
    (mesh,) = [m for m in a.doc["meshes"] if m["name"] == name]
    shared = {}
    for prim in mesh["primitives"]:
        attrs = prim["attributes"]
        joints, weights = [a.array(attrs[k]) for k in ("JOINTS_0", "WEIGHTS_0")]
        points = shared.setdefault(attrs["POSITION"], a.array(attrs["POSITION"]))
        ids = np.unique(a.array(prim["indices"]))
        errors, nearest = tree.query(points[ids])
        assert errors.max() < 1e-6, name
        for i, k0 in zip(ids, nearest):
            groups, points[i] = table[keys[k0]]
            joints[i], weights[i] = 0, 0
            for k, (bone, amount) in enumerate(groups.items()):
                joints[i, k], weights[i, k] = index[bone], amount
        a.replace(attrs["JOINTS_0"], joints)
        a.replace(attrs["WEIGHTS_0"], weights)
    for slot, points in shared.items():
        a.replace(slot, points)
a.save(dst)
