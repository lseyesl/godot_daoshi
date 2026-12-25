"""Refine the forehead, eyelids and nose after the broader silhouette pass."""

import numpy as np
from painted_planes import PROFILES, sat, surface_groups


def refine(obj, name):
    m = obj.data
    groups = surface_groups(m)
    skin = groups == 1
    cx, eye, lip, _ = PROFILES[name]
    girl = name == "paper-artisan"
    monk = name == "temple-keeper"
    xyz = np.array([v.co[:] for v in m.vertices]) * 1000
    x, y, z = xyz.T
    u = abs(x - cx)
    shift = np.zeros_like(xyz)
    attr = m.color_attributes["Pigment"]
    rgba = np.empty((len(m.loops), 4), dtype="f")
    attr.data.foreach_get("color", rgba.ravel())
    inds = np.array([l.vertex_index for l in m.loops])
    rgb = rgba[:, :3]

    def wash(mask, tint):
        rgb[:] += mask[inds, None] * (np.asarray(tint) - rgb)

    if not monk:
        # Locate the atlas returns by the tiny UV swatch assigned in hairline.refine.
        uv = m.uv_layers.active.data
        swatch = np.array((0.545, 0.982) if girl else (0.685, 0.85))
        inside = set()
        returns = []
        for p in m.polygons:
            if (
                p.material_index == 1
                and len(p.vertices) == 4
                and p.center.y < -0.015
                and p.center.z > 0.395
            ):
                if (
                    np.max(
                        abs(np.array([uv[j].uv[:] for j in p.loop_indices]) - swatch)
                    )
                    < 0.0007
                ):
                    inside.update(p.vertices[2:])
                    returns.extend(p.loop_indices)
                    for j in p.loop_indices:
                        uv[j].uv = np.array(
                            (0.69971, 0.25439) if girl else (0.04736, 0.94189)
                        ) + (np.array(uv[j].uv[:]) - swatch)
        inner = np.zeros(len(x), bool)
        inner[list(inside)] = True
        fringe = (
            sat((-y - 16) / 24)
            * sat((z - 397) / 21)
            * sat((465 - z) / 17)
            * sat((51 - u) / 16)
        )
        shift[:, 2] += inner * fringe * 9
        forehead = skin * sat((z - 420) / 13) * sat((-y - 22) / 27) * sat((45 - u) / 14)
        shift[:, 1] -= forehead * 3
        shift[:, 2] += forehead * (4 if girl else 3)
        # Lift the asymmetrical part but keep the side locks seated.
        shift[:, 2] += (
            fringe
            * (groups == 0)
            * (
                2.8 * sat((31 - u) / 20)
                if girl
                else 4 * sat((31 - u) / 16) - 3 * sat((x - 12) / 12)
            )
        )
        wash(forehead * 0.75, [0.75, 0.54, 0.38] if girl else [0.68, 0.47, 0.32])
    # Straighten the upper lid and recover the horizontal ink stroke.
    h = eye - (2 if girl else 0.8)
    front = sat((-y - 35) / 14)
    orbit = sat((16 - abs(u - 18)) / 9) * sat((12 - abs(z - h)) / 8) * front
    movable = skin | ((groups == 3) & (z > eye - 13))
    shift[:, 2] += (
        orbit
        * movable
        * (
            (-0.45 if girl else -0.55 if monk else 0)
            - (0.115 if girl else 0.045) * (u - 18)
        )
    )
    shift[:, 0] += orbit * movable * np.sign(x - cx) * (0.8 if girl else -0.6)
    line = sat((13 - abs(u - 18)) / 4) * front * skin
    wash(
        line
        * sat((2.45 - abs(z - h - 2.0 - ((u - 18) * 0.115 if girl else 0))) / 1.4)
        * (0.67 if monk else 0.78),
        [0.18, 0.105, 0.062],
    )
    wash(line * sat((3.2 - abs(z - h + 2.6)) / 2) * 0.24, [0.65, 0.455, 0.305])
    eyes = (groups == 3) & (z > eye - 13)
    pupil = eyes[inds] & (rgb[:, 0] < 0.16)
    rgb[pupil] = [0.093, 0.056, 0.032]
    rgb[eyes[inds] & ~pupil] = [0.585, 0.42, 0.295] if girl else [0.51, 0.375, 0.263]
    # Fit broad facets through the bridge, alar plane and underside.
    tip = 416 if monk else 381 if girl else 384
    dz = z - tip
    width = 10 if monk else 7 if girl else 8
    nose = (
        skin
        * sat((width + 5 - u) / 6)
        * sat((dz + 12) / 7)
        * sat((eye + 11 - z) / 10)
        * sat((-y - (66 if monk else 56)) / 8)
    )
    ridge = np.interp(
        dz,
        [-12, -6, -2, 2, 18, 34],
        (
            [81, 82, 90, 90, 76, 71]
            if monk
            else [66, 68, 76, 76, 69, 67] if girl else [69, 70, 79, 79, 69, 67]
        ),
    )
    depth = ridge - np.maximum(0, u - 1.6) * np.interp(
        dz, [-10, -3, 3, 20], [0.65, 1.23, 1.45, 0.67]
    )
    shift[:, 1] += (-depth - y) * nose * 0.43
    shift[:, 2] -= nose * sat((12 - abs(dz)) / 7) * (2.1 if monk else 1.1)
    wash(nose * 0.94, [0.66, 0.472, 0.329] if monk else [0.76, 0.54, 0.37])
    wash(nose * sat((u - 0.75) / 2) * sat((9 - u) / 5) * 0.35, [0.31, 0.19, 0.12])
    wash(
        nose
        * sat((width + 1 - u) / 2.4)
        * sat(((6.6 if monk else 3.6) - abs(dz + 5) - 0.28 * u) / 1.85)
        * (0.9 if monk else 0.61),
        [0.18, 0.102, 0.06] if monk else [0.30, 0.18, 0.11],
    )
    if monk:
        # Split the guardian's nose into a lit ridge and two angular underside planes.
        base = skin * front * sat((14 - u) / 3) * sat((dz + 16) / 4) * sat((9 - dz) / 6)
        under = (
            sat((dz + 13 - 0.50 * u) / 3.7)
            * sat((1.8 - dz - 0.41 * u) / 4.5)
            * sat((10.5 - u) / 1.8)
        )
        wash(base, [0.64, 0.451, 0.308])
        wash(base * under, [0.38, 0.247, 0.166])
        wash(base * under * (x > cx), [0.27, 0.193, 0.142])
        shift[:, 2] -= base * sat((11 - u) / 8) * sat((10 - abs(dz + 6)) / 5) * 0.55
    if monk:
        # Taper each lobe towards the jaw using cross sections of the original
        # ears. Keep the ear root continuous with the side of the skull.
        side = np.sign(x)
        radius = abs(x)
        ear = (
            skin
            * sat((radius - 40) / 10)
            * sat((z - 385) / 13)
            * sat((462 - z) / 10)
            * sat((y + 27) / 11)
            * sat((24 - y) / 14)
        )
        levels = [398, 405, 415, 428, 438, 445, 454]
        old = np.interp(z, levels, [60, 65, 69, 71, 70, 68, 65]) - (x < 0) * 4
        goal = np.interp(z, levels, [49, 52, 56, 60, 63, 65, 63]) + (x < 0) * 4
        shift[:, 0] += side * ear * (goal - old) * sat((radius - 40) / (old - 40))
        shift[:, 2] += ear * np.interp(z, levels, [5, 4, 3, 2, 1, 1, 0])
        shift[:, 1] += ear * np.interp(z, levels, [3, 4, 4, 2, -1, -2, -2])
        # Round the lobe into its attachment and flatten the top rim.
        root = (
            skin
            * sat((radius - 35) / 8)
            * sat((z - 384) / 12)
            * sat((420 - z) / 14)
            * sat((y + 24) / 9)
            * sat((15 - y) / 10)
        )
        shift[:, 2] -= root * sat((62 - radius) / 17) * np.where(x > 0, 6.5, 7.5)
        shift[:, 0] -= side * root * sat((58 - radius) / 12) * np.where(x > 0, 2.6, 0.3)

        shift[:, 1] += ear * sat((435 - z) / 12) * sat((z - 407) / 11) * 2.3
        # Ease the join below the ear, without widening the front jaw.
        join = (
            skin
            * sat((radius - 27) / 10)
            * sat((49 - radius) / 11)
            * sat((y + 32) / 16)
            * sat((14 - y) / 12)
            * sat((20 - abs(z - 404)) / 13)
        )
        shift[:, 0] += side * join * 2.3
        # Smooth the folded rim, with the scalp held fixed.
        smooth = ear * sat((radius - 41) / 7) * 0.48
        edges = np.array([e.vertices[:] for e in m.edges])
        degree = np.maximum(1, np.bincount(edges.ravel(), minlength=len(x)))[:, None]

        def relax(mask, passes):
            for _ in range(passes):
                source = xyz + shift
                total = np.zeros_like(source)
                for i, j in ((0, 1), (1, 0)):
                    np.add.at(total, edges[:, i], source[edges[:, j]])
                shift[:] += mask[:, None] * (total / degree - source)

        relax(smooth, 4)
        # Bring the top edge level with the temple, and tuck the inside
        # of the lobe down along the cheek instead of leaving a V-shaped notch.
        radial = abs(x + shift[:, 0])
        rise = (
            skin
            * sat((y + 25) / 14)
            * sat((19 - y) / 10)
            * sat((radius - 40) / 11)
            * sat((z - 438) / 12)
            * sat((470 - z) / 13)
        )
        shift[:, 2] += rise * np.interp(radial, [43, 52, 60, 67], [0, 3, 2, -2.5])
        shift[:, 2] -= (
            skin
            * sat((z - 392) / 10)
            * sat((423 - z) / 12)
            * sat((12 - abs(radial - 37)) / 8)
            * sat((y + 30) / 15)
            * sat((17 - y) / 15)
            * np.where(x < 0, 5.5, 4.5)
        )
        shift[:, 2] += root * sat((radial - 44) / 8) * 1.4
        lower = (
            skin
            * sat((16 - abs(z - 405)) / 9)
            * sat((16 - abs(radial - 43)) / 10)
            * sat((y + 29) / 12)
            * sat((14 - y) / 10)
        )
        relax(0.48 * lower, 3)
        wash(ear * 0.87, [0.625, 0.445, 0.306])
        bowl = (
            sat((z - 414) / 12)
            * sat((451 - z) / 9)
            * sat((old - radius) / 7)
            * sat((radius - 46) / 9)
        )
        wash(ear * bowl * 0.66, [0.31, 0.212, 0.147])
    # Evaluate the same continuous vertical map on each pose, so the upper
    # and lower lids still meet on a blink. Keep the brow outside the falloff.
    aperture = front * sat((16 - abs(u - 18)) / 8) * movable
    strength = np.where(eyes, 0.26, 0.55 if girl else 0.43 if monk else 0.48)
    center = h - (0.6 if monk else 0.35)

    def lift(coords):
        dz = coords[:, 2] * 1000 - center
        return (
            aperture
            * sat((11 - abs(dz)) / 6)
            * (np.clip(dz, -3.4, 3.4) * strength + 0.9)
        )

    for key in m.shape_keys.key_blocks:
        points = np.empty(xyz.size, dtype="f")
        key.data.foreach_get("co", points)
        points[2::3] += lift(points.reshape(-1, 3)) * 0.001
        points += shift.ravel() * 0.001
        key.data.foreach_set("co", points)
    shift[:, 2] += lift(xyz * 0.001)
    m.vertices.foreach_set("co", np.array((xyz + shift) * 0.001, dtype="f").ravel())
    attr.data.foreach_set("color", rgba.ravel())
    m.update()
    # Share broad nose planes instead of shading individual nostril folds.
    normals = np.array([n.vector[:] for n in m.corner_normals])
    axis = np.sign(x - cx) * sat((u - 0.65) / 1.3)
    slope = sat((-1 - dz) / 2.2) * sat((dz + 12) / 5)
    target = np.stack(
        [
            axis * (0.67 if monk else 0.49) * (1 - 0.4 * slope),
            -np.ones(len(x)),
            0.14 - 0.69 * slope,
        ],
        axis=1,
    )
    target /= np.linalg.norm(target, axis=1)[:, None]
    mix = (
        sat((width + 4 - u) / 4)
        * sat((dz + 12) / 3)
        * sat((eye + 1 - z) / 7)
        * front
        * skin
    )[inds, None]
    normals += (target[inds] - normals) * mix
    if monk:
        planes = np.stack(
            [np.sign(x - cx) * 0.62, -np.ones(len(x)), 0.10 - 0.54 * under], axis=1
        )
        normals += (planes[inds] - normals) * base[inds, None]
    # Soft ochre eye sockets and matte roots, including the underside of the bangs.
    orbital = front * sat((16 - abs(u - 19)) / 6) * sat((12 - abs(z - h)) / 6)
    plane = np.stack(
        [0.32 * np.sign(x - cx), -np.ones(len(x)), np.zeros(len(x))], axis=1
    )
    normals += (plane[inds] - normals) * ((skin * 0.73 + eyes * 0.85) * orbital)[
        inds, None
    ]
    if not monk:
        roots = inds[returns]
        tangent = np.stack(
            [
                np.clip((x[roots] - cx) / 46, -0.82, 0.82),
                -np.ones(len(roots)),
                0.23 * np.sin(x[roots] / 6),
            ],
            axis=1,
        )
        normals[returns] = 0.72 * tangent + 0.28 * normals[returns]
        normals[returns, 2] -= 0.23 if girl else 0.36
    if monk:
        # Broad ear planes, with a darker hollow and a light top rim.
        shell = np.stack([0.55 * side, -np.ones(len(x)), (z - 431) / 32], axis=1)
        normals += (shell[inds] - normals) * np.maximum(
            0.47 * ear[inds, None], 0.24 * lower[inds, None]
        )
    normals /= np.maximum(1e-8, np.linalg.norm(normals, axis=1)[:, None])
    m.normals_split_custom_set(normals.tolist())
    m.update()
