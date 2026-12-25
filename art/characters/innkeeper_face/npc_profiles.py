"""GNM face fits in the original actors' local coordinates, measured in metres."""

import bpy
import bmesh
import numpy as np

# Face centre, eye level, neckline and forward offset in rig coordinates.
PROFILES = {
    "ferry-worker": (0.002, 0.402, 0.332, 0.003),
    "paper-artisan": (0.007, 0.399, 0.333, 0.004),
    "temple-keeper": (0.002, 0.439, 0.357, 0.007),
}
BROWS = {
    "ferry-worker": [
        (14, 52, 62, 0.5),
        (19, 50, 62, 1),
        (33, 50, 62, 1),
        (50, 49, 62, 1),
        (64, 48, 61, 0.97),
        (74, 59, 62, 0.35),
    ],
    "paper-artisan": [
        (17, 57, 62, 0.4),
        (25, 55, 62, 0.95),
        (39, 53, 60, 1),
        (57, 50, 57, 1),
        (62, 49, 54, 0.8),
        (68, 49, 51, 0.3),
    ],
    "temple-keeper": [
        (16, 48, 60, 0.57),
        (22, 48, 60, 1),
        (39, 49, 61, 1),
        (60, 51, 63, 0.9),
        (72, 63, 68, 0.36),
    ],
}


def open_rig(folder, name):
    bpy.ops.wm.open_mainfile(
        filepath=str(folder / (name + ".blend")), load_ui=False, use_scripts=False
    )
    body = bpy.data.objects["geometry_0"]
    cx, eye, neck, _ = PROFILES[name]
    bm = bmesh.new()
    bm.from_mesh(body.data)
    from weld import merge_neck

    merge_neck(bm)
    if name == "ferry-worker":
        for side in ["L", "R"]:
            bpy.data.objects.remove(bpy.data.objects["Ear." + side], do_unlink=True)

    # Keep the original collar. The entire exposed head uses one continuous skin.
    def split(z):
        bmesh.ops.bisect_plane(
            bm,
            geom=bm.verts[:] + bm.edges[:] + bm.faces[:],
            plane_co=(0, 0, z),
            plane_no=(0, 0, 1),
            dist=1.0e-7,
        )

    # Follow the rising rear collar so it retains the original nape and cloth UVs.
    collar_z = bm.verts.layers.float.new("collar_z")
    for v in bm.verts:
        v[collar_z] = v.co.z
        v.co.z -= np.clip((v.co.y + 0.032) / 0.066, 0, 1) * (
            0.024 if name == "temple-keeper" else 0.019
        )
    split(neck)
    upper = bm.faces.layers.int.new("above_neck")
    for f in bm.faces:
        f[upper] = int(f.calc_center_median().z > neck)
    edge_tag = bm.verts.layers.int.new("collar_edge")
    for v in bm.verts:
        v[edge_tag] = int(abs(v.co.z - neck) < 1e-5)
        v.co.z = v[collar_z]
    bm.verts.layers.float.remove(collar_z)
    if name != "temple-keeper":
        # Cut along the painted hairline, keeping the swept locks and bun.
        rest = bm.verts.layers.float.new("height")
        for v in bm.verts:
            x, y, z = v.co
            rest_height = np.interp(
                y,
                [-0.064, -0.052, -0.04, -0.029, -0.014, 0.005, 0.017, 0.028, 0.048],
                [0.443, 0.437, 0.426, 0.415, 0.408, 0.401, 0.38, 0.365, 0.351],
            )
            if name == "paper-artisan":
                rest_height += 0.006 - 0.014 * min(1, abs(x - cx) / 0.032)
            v[rest] = z
            v.co.z -= rest_height
        split(0.0)
        bmesh.ops.delete(
            bm,
            geom=[f for f in bm.faces if f[upper] and f.calc_center_median().z < 0],
            context="FACES",
        )
        for v in bm.verts:
            v.co.z = v[rest]
        bm.verts.layers.float.remove(rest)
    else:
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[upper]], context="FACES")
    # Only the hair gets an inner return. Keep the neckline open for welding.
    inset = {}
    uv = bm.loops.layers.uv.active
    for edge in [
        e
        for e in bm.edges
        if e.is_boundary
        and not any(v[edge_tag] for v in e.verts)
        and min(v.co.z for v in e.verts) >= neck - 1e-5
    ]:
        a = edge.link_loops[0]
        b = a.link_loop_next
        l, r = a.vert, b.vert
        for v in (l, r):
            if v in inset:
                continue
            p = bm.verts.new(v.co, v)
            p.co.x = cx + 0.72 * (p.co.x - cx)
            p.co.y = 0.64 * p.co.y - 0.007
            p.co.z -= 0.004
            inset[v] = p
        f = bm.faces.new([r, l, inset[l], inset[r]])
        for dst, src in zip(f.loops, [b, a, a, b]):
            dst[uv].uv = src[uv].uv
    bm.verts.layers.int.remove(edge_tag)
    bm.faces.layers.int.remove(upper)
    bm.to_mesh(body.data)
    bm.free()
    return body


def fit(name, xyz, delta, colors, zone, brush, skull):
    cx, eye, neck, depth = PROFILES[name]
    # Undo the innkeeper-specific crown and sideburn tuck outside the face.
    broad = np.maximum(
        np.clip((skull[:, 1] + 0.047) / 0.033, 0, 1),
        np.clip((skull[:, 2] - 0.410) / 0.027, 0, 1),
    )
    broad *= np.clip((skull[:, 2] - 0.335) / 0.035, 0, 1)
    xyz += (skull - xyz) * broad[:, None]
    x, y, z = xyz.T.copy()
    girl = name == "paper-artisan"
    monk = name == "temple-keeper"
    # Apply the same local scale to each displacement, including the eyes and mouth.
    jaw = np.clip((0.395 - z) / 0.062, 0, 1)
    width = (
        0.89 - 0.24 * jaw if girl else 1.05 - 0.06 * jaw if monk else 0.97 - 0.09 * jaw
    )
    width += (0.09 if girl else 0.02) * brush(0.03, 0.30, 0.02, 0.016)
    length = 0.96 if monk else 0.80 if girl else 0.87
    scale = np.stack([width, np.ones_like(x), np.full_like(x, length)], 1)
    xyz[:] = (xyz - [0, 0, 0.399]) * scale + [cx, -depth, eye]
    delta *= scale
    # Slim the bridge and lip line, lift the outer eye corners on the artisan.
    nose = brush(0, 0.263, 0.022, 0.021)
    xyz[:, 1] += (0.005 if girl else -0.003 if monk else 0.001) * nose
    xyz[:, 0] -= x * nose * (0.22 if girl else -0.08 if monk else 0.08)
    mouth = brush(0, 0.232, 0.029, 0.016)
    xyz[:, 0] -= x * mouth * (0.21 if girl else 0.1)
    xyz[:, 2] += mouth * (0.002 if girl else 0.001)
    if girl:
        xyz[:, 2] += 0.00175 * brush(0.043, 0.302, 0.014, 0.015)
    # Widen the artisan's eyes, soften the boatman's frown, thin the lips.
    aperture = (0.28 if girl else 0.08 if monk else 0.18) * brush(
        0.031, 0.301, 0.026, 0.012
    )
    xyz[:, 2] += aperture * (xyz[:, 2] - eye)
    delta[:, :, 2] *= 1 + aperture
    lip = brush(0, 0.231, 0.036, 0.012)
    xyz[:, 2] -= 0.28 * lip * (xyz[:, 2] - (eye - 0.042 * length))
    xyz[:, 2] += (0.0005 if monk else 0.002) * brush(0.021, 0.23, 0.012, 0.01)
    if monk:
        # Match the flattened crown and wide ears of the bald guardian.
        high = np.clip((z - 0.425) / 0.040, 0, 1)
        xyz[:, 2] -= 0.0024 * high**3
        xyz[:, 0] *= 1 + 0.048 * high
        ear = (
            np.clip((abs(x) - 0.040) / 0.014, 0, 1)
            * np.clip((0.427 - z) / 0.021, 0, 1)
            * np.clip((y + 0.025) / 0.018, 0, 1)
        )
        xyz[:, 0] *= 1 + (0.125 + 0.10 * np.clip((0.396 - z) / 0.018, 0, 1)) * ear
        xyz[:, 2] += (z - 0.386) * 0.34 * ear + 0.003 * ear
        xyz[:, 1] += (y * 0.26 - 0.004) * ear
        # Ease the pronounced brow ridge into the forehead.
        forehead = np.clip((-y - 0.043) / 0.014, 0, 1) * np.clip(
            (z - 0.407) / 0.014, 0, 1
        )
        xyz[:, 1] += 0.003 * forehead * np.clip((0.445 - z) / 0.02, 0, 1)
        xyz[:, 1] += 0.002 * np.clip((y - 0.01) / 0.025, 0, 1)
        xyz[:, 0] -= 0.002 * np.clip((z - 0.387) / 0.022, 0, 1)
    else:
        hair = np.maximum(
            np.clip((z - 0.425) / 0.035, 0, 1), np.clip((y - 0.009) / 0.035, 0, 1)
        )
        xyz[:, 0] = cx + (xyz[:, 0] - cx) * (1 - 0.18 * hair)
        xyz[:, 1] *= 1 - 0.24 * hair
        xyz[:, 2] -= 0.006 * hair
    xyz[:, 1] += 0.002 * mouth
    xyz[:, 1] -= (
        0.002
        * np.clip((xyz[:, 2] - eye - 0.008) / 0.015, 0, 1)
        * np.clip((-y - 0.03) / 0.025, 0, 1)
    )
    skin = zone("skin_exterior")
    tint = np.array(
        [0.79, 0.57, 0.40]
        if monk
        else [0.94, 0.69, 0.50] if girl else [0.84, 0.61, 0.42]
    )
    colors[skin] = tint

    def wash(mask, hue, weight):
        a = (mask * skin * weight * np.clip((0.004 - y) / 0.040, 0, 1))[:, None]
        colors[:] = colors * (1 - a) + np.array(hue) * a

    wash(brush(0.032, 0.295, 0.025, 0.012, 0.10), [0.23, 0.13, 0.09], 0.62)
    wash(
        brush(0.033, 0.29, 0.023, 0.002, 0.08),
        [0.34, 0.19, 0.14],
        0.63 if monk else 0.34,
    )
    wash(
        brush(0.045, 0.271, 0.024, 0.018, 0.4), [1.0, 0.52, 0.33], 0.5 if girl else 0.24
    )
    wash(
        brush(0.042, 0.252, 0.016, 0.012, 0.57),
        [0.35, 0.19, 0.13],
        0.13 if girl else 0.40,
    )
    wash(brush(0.012, 0.275, 0.005, 0.02, -0.68), [0.3, 0.14, 0.08], 0.4)
    wash(
        brush(0.024, 0.242, 0.003, 0.018, -1.7),
        [0.23, 0.12, 0.09],
        0.08 if girl else 0.55,
    )
    if monk:
        for h in [0.334, 0.344]:
            wash(brush(0.022, h, 0.03, 0.0019, 0.055), [0.39, 0.23, 0.14], 0.27)
    colors[zone("upper_lip")] = [0.60, 0.34, 0.25] if girl else [0.55, 0.34, 0.21]
    colors[zone("lower_lip")] = [0.85, 0.52, 0.39] if girl else [0.76, 0.52, 0.35]
    temple = np.clip((y + 0.055) / 0.054, 0, 1)
    brow = np.clip((xyz[:, 2] - eye - 0.013) / 0.022, 0, 1)
    colors[skin] *= (1 - 0.19 * temple + 0.12 * brow)[skin, None]
    colors[zone("ears")] = tint * 0.74
    if not monk:
        hairline = np.interp(
            y,
            [-0.064, -0.05, -0.036, -0.018, 0.002, 0.019, 0.035],
            [0.448, 0.436, 0.420, 0.403, 0.403, 0.386, 0.355],
        )
        wash(
            np.clip((xyz[:, 2] - hairline + 0.004) / 0.007, 0, 1) * (~zone("ears")),
            [0.068, 0.048, 0.039],
            1.0,
        )
    # Blend the base into the original neck, following the collar axis.
    low = np.clip((neck + 0.042 - xyz[:, 2]) / 0.035, 0, 1) * np.clip(
        (xyz[:, 1] + 0.058) / 0.023, 0, 1
    )
    angle = np.arctan2(skull[:, 0], -skull[:, 1] + 0.001)
    # Taper the base before cutting the sloping upper seam.
    bottom = np.clip((neck + 0.012 - xyz[:, 2]) / 0.016, 0, 1)
    width = (0.032 if monk else 0.025 if girl else 0.030) * (1 - 0.31 * bottom)
    xyz[:, 0] = xyz[:, 0] * (1 - low) + low * (cx * 0.5 + width * np.sin(angle))
    xyz[:, 1] = xyz[:, 1] * (1 - low) + low * (
        -0.002 + 0.004 * bottom - width * np.cos(angle)
    )
    colors[skin] *= (1 - 0.16 * low)[skin, None]
    delta *= 1 - low[:, None]
