"""Paint a packed cloth map in rest-space X/Z, keeping the prop texels white."""

import bpy
import numpy as np


def swatch(role):
    z, x = np.mgrid[-512:512, -192:192].astype("f") + 0.5
    # Broken vertical washes, wider towards the hem. The texture is bound to UVs.
    u = x / (1.0 - 0.00061 * z) + 3 * np.sin(0.029 * z + 0.08 * x)
    brush = (
        np.sin(0.127 * u + 0.009 * z)
        + 0.47 * np.sin(0.35 * u + 0.013 * z)
        + 0.3 * np.cos(0.047 * z + 0.073 * x)
    )
    shade = (
        0.81
        + 0.074 * brush
        + 0.025 * np.floor(2 * np.sin(0.056 * u + 0.013 * z))
        + 0.025 * np.sin(1.26 * u + 0.16 * z)
    )
    shade -= 0.18 * np.exp(-(((z - 68) / 29) ** 2))
    rgb = np.repeat(shade[:, :, None], 3, axis=2)

    def paint(mask, tone):
        rgb[mask] = np.array(tone) * (0.97 + 0.05 * brush[mask, None])

    def line(a, b, width, tone):
        dx, dz = b[0] - a[0], b[1] - a[1]
        t = np.clip(((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz), 0, 1)
        paint((x - a[0] - t * dx) ** 2 + (z - a[1] - t * dz) ** 2 < width**2, tone)

    light = (1.0, 0.94, 0.72)
    dark = (0.29, 0.36, 0.39)
    if role in ("scholar", "physician"):
        # Ink bamboo branch, joints and pointed leaves.
        p = (-104, -372) if role == "scholar" else (-49, -242)
        for j in range(4):
            q = (p[0] + 13, p[1] + 43)
            line(p, q, 2.6, dark)
            line((q[0] - 4, q[1]), (q[0] + 4, q[1]), 1.7, light)
            for side in (-1, 1):
                if side == (-1) ** j:
                    continue
                s = side * (0.64 if role == "physician" else 1)
                tip = (q[0] + s * 26, q[1] + 14)
                line(q, tip, 1.5, dark)
                for i in range(3):
                    t = (x - tip[0] + s * i * 9) / (s * (24 + i * 4))
                    paint(
                        (t > 0)
                        & (t < 1)
                        & (
                            abs(z - tip[1] + i * 4 - t * (26 - i * 23))
                            < 6.5 * np.sin(np.pi * t)
                        ),
                        dark if i != 1 else light,
                    )
            p = q
    elif role == "embroiderer":
        a = (-48, -349)
        for b in [(-19, -280), (-25, -235), (19, -180), (23, -131), (46, -87)]:
            line(a, b, 2.3, light)
            a = b
        for cx, cz, r in [
            (-23, -275, 15),
            (-23, -232, 11),
            (10, -191, 16),
            (24, -147, 10),
            (39, -103, 9),
        ]:
            for i in range(5):
                t = i * np.pi * 0.4
                paint(
                    (x - cx - r * 0.76 * np.sin(t)) ** 2
                    + (z - cz - r * 0.76 * np.cos(t)) ** 2
                    < (r * 0.56) ** 2,
                    (1, 0.36, 0.34),
                )
            paint((x - cx) ** 2 + (z - cz) ** 2 < (r * 0.38) ** 2, light)
            line((cx + 4, cz - 14), (cx + 21, cz - 24), 3, dark)
    elif role == "butcher":
        for cx in (-44, 44):
            paint((abs(x - cx) < 1.7) & (abs(z + 33) < 38) & (z % 11 < 6), light)
        paint((abs(z + 68) < 1.7) & (abs(x) < 45) & (x % 11 < 6), light)
        for a, b in [
            ((-70, -182), (-24, -156)),
            ((-66, -187), (-45, -176)),
            ((61, -139), (78, -128)),
        ]:
            line(a, b, 2, light)
    elif role == "elder":
        paint(
            (abs(x - 30 + 0.13 * (z + 177)) < 29) & (abs(z + 177) < 34),
            (0.49, 0.47, 0.39),
        )
        paint(
            (abs(abs(x - 30 + 0.13 * (z + 177)) - 24) < 1.8)
            & (abs(z + 177) < 34)
            & (z % 10 < 6),
            light,
        )
        paint((abs(abs(z + 177) - 28) < 1.8) & (abs(x - 30) < 28) & (x % 10 < 6), light)
    else:
        for h in (-157, -52):
            diamond = abs(x) + abs(z - h)
            paint((abs(diamond - 40) < 3) | (abs(diamond - 32) < 1.7), light)
            paint((abs(np.hypot(x, z - h) - 15) < 4), light)
    if role == "scholar":
        paint((abs(z + 402) < 5) | (abs(z + 386) < 1.7), light)
        paint(abs(x - 66 + z * 0.045) < 1.7, light)
    if role == "butcher":
        paint(abs(z + 221) < 4, light)
        paint((abs(x) < 49) & (z < 14) & (z > 5), light)
    return np.clip(rgb, 0.07, 1.0)


def fabric(mesh, tree, attr, kit, role):
    rgb = swatch(role)
    pixels = np.ones((*rgb.shape[:2], 4), "f")
    pixels[:, :, :3] = np.clip(rgb, 0.07, 1.0)
    pixels[:10, :10] = 1.0
    img = bpy.data.images.new(
        role + "-weave", width=rgb.shape[1], height=rgb.shape[0], alpha=False
    )
    img.pixels.foreach_set(pixels.ravel())
    img.pack()
    uv = mesh.uv_layers.new(name="Weave")
    for p in mesh.polygons:
        cloth_face = (
            kit.bind[p.vertices[0]] in ("pelvis", "chest", "head") and p.area > 0.00024
        )
        for j in p.loop_indices:
            a, b, c = kit.points[mesh.loops[j].vertex_index]
            uv.data[j].uv = (
                (a / 384 + 0.5, c / 1024 + 0.5) if cloth_face else (0.011, 0.004)
            )
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.image = img
    mix = tree.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 1
    tree.links.new(tex.outputs["Color"], mix.inputs[6])
    tree.links.new(attr.outputs["Color"], mix.inputs[7])
    tree.links.new(
        mix.outputs[2], tree.nodes.get("Principled BSDF").inputs["Base Color"]
    )


def tailor(face, role):
    """Project tailoring in bind space into the garment's existing atlas islands."""
    m = face.data
    tex = next(n for n in m.materials[1].node_tree.nodes if n.type == "TEX_IMAGE")
    img = tex.image
    w, h = img.size
    pixels = np.empty((h, w, 4), "f")
    img.pixels.foreach_get(pixels.ravel())
    pos = np.array([v.co[:] for v in m.vertices]) * 1000
    uv = np.array([v.uv[:] for v in m.uv_layers.active.data]) * [w, h] - 0.5
    # A sleeve in front of the sash must never receive the sash itself.
    limb = {
        g.index
        for g in face.vertex_groups
        if g.name.startswith(("hand", "forearm", "upper_arm", "fingers"))
    }
    arm = np.array(
        [sum(g.weight for g in v.groups if g.group in limb) for v in m.vertices]
    )
    data = np.column_stack([pos, arm])
    lookup = np.zeros((h, w, 4), "f")
    score = np.full((h, w), -2.0, "f")
    m.calc_loop_triangles()
    for tri in m.loop_triangles:
        if tri.material_index != 1:
            continue
        xyz = data[list(tri.vertices)]
        if xyz[:, 2].min() > 315 or xyz[:, 2].max() < -403:
            continue
        pts = uv[list(tri.loops)]
        a, b, c = pts
        matrix = np.stack((a - c, b - c))
        if abs(np.linalg.det(matrix)) < 1e-6:
            continue
        x0, y0 = np.maximum(0, pts.min(0).astype(int) - 2)
        x1, y1 = np.minimum([w, h], pts.max(0).astype(int) + 3)
        if x0 >= x1 or y0 >= y1:
            continue
        grid = np.mgrid[y0:y1, x0:x1][::-1].reshape(2, -1).T
        ab = (grid - c) @ np.linalg.inv(matrix)
        weights = np.column_stack([ab, 1 - ab.sum(1)])
        quality = weights.min(1)
        cols, rows = grid.T
        use = (quality > -0.17) & (quality > score[rows, cols])
        rows, cols = rows[use], cols[use]
        score[rows, cols] = quality[use]
        coeff = weights[use].clip(0, 1)
        lookup[rows, cols] = (coeff / coeff.sum(1, keepdims=True)) @ xyz
    mask = score > -1
    x, y, z, arm = lookup[mask].T
    rgb = pixels[mask, :3]
    # Preserve painted lighting and dye variations inside each new panel.
    grain = np.clip(0.76 + 0.24 * rgb.mean(1) / 0.15, 0.75, 1.16)
    body = (arm < 0.4) & (abs(x) < 150) & (z < 294)
    front = body & (y < -14)

    def ink(select, color, pattern=1.0):
        rgb[select] = (np.array(color) * grain[:, None] * pattern)[select]

    gold = (0.49, 0.25, 0.093)
    dark = (0.066, 0.042, 0.028)
    waist = 94
    if role in ("physician", "embroiderer", "trader", "elder"):
        bottom, width, tone = {
            "physician": (-258, 65, (0.165, 0.31, 0.295)),
            "embroiderer": (-366, 57, (0.64, 0.435, 0.335)),
            "trader": (-206, 62, (0.35, 0.155, 0.085)),
            "elder": (-312, 68, (0.295, 0.34, 0.365)),
        }[role]
        if role == "elder":
            waist = -30
        edge = width - 0.066 * z - abs(x)
        panel = front & (edge > 0) & (z > bottom) & (z < waist)
        fabric = swatch(role)[
            (z + 512).astype(int).clip(0, 1023), (x + 192).astype(int).clip(0, 383)
        ]
        ink(panel, tone, fabric)
        ink(panel & ((edge < 3) | (abs(z - bottom - 10) < 3)), gold)
    if role == "butcher":
        waist = 106
        bib = front & (abs(x) < 89 - 0.22 * (z - waist)) & (z > 0) & (z < 244)
        ink(bib, (0.205, 0.116, 0.075))
        ink(front & (z > 231) & (abs(abs(x) - 37 - 0.31 * (z - 240)) < 6), dark)
        ink(front & (abs(abs(x) - 38) < 4) & (abs(z - 234) < 5), gold)
    if role == "physician":
        ink(front & (abs(x + 51 + 0.78 * (z - 248)) < 10) & (z > 92), dark)
    if role == "elder":
        collar = (z > 219 + 0.17 * abs(x)) & (z < 293) & (abs(x) < 124)
        ink(collar, (0.15, 0.085, 0.059))
        ink(collar & (z < 225 + 0.17 * abs(x)), gold)
        ink(front & (abs(x) + abs(z - 259) < 10), gold)
    if role in ("embroiderer", "trader"):
        for i in range(4):
            u = x - (10 - i * 6 if role == "embroiderer" else 30)
            v = z - 214 + i * 25
            ink(front & (abs(u) < 14) & (abs(v) < 2.5), dark)
            ink(front & ((u - 10) ** 2 + v * v < 17), gold)
    belt = body & (abs(z - waist) < 13)
    ink(belt, dark if role != "embroiderer" else (0.25, 0.055, 0.058))
    ink(belt & (abs(z - waist) > 10), gold)
    ink(front & (abs(x) < 16) & (abs(z - waist) < 9), gold)
    ink(front & (abs(x) < 11) & (abs(z - waist) < 6), (0.06, 0.132, 0.098))
    if role == "trader":
        ink(front & (abs(x + 61) < 4) & (z < 95) & (z > -63), (0.49, 0.057, 0.026))
        ink(front & (abs(x + 61) + abs(z + 50) < 13), gold)
    pixels[mask, :3] = rgb
    img.pixels.foreach_set(pixels.ravel())
    img.update()
    img.pack()
