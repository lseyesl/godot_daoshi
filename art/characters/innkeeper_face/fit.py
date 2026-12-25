"""Rebuild the neutral candidate and target bank for the keeper study."""

import sys
from hashlib import sha256
from pathlib import Path

folder = Path(__file__).resolve().parent
sys.path.insert(
    0, str(folder.parents[2] / ".agents/skills/blender-python-modeling/scripts")
)
weights, landmarks, out = map(Path, sys.argv[1:])
out.mkdir(parents=True, exist_ok=False)


def require(file, digest):
    if sha256(file.read_bytes()).hexdigest() != digest:
        raise ValueError(str(file))


require(
    weights / "gnm_head.npz",
    "89bfb586614cf9baf7afbbe552877d6e96ea9d1877117fb8d01ebca0b0a2fc44",
)
require(
    folder / "original.png",
    "e600d5d448b4f0c7cb6e28a23619826e6c2630dfdf0fee45a09e635eb299c3f0",
)
require(landmarks, "d8b6066a87ca37c48bcf4d0834542db841709b65cb983e873fa1e441a22219d0")
from gnm_head import optimize, project
from gnm_batch import generate
import numpy as np, json

# 600 x 375 Godot front orthographic image. Mirrored cheek constraints remove slight rest asymmetry.
points = {
    0: (231, 190),
    3: (244, 242),
    5: (259, 272),
    8: (300, 305),
    11: (341, 272),
    13: (356, 242),
    16: (369, 190),
    17: (249, 170),
    19: (264, 165),
    21: (287, 167),
    22: (313, 167),
    24: (336, 165),
    26: (351, 170),
    27: (300, 186),
    30: (300, 225),
    31: (286, 228),
    33: (300, 233),
    35: (314, 228),
    36: (255, 187),
    39: (285, 188),
    42: (315, 188),
    45: (345, 187),
    48: (279, 250),
    54: (321, 250),
    62: (300, 249),
    57: (300, 256),
}
a = np.loadtxt(landmarks)[list(points)]
v = np.load(weights / "gnm_head.npz")
mean = v["template_vertex_positions"]
basis = v["vertex_identity_basis"]


def lm(x):
    return (x[..., a[:, ::2].astype(int), :] * a[:, 1::2, None]).sum(-2)


p = lm(mean)
b = lm(basis)
t = np.array(list(points.values()))
train = ~np.isin(list(points), [5, 11, 19, 24, 31, 35, 57])
c, h = optimize(p[train], b[:, train], np.zeros(len(b)), t[train], 9.0, 25, 6.0)
for name, co in [("A", c * 0), ("B", c * 0.5), ("C", c)]:
    verts = mean + np.einsum("i,ijk->jk", co, basis)
    px, cam = project(lm(verts), t, train)
    print(
        name,
        cam,
        np.sqrt(np.mean(np.sum((px - t) ** 2, 1)[~train])),
        verts.min(0),
        verts.max(0),
    )
    np.savez(out / (name + ".npz"), vertices=verts, quads=v["quads"], identity=co)
print(np.round(lm(verts), 3))
recipes = json.loads((folder / "recipes.json").read_text())
d = generate(weights / "gnm_openxr_head.npz", out / "C.npz", recipes)
np.savez(out / "bank.npz", **d, template=mean, cam=cam)
