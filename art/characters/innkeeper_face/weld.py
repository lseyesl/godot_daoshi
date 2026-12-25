"""Join the cut torso to the animated skin without changes to facial keys."""

import bpy, bmesh, numpy as np
from math import atan2, pi


def merge_neck(bm):
    bmesh.ops.remove_doubles(
        bm, verts=[v for v in bm.verts if 0.08 < v.co.z < 0.395], dist=1e-6
    )


def boundary(bm):
    adj = {}
    for e in bm.edges:
        if e.is_boundary:
            for v in e.verts:
                adj.setdefault(v, []).append(e.other_vert(v))
    while adj:
        start = next(iter(adj))
        stack = [start]
        part = {}
        while stack:
            v = stack.pop()
            if v in adj:
                part[v] = adj.pop(v)
                stack.extend(part[v])
        if len(part) < 10:
            continue
        if not all(len(a) == 2 for a in part.values()):
            continue
        ring = [start, part[start][0]]
        while len(ring) < len(part):
            a, b = part[ring[-1]]
            ring.append(b if a == ring[-2] else a)
        yield ring


def ordered(r):
    if sum(a.co.cross(b.co).z for a, b in zip(r, r[1:] + r[:1])) < 0:
        r.reverse()
    i = min(range(len(r)), key=lambda i: r[i].co.y)
    return r[i:] + r[:i]


def bridge(lo, hi):
    # Shortest strip across two unequal, cyclic contours.
    n, m = len(lo), len(hi)
    lo = lo + [lo[0]]
    hi = hi + [hi[0]]
    cost = np.full((n + 1, m + 1), np.inf)
    cost[0, 0] = 0
    prev = {}
    for i, a in enumerate(lo):
        for j, b in enumerate(hi):
            if not i and not j:
                continue
            options = []
            if i:
                options.append((i - 1, j, (lo[i - 1], a, b)))
            if j:
                options.append((i, j - 1, (a, b, hi[j - 1])))
            for x, y, t in options:
                val = cost[x, y] + (a.co - b.co).length_squared
                if val < cost[i, j]:
                    cost[i, j] = val
                    prev[i, j] = (x, y, t)
    i, j = n, m
    while i or j:
        i, j, t = prev[i, j]
        yield t


def stitch(face, body, name, morph, names):
    base, slope = {
        "keeper": (0.338, 0.43),
        "ferry-worker": (0.348, 0.29),
        "paper-artisan": (0.349, 0.29),
        "temple-keeper": (0.375, 0.35),
    }[name]
    bm = bmesh.new()
    bm.from_mesh(face.data)
    src = bm.verts.layers.int.new("Source")
    for v in bm.verts:
        v[src] = v.index + 1
    bmesh.ops.bisect_plane(
        bm,
        geom=list(bm.verts) + list(bm.edges) + list(bm.faces),
        plane_co=(0, 0, base),
        plane_no=(0, -slope, 1),
        clear_inner=True,
        dist=1e-7,
    )
    (hi,) = [
        r
        for r in boundary(bm)
        if all(abs(v.co.z - base - slope * v.co.y) < 2e-6 for v in r)
    ]
    for v in hi:
        v[src] = 0
    for _ in range(3):
        points = [
            (hi[i - 1].co + 2 * v.co + hi[(i + 1) % len(hi)].co) / 4
            for i, v in enumerate(hi)
        ]
        for v, p in zip(hi, points):
            v.co = p
    bm.verts.index_update()
    mapping = np.array([v[src] for v in bm.verts])
    upper = [v.index for v in hi]
    bm.verts.layers.int.remove(src)
    bm.to_mesh(face.data)
    bm.free()
    body.data.uv_layers.active.name = "GNM UV"
    bpy.ops.object.select_all(action="DESELECT")
    face.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = face
    bpy.ops.object.join()
    bm = bmesh.new()
    bm.from_mesh(face.data)
    seam = bm.verts.layers.int.new("Neck seam")
    bm.verts.ensure_lookup_table()
    hi = ordered([bm.verts[i] for i in upper])
    (lo,) = [
        ordered(r)
        for r in boundary(bm)
        if len(r) > 25
        and all(
            v.index >= len(mapping) and base - 0.025 < v.co.z < base + 0.010 for v in r
        )
    ]
    print("STITCH", len(lo), len(hi))
    pigment = bm.verts.layers.float_color["Pigment"]
    uv = bm.loops.layers.uv.active
    weights = bm.verts.layers.deform.active
    head = face.vertex_groups["head"].index
    neck = face.vertex_groups["neck"].index
    # Keep the textured collar's interpolated weights, including the nape.
    for ring, tag in [(lo, 1), (hi, 2)]:
        for v in ring:
            v[seam] = tag
            for f in v.link_faces:
                f.smooth = True
            if tag == 1:
                v[pigment] = min(hi, key=lambda p: (p.co - v.co).length_squared)[
                    pigment
                ]
            else:
                closest = min(lo, key=lambda p: (p.co - v.co).length_squared)
                amount = 0.48 + 0.52 * closest[weights].get(head, 0.0)
                v[weights].clear()
                v[weights][head] = amount
                v[weights][neck] = 1 - amount
    # Relax the two fresh cuts, leaving the jaw and painted collar below fixed.
    for _ in range(2):
        bmesh.ops.smooth_vert(
            bm,
            verts=lo + hi,
            factor=0.35,
            use_axis_x=True,
            use_axis_y=True,
            use_axis_z=True,
        )
    for tri in bridge(lo, hi):
        f = bm.faces.new(tri)
        f.material_index = 0
        f.smooth = True
        for l in f.loops:
            p = l.vert.co
            l[uv].uv = (0.5 + atan2(p.x, -p.y) / (2 * pi), l.vert[seam] * 0.04)
    validate(bm, name)

    bm.normal_update()
    bm.to_mesh(face.data)
    bm.free()
    face.shape_key_add(name="Basis")
    coords = np.array([v.co[:] for v in face.data.vertices], dtype="f")
    kept = np.flatnonzero(mapping)
    for i, n in enumerate(names):
        key = face.shape_key_add(name=str(n), from_mix=False)
        points = coords.copy()
        points[kept] += morph[mapping[kept] - 1, i]
        key.data.foreach_set("co", points.ravel())


def validate(bm, name):
    seam = bm.verts.layers.int["Neck seam"]
    rim = [v for v in bm.verts if v[seam]]
    edges = {e for v in rim for e in v.link_edges if e.other_vert(v)[seam]}
    if (
        {v[seam] for v in rim} != {1, 2}
        or len(edges) != 2 * len(rim)
        or any(not e.is_contiguous for e in edges)
    ):
        raise ValueError(f"{name}: open, doubled or reversed neck seam")
    seen = set()
    stack = [rim[0]]
    while stack:
        v = stack.pop()
        if v not in seen:
            seen.add(v)
            stack.extend(e.other_vert(v) for e in v.link_edges)
    skull = [v.co for v in seen if v.co.z > 0.375]
    if (
        not seen.issuperset(rim)
        or not any(v.co.z < 0.20 for v in seen)
        or min(p.y for p in skull) > -0.065
        or max(p.y for p in skull) < 0.025
    ):
        raise ValueError(f"{name}: disconnected face, scalp or chest")
    print(name, "verified neck edges", len(edges))
