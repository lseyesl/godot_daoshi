"""Shape the three expressive meshes to the broad planes of their original portraits."""

import numpy as np
import bmesh

# Local millimetres. Cross sections describe the old nose ridge, inner
# cheek, cheekbone and temple depths, from chin to brow.
PROFILES = {
    "ferry-worker": (
        2,
        402,
        365,
        [
            (340, 68, 64, 58, 51),
            (355, 69, 65, 60, 49),
            (366, 70, 63, 59, 52),
            (375, 75, 65, 58, 53),
            (385, 78, 65, 60, 53),
            (403, 69, 60, 59, 54),
            (416, 68, 65, 63, 57),
            (430, 63, 62, 60, 55),
        ],
    ),
    "paper-artisan": (
        7,
        399,
        366,
        [
            (340, 60, 55, 49, 46),
            (355, 65, 61, 56, 47),
            (366, 67, 62, 57, 48),
            (375, 73, 63, 59, 49),
            (385, 77, 65, 62, 52),
            (399, 70, 65, 62, 52),
            (415, 69, 68, 64, 55),
            (432, 63, 61, 56, 50),
        ],
    ),
    "temple-keeper": (
        2,
        439,
        399,
        [
            (370, 78, 73, 66, 56),
            (385, 80, 76, 70, 60),
            (398, 81, 76, 71, 62),
            (407, 82, 75, 71, 62),
            (416, 90, 75, 70, 62),
            (438, 76, 67, 66, 61),
            (450, 72, 70, 68, 61),
            (470, 66, 66, 64, 60),
        ],
    ),
}


def sat(a):
    return np.clip(a, 0.0, 1.0)


def refine(obj, name):
    m = obj.data
    cx, eye, lip, rows = PROFILES[name]
    worker = name == "ferry-worker"
    girl = name == "paper-artisan"
    monk = name == "temple-keeper"
    groups = surface_groups(m)
    xyz = np.array([v.co[:] for v in m.vertices]) * 1000
    x, y, z = xyz.T
    u = np.abs(x - cx)
    front = sat((-y - 36) / 19) * sat((z - (lip - 32)) / 13) * sat((eye + 40 - z) / 19)
    # Compress fine relief against a piecewise linear depth field. Keep space
    # for the lid, eyeball and teeth by applying the same map across layers.
    levels, *depths = np.array(rows).T
    a, b, c, d = [np.interp(z, levels, t) for t in depths]
    depth = (
        a
        + (b - a) * sat(u / 10)
        + (c - b) * sat((u - 10) / 12)
        + (d - c) * sat((u - 22) / 11)
    )
    depth -= np.maximum(u - 33, 0) * 1.25
    relief = front * sat((-y - 38) / 17) * 0.71 * sat((46 - u) / 18)
    shift = np.zeros_like(xyz)
    shift[:, 1] = (-depth - y) * relief
    brow = groups == 2
    shift[brow, 1] -= 0.65
    orbit = front * sat((11 - abs(z - eye)) / 7) * sat((14 - abs(u - 18)) / 8)
    shift[:, 2] += orbit * (z - eye) * 0.21
    shift[:, 0] += orbit * (u - 18) * np.sign(x - cx) * 0.10
    shift[brow, 2] += 1.1
    shift[:, 2] += (
        sat((z - lip + 32) / 12)
        * sat((lip - 8 - z) / 12)
        * sat((-y - 33) / 22)
        * (0.55 if not monk else 0)
    )

    # Elongate the blank space above the mouth and recover the downward
    # corners in the ferryman and guardian's resting expression.
    mouth = sat((21 - abs(z - lip)) / 14) * sat((30 - u) / 14) * sat((-y - 35) / 20)
    shift[:, 2] -= mouth * (
        (5.0 if worker else 4.0 if girl else 2.0)
        + (3.1 if not girl else 0.4) * sat(u / 14)
    )
    shift[:, 2] -= front * sat((10 - abs(z - eye)) / 6) * (1.8 if girl else 0.6)
    if girl:
        shift[:, 0] += (
            (x - cx)
            * (0.24 * sat((396 - z) / 30) - 0.018 * sat((z - 380) / 12))
            * sat((-y - 20) / 19)
            * sat((z - 335) / 15)
        )
        shift[:, 2] -= front * sat((z - eye - 4) / 9) * sat(u / 28) * 1.9
    elif worker:
        shift[:, 0] += (
            (x - cx)
            * (0.12 * sat((390 - z) / 30) + 0.045)
            * sat((-y - 24) / 20)
            * sat((z - 334) / 13)
        )
    else:
        # The guardian's broad flat crown, tapered chin and pendulous ears.
        shift[:, 0] -= (x - cx) * 0.044 * sat((z - 379) / 18) * sat((z - 363) / 18)
        shift[:, 2] += sat((z - 464) / 24) * np.minimum(7, (495 - z) * 0.69)
        ear = sat((u - 43) / 13) * sat((y + 33) / 16) * sat((459 - z) / 20)
        shift[:, 2] -= ear * (-3 + 0.49 * (444 - z))
        shift[:, 0] += ear * (x - cx) * 0.095
    skin = groups == 1
    shift[groups == 0] = 0
    seam = np.array([a.value for a in m.attributes["Neck seam"].data])
    shift *= sat((z - lip + 24) / 9)[:, None]
    shift[seam > 0] = 0
    # Let the front of the neck follow combined yaw and jaw motion.
    if not monk:
        head, neck = obj.vertex_groups["head"], obj.vertex_groups["neck"]
        for i in np.flatnonzero((seam == 1) & (y < -10)).tolist():
            v = m.vertices[i]
            h, n = [
                sum(g.weight for g in v.groups if g.group == group.index)
                for group in (head, neck)
            ]
            t = sat((-y[i] - 10) / 12)
            delta = min(n, ((0.61 if worker else 0.45) - h) * t)
            head.add([i], h + delta, "REPLACE")
            neck.add([i], n - delta, "REPLACE")
    if worker:
        # Separate the two near-tangent triangles under the left jaw.
        shift[:, 0] += (
            0.7
            * sat(1 - abs(x + 15.1) / 3)
            * sat(1 - abs(y + 27) / 3)
            * sat(1 - abs(z - 344) / 4)
        )

    # Reshape the visible fringe and the skin below together.
    if not monk:
        rise = 13 * sat(1 - u / 31) - 1 if girl else -2 + 6 * sat(1 - abs(x - 12) / 18)
        shift[:, 2] += (
            rise * sat((z - 411) / 17) * sat((469 - z) / 25) * sat((-y - 14) / 30)
        )
    # Leave the lip folds, gums and teeth in the same depth order. Give
    # them a common setback so a smile cannot pull the lining outside.
    oral = sat((20 - abs(z - lip + 5)) / 10) * sat((34 - u) / 12) * sat((-y - 25) / 16)
    shift[:, 1] *= 1 - 0.92 * oral
    shift[:, 1] += oral * (1.6 if not monk else -1.5)
    lids = sat((15 - abs(z - eye)) / 8) * sat((18 - abs(u - 18)) / 8)
    shift[:, 1] *= 1 - 0.51 * lids
    # Equal rest offsets preserve all 24 original relative displacements.
    for key in m.shape_keys.key_blocks:
        points = np.empty(xyz.size, dtype="f")
        key.data.foreach_get("co", points)
        points += shift.ravel() * 0.001
        key.data.foreach_set("co", points)
    m.vertices.foreach_set("co", np.array((xyz + shift) * 0.001, dtype="f").ravel())
    attr = m.color_attributes["Pigment"]
    rgba = np.empty((len(m.loops), 4), dtype="f")
    attr.data.foreach_get("color", rgba.ravel())
    inds = np.array([l.vertex_index for l in m.loops])
    rgb = rgba[:, :3]
    paint = skin * sat((z - lip + 29) / 20) * sat((-y - 10) / 24)
    paint *= sat((eye + 32 - z) / 12) if not monk else 1
    # Use a restrained ochre palette, retaining the dark eye and mouth lines.
    base = np.array(
        [0.72, 0.53, 0.38]
        if worker
        else [0.76, 0.573, 0.427] if girl else [0.65, 0.475, 0.34]
    )
    pigment = np.tile(base, (len(x), 1))
    pigment *= (1 - 0.12 * sat((u - 17) / 17) + 0.07 * sat((z - eye) / 13))[:, None]
    pigment *= (1 - 0.30 * np.exp(-(((u - 19) / 12) ** 2) - ((z - eye - 1) / 5) ** 2))[
        :, None
    ]
    pigment *= (
        1
        - (0.48 if monk else 0.26)
        * sat((9 - u) / 5)
        * sat((5 - abs(z - lip - (16 if monk else 12))) / 3)
    )[:, None]
    pigment *= (
        1
        - (0.24 if girl else 0.395)
        * np.exp(-(((z - lip) / 1.85) ** 2))
        * sat(((13 if girl else 17) - u) / 6)
    )[:, None]
    # Broad angular washes under the eyes and alongside the nose.
    ridge = (
        sat((u - 1) / 3)
        * sat((11 - u) / 6)
        * sat((eye + 9 - z) / 6)
        * sat((z - lip - 11) / 5)
    )
    pigment *= (1 - ridge * (0.19 if girl else 0.26))[:, None]
    shadow = (
        sat((eye - 1 - z) / 4)
        * sat((z - eye + 10 + (u - 15) * 0.5) / 4)
        * sat((u - 5) / 9)
        * sat((35 - u) / 7)
    )
    pigment *= (1 - shadow * (0.38 if monk else 0.105))[:, None]
    if monk:
        pigment *= (
            1
            - 0.23
            * sat((u - 6) / 10)
            * sat((z - lip - 1) / 12)
            * sat((lip + 27 - z) / 9)
            * sat((29 - u) / 9)
        )[:, None]
        pigment *= (1 - 0.20 * sat((11 - u) / 4) * sat((5 - abs(z - 412)) / 2))[:, None]
    strength = paint[inds] * sat((rgb[:, 0] - 0.17) / 0.22) * 0.91
    rgb[:] += strength[:, None] * (pigment[inds] - rgb)
    rgb[brow[inds]] = [0.37, 0.267, 0.21] if not girl else [0.402, 0.293, 0.208]
    for p in m.polygons:
        if p.material_index != 0:
            continue
        ids = list(p.vertices)
        if np.mean(front[ids]) > 0.19 and skin[ids[0]]:
            p.use_smooth = True
            # Group the broad planes into a few colour values, leaving moving lids continuous.
            if monk and np.mean(u[ids]) > 9 and lip < np.mean(z[ids]) < eye - 5:
                tint = np.round(np.mean(pigment[ids, 0]) * 8) / 8
                rgb[p.loop_start : p.loop_start + p.loop_total] *= 1 + 0.8 * (
                    tint - np.mean(pigment[ids, 0])
                )
    attr.data.foreach_set("color", rgba.ravel())
    m.update()


def surface_groups(m):
    """Classify connected painted surfaces as skin, brows or internal parts."""
    bm = bmesh.new()
    bm.from_mesh(m)
    groups = np.zeros(len(m.vertices), int)
    for v in bm.verts:
        if groups[v.index] or not any(f.material_index == 0 for f in v.link_faces):
            continue
        todo = [v]
        ids = set()
        while todo:
            p = todo.pop()
            if p.index in ids:
                continue
            ids.add(p.index)
            todo.extend(
                e.other_vert(p)
                for e in p.link_edges
                if any(f.material_index == 0 for f in e.link_faces)
            )
        groups[list(ids)] = 1 if len(ids) > 1000 else 2 if len(ids) <= 20 else 3
    bm.free()
    return groups
