"""Blender CLI regression check for welded necks and the guardian's ears. Does not save any scene.

blender -b --factory-startup --python-exit-code 1 -P check_motion.py -- ./rigs
"""

import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Quaternion, Vector
from mathutils.bvhtree import BVHTree

# Blender local axes in these rigs: +Z up, -Y forward.
POSES = [("Z", 0), ("Z", 0.55), ("Z", -0.55), ("X", 0.31), ("X", -0.27)]


def skin_region(mesh, include_ears=False):
    """Follow the painted epidermis, excluding eye, mouth and hair islands."""
    bm = bmesh.new()
    bm.from_mesh(mesh)
    seam = bm.verts.layers.int["Neck seam"]
    rim = [v for v in bm.verts if v[seam]]
    if {v[seam] for v in rim} != {1, 2}:
        raise ValueError("Missing seam")
    skin = set()
    stack = [next(f for f in rim[0].link_faces if f.material_index == 0)]
    while stack:
        f = stack.pop()
        if f.index not in skin and f.material_index == 0:
            skin.add(f.index)
            stack.extend(g for e in f.edges for g in e.link_faces)
    # Include the sides and under-chin, stopping before the lips.
    cutoff = max(v.co.z for v in rim) + 0.018
    region = set()
    for f in bm.faces:
        center = f.calc_center_median()
        if any(v[seam] for v in f.verts) or (center.z < cutoff and center.y > -0.044):
            region.add(f.index)
    if not region.intersection(skin):
        raise ValueError("No painted skin at the neck")
    if include_ears:
        # Both helixes fold above the neck cutoff. Include the lobes and
        # their attachment, but leave the moving eyelids out of this test.
        for f in bm.faces:
            center = f.calc_center_median()
            if abs(center.x) > 0.035 and center.z > 0.38 and center.y > -0.027:
                region.add(f.index)
    bm.free()
    return skin, region


def edge_hits(t, u):
    # Solve segment/triangle intersections in double precision. Require an
    # interior crossing, so adjacent corners and mere contact do not count.
    x, y, z = u
    for i in range(3):
        a, b = t[i], t[i - 1]
        try:
            r, s, p = np.linalg.solve(np.array([y - x, z - x, a - b]).T, a - x)
        except np.linalg.LinAlgError:
            continue
        if min(r, s, 1 - r - s, p, 1 - p) > 1e-7:
            yield a + p * (b - a)


def intersections(mesh, skin, region):
    mesh.calc_loop_triangles()
    verts = [v.co.copy() for v in mesh.vertices]
    triangles = [t for t in mesh.loop_triangles if t.polygon_index in skin]
    ids = [t.polygon_index for t in triangles]
    tri = [tuple(t.vertices) for t in triangles]
    tree = BVHTree.FromPolygons(verts, tri, all_triangles=True)
    pos = np.array([v[:] for v in verts], dtype=np.float64)
    pairs = []
    for a, b in tree.overlap(tree):
        if a >= b or not {ids[a], ids[b]} & region or set(tri[a]) & set(tri[b]):
            continue
        t, u = pos[list(tri[a])], pos[list(tri[b])]
        hits = [*edge_hits(t, u), *edge_hits(u, t)]
        if len(hits) >= 2 and np.linalg.norm(hits[0] - hits[1]) > 1e-6:
            pairs.append((ids[a], ids[b]))
    return pairs


def check(path):
    bpy.ops.wm.open_mainfile(filepath=str(path), load_ui=False, use_scripts=False)
    (obj,) = [
        o
        for o in bpy.context.scene.objects
        if o.name in ("SpiritFace", "InnkeeperFace")
    ]
    skin, region = skin_region(obj.data, include_ears=path.stem == "temple-keeper")
    rig = obj.find_armature()
    # Test from rest, without an active clip overwriting the bone rotation.
    rig.animation_data_clear()
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    head = rig.pose.bones["head"]
    head.rotation_mode = "QUATERNION"
    axes = head.bone.matrix_local.to_quaternion().inverted()
    keys = obj.data.shape_keys.key_blocks
    if len(keys) != 25:
        raise ValueError(f"{path}: expected Basis and 24 keys")
    for k in list(keys)[1:]:
        k.value = 0
    failures = 0
    for axis, angle in POSES:
        direction = Vector((0, 0, 1) if axis == "Z" else (1, 0, 0))
        head.rotation_quaternion = Quaternion(axes @ direction, angle)
        for jaw in (0.0, 0.75, 1.0):
            keys["jaw_drop"].value = jaw
            bpy.context.view_layer.update()
            evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
            mesh = evaluated.to_mesh()
            try:
                if len(mesh.polygons) != len(obj.data.polygons):
                    raise ValueError("Unexpected topology-changing modifier")
                pairs = intersections(mesh, skin, region)
            finally:
                evaluated.to_mesh_clear()
            if pairs:
                failures += 1
                print(
                    path.name,
                    axis,
                    angle,
                    "jaw",
                    jaw,
                    "crossings",
                    len(pairs),
                    "faces",
                    pairs[:3],
                )
    print(path.name, len(POSES) * 3, "poses; failures", failures, flush=True)
    return failures


if __name__ == "__main__":
    folder = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
    paths = sorted(folder.glob("*.blend"))
    if not paths:
        raise ValueError(f"No blend files in {folder}")
    failures = sum(check(p) for p in paths)
    if failures:
        raise RuntimeError(f"Neck or ear self-intersection in {failures} poses")
