"""Blender 4.3.2. Build the innkeeper or a named town spirit from a calibrated key bank."""

import bpy, bmesh, sys, numpy as np
from mathutils.bvhtree import BVHTree
from mathutils import Vector, geometry
from pathlib import Path

root = Path(__file__).resolve().parents[3]
home = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
if any((home / name).exists() for name in ["sample.blend", "sample.glb"]):
    raise FileExistsError("Use a fresh staging directory")
sys.path.insert(0, str(root / ".agents/skills/blender-python-modeling/scripts"))
from gnm_keys import axes

sys.path.insert(0, str(Path(__file__).resolve().parent))
from weld import merge_neck, stitch

args = sys.argv[sys.argv.index("--") + 1 :]
npc = args[2] if len(args) > 2 else ""
if npc:
    from npc_profiles import PROFILES, BROWS, open_rig, fit

    body = open_rig(root / "art/characters/spirits_folklore/rigs", npc)
    rig = body.find_armature()
else:
    bpy.ops.wm.open_mainfile(
        filepath=str(root)
        + "/art/characters/spirits_folklore/rigs/bridge-innkeeper.blend",
        load_ui=False,
        use_scripts=False,
    )
    body = bpy.data.objects["geometry_0"]
    rig = body.find_armature()
    bm = bmesh.new()
    bm.from_mesh(body.data)
    merge_neck(bm)
    bmesh.ops.bisect_plane(
        bm,
        geom=bm.verts[:] + bm.edges[:] + bm.faces[:],
        plane_co=(0, 0, 0.317),
        plane_no=(0, 0, 1),
        dist=0.000001,
    )
    # Keep the original textured neckline. The cut rises behind the jaw
    # to retain the back collar without bringing back the original chin.
    bmesh.ops.bisect_plane(
        bm,
        geom=bm.verts[:] + bm.edges[:] + bm.faces[:],
        plane_co=(0, 0, 0.331),
        plane_no=(0, -0.45, 1),
        dist=1.0e-7,
    )
    # Cut the original painted crown along a height profile from temple to nape.
    # Store height in a custom layer so bisect interpolates it together with the UVs.
    height = bm.verts.layers.float.new("rest_height")
    for pt in bm.verts:
        a, b, c = pt.co
        pt[height] = c
        rim = np.interp(
            b,
            [-0.053, -0.043, -0.032, -0.019, -0.005, 0.006, 0.014, 0.027, 0.041],
            [0.442, 0.439, 0.425, 0.416, 0.412, 0.403, 0.38, 0.364, 0.355],
        )
        if b > -0.006 and abs(a) > 0.041:
            rim += min(0.024, (abs(a) - 0.041) * 3.0)
        pt.co.z -= rim
    bmesh.ops.bisect_plane(
        bm,
        geom=bm.verts[:] + bm.edges[:] + bm.faces[:],
        plane_co=(0, 0, 0),
        plane_no=(0, 0, 1),
        dist=1e-7,
    )

    # Remove the old face and nape all the way around the neck.
    def in_gap(f):
        center = f.calc_center_median()
        return center.z < 0 and sum(p[height] for p in f.verts) / len(f.verts) > max(
            0.317, 0.331 + 0.45 * center.y
        )

    bmesh.ops.delete(bm, geom=[f for f in bm.faces if in_gap(f)], context="FACES")
    # Turn the cut edge inward beneath the moving scalp. Keep the texture
    # coordinates of the outer rim on the return so it samples the painted hair.
    edges = [
        e
        for e in bm.edges
        if e.is_boundary and all(abs(p.co.z) < 1.0e-5 for p in e.verts)
    ]

    def fold_rim(edges, dz, scale_x, scale_y, offset_y=0.0):
        inset = {}
        uv_layer = bm.loops.layers.uv.active
        for edge in edges:
            loop = edge.link_loops[0]
            l, r = loop.vert, loop.link_loop_next.vert
            for p in (l, r):
                if p not in inset:
                    vnew = bm.verts.new(p.co, p)
                    vnew[height] = p[height] + dz
                    vnew.co.x *= scale_x
                    vnew.co.y = p.co.y * scale_y + offset_y
                    inset[p] = vnew
            lip = bm.faces.new([r, l, inset[l], inset[r]])
            if dz >= 0:
                lip.smooth = loop.face.smooth = True
            for dst, src in zip(
                lip.loops, [loop.link_loop_next, loop, loop, loop.link_loop_next]
            ):
                dst[uv_layer].uv = src[uv_layer].uv

    fold_rim(edges, -0.003, 0.77, 0.69)
    for pt in bm.verts:
        pt.co.z = pt[height]
        if pt.co.y < -0.030 and pt.co.z > 0.395:
            blend = np.clip((-pt.co.y - 0.030) / 0.021, 0, 1) * np.clip(
                (0.454 - pt.co.z) / 0.012, 0, 1
            )
            pt.co.y += 0.0048 * blend
            pt.co.z -= 0.0012 * blend
        if pt.co.x < -0.030 and pt.co.z > 0.4:
            pt.co.x += (
                0.0048
                * np.clip((abs(pt.co.x) - 0.030) / 0.012, 0, 1)
                * np.clip((0.456 - pt.co.z) / 0.022, 0, 1)
            )
    bm.verts.layers.float.remove(height)
    bm.to_mesh(body.data)
    bm.free()
print("BODY", len(body.data.loop_triangles))
for p in body.data.vertices:
    if len(p.groups) > 4:
        pairs = sorted([(g.weight, g.group) for g in p.groups], reverse=True)
        for weight, idx in pairs[4:]:
            body.vertex_groups[idx].remove([p.index])
        for weight, idx in pairs[:4]:
            body.vertex_groups[idx].add(
                [p.index], weight / sum(w for w, i in pairs[:4]), "REPLACE"
            )
d = np.load(home / "bank.npz")
v = d["vertices"]
base = d["template"]
q = d["quads"]
ds = d["deltas"]
gs = dict(zip(d["group_names"], d["groups"]))
# Front-facing Godot calibration, old collar axis and bun retained.
scale = 0.616


def place(p):
    return (axes(p) * scale + [0, 0.014, 0.215]).astype("f")


xyz = place(v)
delta = axes(ds) * scale
keep = v[q, 1].min(1) > 0.151
keep &= ~np.any(gs["eye_exteriors"][q] > 0.5, axis=1)
q = q[keep]
for i, p in enumerate(v):
    if p[1] < 0.222 and p[2] < 0.108:
        t = np.clip((0.222 - p[1]) / 0.060, 0, 1)
        t *= np.clip((0.108 - p[2]) / 0.028, 0, 1)
        width = 0.022 + 0.004 * np.clip((0.175 - p[1]) / 0.024, 0, 1)
        angle = np.arctan2(p[0], p[2] - 0.020)
        xyz[i, 0] = xyz[i, 0] * (1 - t) + width * np.sin(angle) * t
        xyz[i, 1] = xyz[i, 1] * (1 - t) + (-0.008 - 0.024 * np.cos(angle)) * t
        delta[:, i] *= 1 - t
# Overlap the inner neck with the robe. Keep the jaw and mouth free.
inset = np.clip((0.348 - xyz[:, 2]) / 0.029, 0, 1) * np.clip(
    (xyz[:, 1] + 0.050) / 0.016, 0, 1
)
xyz[:, 0] *= 1 - 0.19 * inset
xyz[:, 1] += inset * (0.004 - 0.16 * xyz[:, 1])
colors = np.tile([0.48, 0.335, 0.216], (len(v), 1))
x, y, z = base.T
u = abs(x)


def dye(mask, c):
    colors[mask] = c


def zone(name):
    return gs[name] > 0.5


colors *= 1 - 0.26 * np.exp(-(((y - 0.294) / 0.008) ** 2))[:, None]
dye(zone("ears"), [0.43, 0.265, 0.163])
dye(zone("upper_lip"), [0.28, 0.135, 0.10])
dye(zone("lower_lip"), [0.42, 0.218, 0.161])
dye(zone("mouth_sock"), [0.055, 0.009, 0.008])
dye(zone("tongue") | zone("gums"), [0.32, 0.066, 0.052])
dye(zone("teeth"), [0.66, 0.52, 0.36])
dye(zone("eyes"), [0.67, 0.57, 0.425])
dye(zone("irises"), [0.061, 0.026, 0.013])
dye(zone("pupils"), [0.005, 0.003, 0.003])

hair = [0.052, 0.039, 0.037]
colors *= (
    1.0
    - (
        0.095
        * np.exp(-(((y - 0.286) / 0.003) ** 2))
        * np.exp(-(((u - 0.032) / 0.016) ** 2))
        * (z > 0.092)
    )[:, None]
)
colors *= (1.0 - 0.18 * np.clip((0.202 - y) / 0.028, 0, 1))[:, None]

# Keep the moving forehead beneath the original painted crown.
a, b, c = xyz.T
crown = np.clip((c - 0.441) / 0.016, 0, 1)
back = np.clip((b - 0.002) / 0.026, 0, 1) * np.clip((c - 0.352) / 0.023, 0, 1)
tuck = np.maximum(crown, back) * zone("skin_exterior")
xyz[:, 0] *= 1 - 0.18 * tuck
xyz[:, 1] -= 0.23 * tuck * (b + 0.009)
xyz[:, 2] -= 0.014 * crown**2
xyz[:, 1] -= (
    0.0043 * np.clip((-b - 0.033) / 0.018, 0, 1) * np.clip((c - 0.412) / 0.027, 0, 1)
)
rim = np.interp(
    b,
    [-0.054, -0.046, -0.036, -0.030, -0.022, -0.015, -0.006, 0.001, 0.013, 0.025],
    [0.441, 0.436, 0.423, 0.41, 0.383, 0.368, 0.382, 0.404, 0.384, 0.37],
)
rim -= 0.002 * np.maximum(0, 1 - abs(a) / 0.015) * (b < -0.049)
cap = (c > rim) & zone("skin_exterior") & ~zone("ears")
locks = (
    (abs(c - rim) < 0.005)
    & (c > 0.36)
    & (b < -0.005)
    & zone("skin_exterior")
    & ~zone("ears")
)
dye(cap, hair)
side = (abs(a) > 0.031) & (b > -0.027) & (b < -0.007) & (c > 0.368) & (c < 0.423)
transition = np.clip((c - rim + 0.002) / 0.006, 0, 1)
dye(zone("irises") & (y > 0.3045) & ((u - 0.0308) < -0.001), [0.24, 0.188, 0.135])


# Local brush marks are attached to the rest mesh. Positive Y is up in GNM coordinates.
def wash(mask, hue, strength):
    a = np.clip(mask * strength, 0, 1)[:, None]
    colors[:] = colors * (1 - a) + np.array(hue) * a


def brush(cx, cy, w, h, slope=0):
    return np.exp(-(((u - cx) / w) ** 2) - ((y - cy - slope * (u - cx)) / h) ** 2)


skin = zone("skin_exterior") & ~zone("ears") & (z > 0.062)
front = np.clip((z - 0.048) / 0.055, 0, 1)
bone = brush(0.048, 0.277, 0.027, 0.022, 0.35)
jaw = brush(0.041, 0.216, 0.027, 0.036, 0.58)
bridge = brush(0.0, 0.282, 0.009, 0.026)
# Flatten the cheek plane and widen the mandibular angle. Keep the lip contact line intact.
xyz[:, 0] *= 1 + front * (
    0.019 * bone + 0.085 * jaw + 0.045 * brush(0, 0.20, 0.022, 0.014)
)
xyz[:, 1] -= (0.001 * bone + 0.0021 * bridge + 0.0011 * jaw) * skin
xyz[:, 1] += 0.002 * brush(0.038, 0.248, 0.017, 0.015) * skin
eyes = np.exp(-(((u - 0.031) / 0.025) ** 4) - ((y - 0.301) / 0.015) ** 4) * front
eyes[zone("eyes")] = 1.0
xyz[:, 2] -= 0.29 * eyes * (xyz[:, 2] - 0.399)
delta[:, :, 2] *= (1 - 0.29 * eyes)[None, :]
xyz[:, 0] *= 1 - 0.048 * eyes
delta[:, :, 0] *= (1 - 0.048 * eyes)[None, :]
colors *= np.array([0.91, 0.96, 1.08])
dye(zone("eyes"), [0.46, 0.382, 0.28])
dye(zone("irises"), [0.038, 0.027, 0.023])
dye(zone("pupils"), [0.009, 0.005, 0.004])
wash(brush(0.034, 0.295, 0.025, 0.014, 0.08) * skin, [0.205, 0.127, 0.099], 0.61)
wash(brush(0.034, 0.288, 0.018, 0.0026, 0.12) * skin, [0.185, 0.125, 0.115], 0.71)
wash(brush(0.047, 0.298, 0.008, 0.0018, -0.25) * skin, [0.16, 0.102, 0.088], 0.56)
wash(brush(0.01, 0.313, 0.004, 0.018, 0.4) * skin, [0.23, 0.138, 0.087], 0.43)
wash(brush(0.029, 0.339, 0.025, 0.002, 0.06) * skin, [0.268, 0.184, 0.133], 0.39)
wash(brush(0.018, 0.333, 0.027, 0.0017, 0.04) * skin, [0.26, 0.162, 0.103], 0.3)
wash(bridge * skin, [0.584, 0.438, 0.302], 0.46)
wash(brush(0.013, 0.276, 0.005, 0.019, -0.7) * skin, [0.222, 0.15, 0.107], 0.44)
wash(brush(0.024, 0.241, 0.003, 0.019, -1.76) * skin, [0.203, 0.112, 0.079], 0.76)
wash(brush(0.030, 0.242, 0.004, 0.018, -1.76) * skin, [0.546, 0.38, 0.28], 0.45)
wash(bone * skin, [0.547, 0.375, 0.258], 0.53)
wash(brush(0.046, 0.253, 0.017, 0.014, 0.54) * skin, [0.294, 0.162, 0.11], 0.55)
wash(brush(0.02, 0.231, 0.012, 0.006, -0.28) * skin, [0.185, 0.106, 0.083], 0.63)
wash((zone("lower_lip") | zone("upper_lip")), [0.29, 0.165, 0.12], 0.58)
wash(zone("ears"), [0.316, 0.206, 0.156], 0.4)
# Grizzled sideburns and receding hairline.
dye(cap, [0.042, 0.033, 0.037])
dye(cap & (u > 0.061) & (y < 0.334) & (z > 0.035), [0.09, 0.074, 0.072])
wash(cap * brush(0.054, 0.348, 0.015, 0.026, -1.6), [0.116, 0.099, 0.092], 0.53)
# Calibrate warm planes against the original material in the Godot comparison stage.
paint = zone("skin_exterior") | zone("ears") | zone("lower_lip") | zone("upper_lip")
colors[paint] *= [1.77, 1.65, 1.55]
colors[paint] += [0.026, 0.021, 0.018]

colors[cap] += [0.035, 0.031, 0.026]
np.clip(colors, 0.0, 1.0, out=colors)
width = 1 + 0.044 * np.clip((y - 0.18) / 0.05, 0.0, 1.0)
xyz[:, 0] *= width
delta[:, :, 0] *= width[None, :]
# Trace the neutral silhouette in the 960x600 orthographic study camera.
# Coordinates are offsets from the centre line and rows below the 151px crop.
# Match the reference silhouette by height. Preserve the mouth and eyes, inset
# the cheek plane and keep a broad chin below the narrower masseter.
colors[paint & ~cap] *= [0.956, 0.988, 1.026]
pixels = 600 / 0.267
row = 149 + (0.371 - xyz[:, 2]) * pixels
radius = abs(xyz[:, 0]) * pixels
lateral = np.clip((radius - 43) / 29, 0.0, 1.0)
lateral = lateral**2 * (3 - 2 * lateral)
section = np.interp(
    row,
    [55, 90, 119, 148, 166, 182, 199, 215, 232, 251],
    [0.0, 0.025, 0.063, 0.061, 0.061, 0.101, 0.128, 0.077, 0.0, 0.0],
)
section *= np.where(zone("ears"), 0.4, 1.0)
width = (
    1
    - section * lateral
    + 0.066
    * np.clip((row - 205) / 26, 0.0, 1.0)
    * np.clip((255 - row) / 19, 0.0, 1.0)
    * front
)
xyz[:, 0] *= width
delta[:, :, 0] *= width[None, :]
xyz[:, 1] += 0.0018 * brush(0.044, 0.257, 0.021, 0.028) * skin

wash(side, [0.176, 0.139, 0.121], transition)
px = abs(xyz[:, 0]) * pixels
py = row
# Square tuft below the lower lip, bare panels on either side, narrow side hooks.
edge = np.interp(
    px,
    [0, 8, 15, 32, 36, 40, 45, 48, 56],
    [194, 194, 212, 212, 208, 185, 194, 221, 225],
)
beard = skin & (z > 0.080) & (px < 57) & (py < 249) & (py > 183)
coverage = np.clip((py - edge + 4) / 8, 0, 1) * np.clip((51 - px) / 7, 0, 1)
coverage *= np.clip((249 - py) / 9, 0, 1)
wash(beard, [0.278, 0.231, 0.207], coverage)
if npc:
    fit(npc, xyz, delta, colors, zone, brush, place(v))
    cx, eye, neck_base, *_ = PROFILES[npc]
    beard[:] = False
    locks[:] = False
    cap[:] = False
# Use the fitted surface for both outline placement and morph interpolation.
tri = d["quads"]
tri = tri[np.all(gs["skin_exterior"][tri] > 0.5, axis=1)]
tri = np.concatenate([tri[:, [0, 1, 2]], tri[:, [0, 2, 3]]])
tree = BVHTree.FromPolygons(xyz.tolist(), tri.tolist(), all_triangles=True)
verts = xyz.tolist()
faces = q.tolist()
cols = colors.tolist()
morph = list(delta.transpose(1, 0, 2))


def strip(s, ctrl, pigment):
    start = len(verts)
    for a, top, bottom, opacity in ctrl:
        for j in [-1, 0, 1]:
            row = (top + bottom - j * (bottom - top)) / 2
            origin = (s * a / pixels, -0.24, 0.371 + (149 - row) / pixels)
            if npc:
                origin = (cx + s * a / pixels, -0.24, eye + (86 - row) / pixels)
            hit, _, idx, _ = tree.ray_cast(origin, (0, 1, 0))
            if hit is None:
                raise ValueError((a, row))
            ids = tri[idx]
            w = np.array(
                geometry.barycentric_transform(
                    hit, *[Vector(xyz[i]) for i in ids], *[Vector(t) for t in np.eye(3)]
                )
            )
            verts.append(w @ xyz[ids] + [0, -0.00089 - 0.00029 * (1 - abs(j)), 0])
            morph.append(np.einsum("k,ikj->ij", w, delta[:, ids]))
            alpha = opacity * (1 - 0.31 * abs(j))
            cols.append((1 - alpha) * (w @ colors[ids]) + alpha * np.array(pigment))
    for k in range(len(ctrl) - 1):
        for j in range(2):
            i = start + 3 * k + j
            faces.append([i, i + 3, i + 4, i + 1][::s])


for s in (-1, 1):
    if npc:
        pigment = (
            [0.34, 0.25, 0.18] if npc == "temple-keeper" else [0.115, 0.085, 0.078]
        )
        strip(s, BROWS[npc], pigment)
        continue
    strip(
        s,
        [
            (14, 53, 62, 0.38),
            (17, 51, 63, 1),
            (26, 50, 62, 1),
            (39, 49, 61, 1),
            (52, 48, 60, 1),
            (60, 48, 60, 0.85),
            (66, 54, 61, 0.76),
            (71, 61, 63, 0.18),
        ],
        [0.224, 0.182, 0.154],
    )
    strip(
        s,
        [
            (0, 153, 169, 1),
            (6, 152, 169, 1),
            (13, 151, 170, 1),
            (21, 153, 171, 1),
            (29, 157, 174, 1),
            (36, 162, 176, 1),
            (41, 169, 179, 0.94),
            (44, 176, 181, 0.61),
        ],
        [0.264, 0.216, 0.181],
    )
used, ids = np.unique(np.asarray(faces), return_inverse=True)
faces = ids.reshape(-1, 4).tolist()
verts = np.asarray(verts)[used]
cols = np.asarray(cols)[used]
morph = np.asarray(morph)[used]
from gnm_facets import corner_uv, reduce_faces

library = sys.argv[sys.argv.index("--") + 2]
atlas = d["uv"][keep].copy()
atlas[:, :, 1] = 1 - atlas[:, :, 1]
extra = np.tile(
    np.array([[0, 0], [1, 0], [1, 1], [0, 1]], dtype="f"), (len(faces) - len(q), 1, 1)
)
areas = np.zeros(len(used), bool)
native = used < len(v)
locked = (
    zone("upper_lip")
    | zone("lower_lip")
    | zone("irises")
    | locks
    | (beard & (py < 230))
    | (
        zone("skin_exterior")
        & (abs(y - 0.301) < 0.006)
        & (u > 0.015)
        & (u < 0.048)
        & (z > 0.095)
    )
)
areas[native] = locked[used[native]]
areas[~native] = True
quads = np.asarray(faces)
kept, tri = reduce_faces(library, verts, quads, morph, cols, areas, 7040)
if npc:
    # A collapsed triangle can coincide with another one after simplification.
    _, unique = np.unique(np.sort(tri, axis=1), axis=0, return_index=True)
    tri = tri[np.sort(unique)]
uvs = corner_uv(verts, quads, np.concatenate([atlas, extra]), kept[tri])
verts, cols, morph = verts[kept], cols[kept], morph[kept]
if not npc:
    # Deform the retained neck after simplification so the face keeps its exact
    # topology. Leave the jaw, ears, sideburns and their expression deltas alone.
    _, b, c = verts.T
    source = used[kept]
    skin_ids = np.zeros(len(source), bool)
    native = source < len(v)
    skin_ids[native] = (zone("skin_exterior") & ~zone("ears") & ~cap)[source[native]]
    nape = (
        np.clip((b + 0.004) / 0.031, 0, 1)
        * np.clip((0.397 - c) / 0.024, 0, 1)
        * skin_ids
    )
    factor = 1 - 0.31 * nape
    verts[:, 0] *= factor
    morph[:, :, 0] *= factor[:, None]
    verts[:, 1] *= factor
    morph[:, :, 1] *= factor[:, None]
    # Blend into the original darker painted skin beneath the hair.
    shade = (
        np.clip((b + 0.021) / 0.027, 0, 1)
        * np.clip((0.384 - c) / 0.022, 0, 1)
        * skin_ids
    )
    cols *= 1 - shade[:, None] * [0.29, 0.23, 0.27]
deltas = np.linalg.norm(morph, axis=-1).max(0)
if np.any(deltas < 1e-5):
    raise ValueError("Lost facial response")
print("HEAD", len(verts), len(tri), "protected", areas.sum(), "peak", deltas)
face_name = "SpiritFace" if npc else "InnkeeperFace"
mesh = bpy.data.meshes.new(face_name)
mesh.from_pydata(verts.tolist(), [], tri.tolist())
mesh.update()
uv = mesh.uv_layers.new(name="GNM UV")
uv.data.foreach_set("uv", uvs.ravel())
for p, ids in zip(mesh.polygons, tri):
    a, b, c = verts[ids].mean(0)
    p.use_smooth = bool(
        b < -0.039
        and (
            (abs(c - 0.400) < 0.009 and 0.008 < abs(a) < 0.032)
            or (abs(c - 0.357) < 0.008 and abs(a) < 0.019)
        )
    )
face = bpy.data.objects.new(face_name, mesh)
bpy.context.collection.objects.link(face)
attr = mesh.color_attributes.new(name="Pigment", type="FLOAT_COLOR", domain="POINT")
attr.data.foreach_set(
    "color", np.column_stack((cols, np.ones(len(cols)))).astype("f").ravel()
)
mat = bpy.data.materials.new("Painted face")
mat.use_nodes = True
nt = mat.node_tree
bs = nt.nodes.get("Principled BSDF")
bs.inputs["Roughness"].default_value = 0.87
node = nt.nodes.new("ShaderNodeVertexColor")
node.layer_name = "Pigment"
node.location = (-440, 300)
nt.links.new(node.outputs[0], bs.inputs["Base Color"])
mesh.materials.append(mat)
face.parent = rig
face.modifiers.new("Rig", "ARMATURE").object = rig
head = face.vertex_groups.new(name="head")
neck = face.vertex_groups.new(name="neck")
for i, pt in enumerate(verts):
    a = float(np.clip((pt[2] - (neck_base - 0.008 if npc else 0.312)) / 0.024, 0, 1))
    if a:
        head.add([i], a, "REPLACE")
    if a < 1:
        neck.add([i], 1 - a, "REPLACE")
import face_detail, hairline, neck_motion, neck_color

actor = npc or "keeper"
stitch(face, body, actor, morph, d["names"])
neck_motion.refine(face, actor)
hairline.refine(face, actor)
face_detail.refine(face, actor)
neck_color.refine(face)
if npc:
    import painted_planes, portrait_detail

    painted_planes.refine(face, actor)
    portrait_detail.refine(face, actor)
bpy.ops.object.select_all(action="DESELECT")
for ob in [face, rig] + [
    o
    for o in bpy.context.scene.objects
    if npc and o.type == "MESH" and o.find_armature() == rig
]:
    ob.select_set(True)
bpy.context.view_layer.objects.active = face
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(home / "sample.blend"), compress=True)
bpy.ops.export_scene.gltf(
    filepath=str(home / "sample.glb"),
    use_selection=True,
    export_animations=npc == "temple-keeper",
    export_animation_mode="ACTIVE_ACTIONS",
    export_all_vertex_colors=False,
    export_morph=True,
    export_morph_normal=True,
)
