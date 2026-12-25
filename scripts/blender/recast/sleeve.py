"""Rebuild open lined sleeves from TripoSG transverse samples in the original bind pose."""

from studio import B, Vector, meshes, load
from gnm_triposg import islands
import numpy as np
from math import pi, cos, sin

# sRGB albedo, cuff, and braid
palette = {
    "shen-zhao": ("485052", "c2ae90", "997754"),
    "keeper": ("613b26", "a58b6b", "a77743"),
    "paper-artisan": ("414052", "ac9b8d", "b28467"),
    "ferry-worker": ("35313e", "84765e", "867050"),
    "temple-keeper": ("70553b", "a6926f", "a28052"),
    "butcher": ("423639", "895c43", "94432f"),
    "elder": ("38374a", "918476", "a1653d"),
    "embroiderer": ("49344b", "b69b86", "b65649"),
    "physician": ("354d42", "9c987a", "998053"),
    "scholar": ("2f494d", "758575", "947647"),
    "trader": ("6e4225", "ae8750", "a64b33"),
}


def source(path):
    load(path)
    obj = max(meshes(), key=lambda x: len(x.data.polygons))
    stats = islands(obj.data)
    stats.pop("face_ids")
    points = np.array([obj.matrix_world @ v.co for v in obj.data.vertices])
    stats["bounds"] = [points.min(0).tolist(), points.max(0).tolist()]
    return points, stats


def material(name, rgb, factor):
    m = B.data.materials.new(name)
    m.use_nodes = True
    color = [factor * (int(rgb[i : i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)] + [1.0]
    m.diffuse_color = color
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs[0].default_value = color
    bs.inputs["Roughness"].default_value = 0.85
    return m


def tailor(rig, j, name, points, stats, h):
    cloth, cuff, braid = palette[name]
    mats = [
        material("Cloth", cloth, 0.66),
        material("Fold", cloth, 0.57),
        material("Cuff", cuff, 1),
        material("Braid", braid, 1),
        material("Lining", cloth, 0.38),
        material("Piping", cloth, 0.83),
    ]
    # Reproject the 3D reconstruction to the shoulder/wrist range. Ignore protruding tassels.
    half = max(abs(j["hand.l"].x), abs(j["hand.r"].x)) + 0.026 * h
    points = points.copy()
    points -= np.median(points, axis=0) * [0, 1, 0]
    points *= half / np.quantile(abs(points[:, 0]), 0.997)
    points[:, 2] += j["neck"].z - np.quantile(points[:, 2], 0.99)
    verts = []
    faces = []
    slots = []
    weights = []
    count = 24
    rings = [
        (-0.052, 0.43, 0),
        (0.036, 0.75, 0),
        (0.145, 0.91, 0),
        (0.255, 0.93, 0),
        (0.36, 0.94, 0),
        (0.455, 0.99, 0),
        (0.48, 0.99, 0),
        (0.52, 1.025, 0),
        (0.61, 1, 0),
        (0.69, 1.025, 0),
        (0.745, 1, 5),
        (0.755, 1.035, 3),
        (0.767, 1.035, 0),
        (0.785, 1.02, 4),
        (0.79, 1.08, 2),
        (0.84, 1.08, 3),
        (0.849, 1.08, 2),
        (0.87, 1.07, 4),
        (0.87, 0.91, 4),
        (0.76, 0.83, 4),
        (0.55, 0.81, 4),
        (0.32, 0.72, 4),
        (0.12, 0.54, 4),
        (-0.052, 0.38, 4),
    ]
    for side in (".r", ".l"):
        start = j["upperarm" + side]
        elbow = j["forearm" + side]
        end = j["hand" + side]
        axis = (end - start).normalized()
        e1 = axis.cross(Vector((0, 1, 0))).normalized()
        e2 = axis.cross(e1)
        rays = np.array(
            [
                e1 * cos(2 * pi * i / count) + e2 * sin(2 * pi * i / count)
                for i in range(count)
            ]
        )

        def center(t):
            return start.lerp(elbow, t * 2) if t <= 0.5 else elbow.lerp(end, 2 * t - 1)

        samples = []
        for t in np.linspace(0.28, 0.87, 12):
            rel = (points - np.array(center(t))) / h
            dist = np.linalg.norm(rel, axis=1)
            band = rel[
                (abs(rel @ np.array(axis)) < 0.022) & (dist < 0.147) & (dist > 0.044)
            ]
            if len(band) < 10:
                if len(samples) < 9:
                    raise ValueError((name, side, t, len(band)))
                stats.setdefault("extended_cuff", []).append([side, float(t)])
                samples.append(samples[-1].copy())
                continue
            # Bound outliers near the armpit and filter the sparse back surface.
            envelope = np.quantile(band @ rays.T, 0.965, axis=0)
            samples.append(np.clip(envelope, 0.072, 0.126))
        samples = np.array(samples)
        samples = (np.roll(samples, 1, 1) + 2 * samples + np.roll(samples, -1, 1)) / 4
        stats[side] = samples.mean(axis=1).round(5).tolist()
        offset = len(verts)
        for k, (t, scale, slot) in enumerate(rings):
            r = np.clip((t - 0.28) / 0.59 * 11, 0, 11)
            lo = int(r)
            shape = samples[lo] * (1 - r + lo) + samples[min(11, lo + 1)] * (r - lo)
            for i, ray in enumerate(rays):
                a = 2 * pi * i / count
                radius = (0.60 * shape[i] + 0.40 * (0.079 + 0.020 * t)) * scale * h
                radius *= 1 + 0.028 * sin(6 * a + t * 3) + 0.017 * sin(9 * a - t * 5)
                pos = np.array(center(t)) + ray * radius
                pos[2] -= 0.014 * h * t * (1 - ray[2])
                verts.append(pos.tolist())
                weights.append((side, min(1, max(0, (t - 0.39) / 0.22))))
                idx = offset + k * count
                nxt = offset + ((k + 1) % len(rings)) * count
                q = (i + 1) % count
                faces.append((idx + i, idx + q, nxt + q, nxt + i))
                slots.append(slot)
    mesh = B.data.meshes.new("TripoSG tailored sleeves")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for m in mats:
        mesh.materials.append(m)
    for p, slot in zip(mesh.polygons, slots):
        p.material_index = slot
    obj = B.data.objects.new("Sleeves", mesh)
    B.context.collection.objects.link(obj)
    for b in rig.data.bones:
        key = b.name.lower().replace("_", "")
        if key[:-2] not in ("upperarm", "forearm"):
            continue
        g = obj.vertex_groups.new(name=b.name)
        for i, (side, t) in enumerate(weights):
            if side == key[-2:]:
                g.add([i], t if key.startswith("fore") else 1 - t, "REPLACE")
    obj.modifiers.new("Game skin", "ARMATURE").object = rig
    return obj


def fit_jacket(j, base, points, h, stats):
    """Fit chest depth and waist ease on original UV topology, preserving attachments."""
    # Use bilateral samples, excluding both sleeves and hanging accessories.
    z0 = j["pelvis"].z
    z1 = j["neck"].z
    q = points.copy()
    q -= np.median(points, axis=0) * [0, 1, 0]
    q *= (max(abs(j["hand.l"].x), abs(j["hand.r"].x)) + 0.026 * h) / np.quantile(
        abs(q[:, 0]), 0.997
    )
    q[:, 2] += z1 - np.quantile(q[:, 2], 0.99)
    levels = np.linspace(0.25, 0.91, 14)
    dims = []
    for t in levels:
        band = q[
            (abs(q[:, 2] - (z0 + (z1 - z0) * t)) < 0.021 * h)
            & (abs(q[:, 0]) < 0.136 * h)
        ]
        if len(band) < 15:
            continue
        depth = np.diff(np.quantile(band[:, 1], [0.05, 0.95]))[0] / h
        dims.append((t, float(np.clip(depth, 0.17, 0.33))))
    if len(dims) < 4:
        raise ValueError("Insufficient torso samples")
    stats["jacket_depth"] = dims
    ts, depth = map(np.array, zip(*dims))
    ease = np.clip((depth - np.median(depth)) * 0.32 + 0.006, -0.008, 0.018)
    mesh = base.data
    pts = np.empty((len(mesh.vertices), 3), "f")
    mesh.vertices.foreach_get("co", pts.ravel())
    world = np.array(base.matrix_world)
    xyz = pts @ world[:3, :3].T + world[:3, 3]
    t = (xyz[:, 2] - z0) / (z1 - z0)
    x = abs(xyz[:, 0]) / h
    dy = (xyz[:, 1] - np.interp(t, [0, 1], [j["pelvis"].y, j["neck"].y])) / h
    mask = (
        np.clip((0.18 - x) * 20, 0, 1)
        * np.clip((t - 0.28) * 6, 0, 1)
        * np.clip((0.96 - t) * 8, 0, 1)
    )
    delta = np.zeros_like(xyz)
    delta[:, 1] = mask * np.interp(t, ts, ease) * np.clip(dy * 9, -1, 1) * h
    delta[:, 0] = mask * np.interp(t, ts, ease) * xyz[:, 0] * 0.38
    local = (delta @ np.linalg.inv(world[:3, :3]).T).astype("f")
    mesh.vertices.foreach_set("co", (pts + local).ravel())
    if mesh.shape_keys:
        for block in mesh.shape_keys.key_blocks:
            block.data.foreach_get("co", pts.ravel())
            block.data.foreach_set("co", (pts + local).ravel())
    mesh.update()
