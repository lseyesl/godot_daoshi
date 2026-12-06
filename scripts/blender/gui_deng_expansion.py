"""Modular east-bank architecture, plants and street props for Gui Deng Town."""

import math
import random


PALETTE = {
    "willow": ["565d38", "657046", "748055", "838b58"],
    "pine": ["333e38", "3d4e42", "4a5947", "55644d"],
    "ginkgo": ["8d7439", "a28846", "b49a4f", "bba157"],
    "bark": ["514639", "635442", "685b4c", "746453"],
    "clay": ["85654e", "93725a", "765745", "ad8867"],
    "cloth": ["715449", "8b6c56", "867e6a", "a09373"],
    "rope": ["8f7b57", "aa9470", "716349"],
}


def build_expansion(Geometry, register, beam, plaster, opening_frame):
    """Return local building recipes and world placements in Blender metres."""
    rng = random.Random(45109)

    def part(name):
        return register(name, Geometry())

    def profile(g, center, rings, material, sides=10, inside=None):
        """Build a lathed shell, optionally open with an interior and rim."""
        x, y = center
        outline = rings if inside is None else rings + inside
        coords = [
            (
                x + r * math.cos(i * math.tau / sides),
                y + r * math.sin(i * math.tau / sides),
                z,
            )
            for z, r in outline
            for i in range(sides)
        ]
        faces = [tuple(reversed(range(sides)))]
        for j in range(len(outline) - 1):
            a, b = j * sides, (j + 1) * sides
            faces.extend(
                (a + i, a + (i + 1) % sides, b + (i + 1) % sides, b + i)
                for i in range(sides)
            )
        faces.append(tuple(range(len(coords) - sides, len(coords))))
        g.solid(coords, faces, material)

    def crown(g, center, radii, material, rings=7):
        """Create an irregular faceted foliage clump with open shapes between branches."""
        x, y, z = center
        rx, ry, rz = radii
        points = [(x, y, z - rz)]
        for height, scale, theta in (
            (-0.40, 0.79, 0.25),
            (0.18, 1, 0),
            (0.65, 0.70, 0.25),
        ):
            for j in range(rings):
                angle = (j + theta) * math.tau / rings
                distance = scale * rng.uniform(0.87, 1.10)
                points.append(
                    (
                        x + rx * distance * math.cos(angle),
                        y + ry * distance * math.sin(angle),
                        z + rz * (height + rng.uniform(-0.10, 0.10)),
                    )
                )
        points.append((x + 0.12 * rx, y - 0.16 * ry, z + rz))
        faces = [(0, 1 + (i + 1) % rings, 1 + i) for i in range(rings)]
        for level in range(2):
            a, b = 1 + level * rings, 1 + (level + 1) * rings
            for i in range(rings):
                j = (i + 1) % rings
                faces.extend(((a + i, a + j, b + i), (a + j, b + j, b + i)))
        a = 1 + 2 * rings
        faces.extend(
            (a + i, a + (i + 1) % rings, len(points) - 1) for i in range(rings)
        )
        for face in faces:
            g.solid([points[index] for index in face], [(0, 1, 2)], material)

    # The original post and wall grid stays intact. These are additional 3 m panels.
    g = part("wall_tea_open")
    for x0, x1, z0, z1 in (
        (0.025, 0.32, 0.32, 2.77),
        (2.68, 2.975, 0.32, 2.77),
        (0.32, 2.68, 0.32, 0.80),
        (0.32, 2.68, 2.43, 2.77),
    ):
        plaster(g, x0, x1, z0, z1)
    opening_frame(g, 0.34, 2.66, 0.80, 2.43)
    g.box((1.50, -0.25, 0.83), (2.51, 0.57, 0.13), "wood", 0.018)
    for x in (0.58, 2.41):
        beam(g, (x, -0.11, 2.39), (x, -0.56, 1.87), 0.069, "timber")
    for i in range(8):
        g.box((0.43 + i * 0.305, 0.058, 0.60), (0.293, 0.125, 0.43), "wood", 0.009)

    g = part("wall_granary_vent")
    for x0, x1, z0, z1 in (
        (0.025, 2.975, 0.32, 1.85),
        (0.025, 2.975, 2.49, 2.79),
        (0.025, 0.67, 1.85, 2.49),
        (2.33, 2.975, 1.85, 2.49),
    ):
        plaster(g, x0, x1, z0, z1)
    opening_frame(g, 0.68, 2.32, 1.84, 2.49)
    g.box((1.5, 0.025, 2.16), (1.60, 0.05, 0.56), "shadow")
    for i in range(9):
        g.box((0.78 + i * 0.18, -0.08, 2.16), (0.087, 0.11, 0.57), "timber", 0.008)
    g.box((1.5, -0.14, 1.83), (1.91, 0.34, 0.12), "stone", 0.023)

    g = part("wall_granary_entry")
    for x in (0.31, 2.69):
        g.box((x, 0, 1.47), (0.57, 0.20, 2.36), "lime", 0.016, collision=True)
    g.box((1.5, 0, 2.58), (2.1, 0.20, 0.40), "lime", 0.015)
    opening_frame(g, 0.58, 2.42, 0.36, 2.43)
    for i in range(12):
        g.box(
            (0.62 + i * 0.16, -0.027, 1.39),
            (0.151, 0.13, 2.05),
            "timber" if i in (0, 5, 6, 11) else "wood",
            0.012,
        )
    for z in (0.61, 1.75, 2.32):
        g.box((1.5, -0.14, z), (1.84, 0.105, 0.10), "timber", 0.012)
    g.box((1.5, -0.17, 1.28), (0.44, 0.11, 0.10), "metal", 0.011)
    g.bounds.append({"center": (1.5, 0, 1.38), "size": (1.94, 0.24, 2.13), "yaw": 0})

    g = part("tea_valance")
    for i in range(10):
        x = i * 0.30
        left = 0.12 + rng.uniform(-0.028, 0.028)
        right = 0.12 + rng.uniform(-0.039, 0.059)
        g.solid(
            [
                (x, -0.03, 0),
                (x + 0.286, -0.03, 0),
                (x + 0.286, -0.068, -right),
                (x, -0.055, -left),
            ],
            [(0, 1, 2, 3)],
            "cloth",
        )
    g.box((1.5, 0.006, 0.02), (3, 0.06, 0.037), "wood", 0.005)

    g = part("pavilion_roof_3m")

    def ridge(y):
        return 0.91 - 0.40 * abs(y - 1.5) - 0.060 * (1 - ((y - 1.5) / 1.9) ** 2)

    for i in range(14):
        x = -0.45 + i * 0.281
        for j in range(10):
            y = -0.43 + j * 0.386
            g.sheet(
                x, x + 0.270, y, y + 0.380, lambda _, v: ridge(v) + 0.026, 0.072, "tile"
            )
            g.sheet(
                x + 0.18,
                x + 0.276,
                y,
                y + 0.380,
                lambda _, v: ridge(v) + 0.085,
                0.105,
                "tile",
            )
        g.box((x + 0.136, 1.5, 0.929), (0.275, 0.25, 0.16), "tile", 0.022)
    for y in (-0.41, 3.41):
        g.box((1.50, y, 0.139), (3.89, 0.19, 0.18), "timber", 0.018)
    for x in (-0.38, 3.38):
        direction = -1 if x < 0 else 1
        beam(g, (x, 1.50, 0.91), (x + 0.42 * direction, 1.50, 1.13), 0.15, "tile")
        for y in (-0.38, 3.38):
            beam(
                g,
                (x - 0.13 * direction, y, 0.14),
                (x + 0.47 * direction, y, 0.39),
                0.095,
                "timber",
            )

    g = part("pavilion_rail")
    for x in (0.18, 1.50, 2.82):
        g.box((x, 0, 0.35), (0.135, 0.15, 0.72), "timber", 0.018)
    for h in (0.25, 0.64):
        g.box((1.50, 0, h), (3, 0.15, 0.12), "wood", 0.012)
    for x in (0.64, 1.06, 1.96, 2.39):
        g.box((x, 0, 0.46), (0.105, 0.12, 0.36), "wood", 0.01)
    g.bounds.append({"center": (1.50, 0, 0.37), "size": (3, 0.16, 0.74), "yaw": 0})

    g = part("gate_sign")
    g.box((0, 0, 0), (1.39, 0.12, 0.31), "timber", 0.033)
    g.box((0, -0.069, 0), (1.23, 0.04, 0.21), "wood", 0.022)
    for x in (-0.38, -0.13, 0.12, 0.36):
        beam(g, (x - 0.034, -0.095, 0.041), (x + 0.055, -0.095, -0.041), 0.030, "paper")

    g = part("gate_wing")
    g.box((0.22, 0, 0.94), (0.44, 0.23, 1.86), "lime", 0.024, collision=True)
    g.box((0.22, 0, 1.91), (0.47, 0.33, 0.12), "tile", 0.020)
    g.box((0.22, 0, 0.16), (0.46, 0.27, 0.33), "stone", 0.018)

    # Trees use tapered polygonal wood, branching silhouettes and separate foliage clumps.
    def trunk(g, nodes, thickness):
        for i, (a, b) in enumerate(zip(nodes, nodes[1:])):
            beam(g, a, b, thickness * (1 - i / (len(nodes) + 1)), "bark")
        g.bounds.append(
            {"center": (0, 0, 0.83), "size": (thickness, thickness, 1.66), "yaw": 0}
        )

    g = part("tree_willow")
    trunk(
        g,
        [
            (0, 0, 0),
            (0.15, 0.04, 1.38),
            (-0.07, 0.11, 2.69),
            (0.30, 0.08, 3.73),
            (0.66, 0.12, 4.46),
        ],
        0.44,
    )
    for i in range(8):
        ang = i * math.tau / 8 + 0.20
        tip = (
            1.60 * math.cos(ang) + 0.28,
            1.31 * math.sin(ang),
            4.39 + rng.uniform(-0.35, 0.48),
        )
        beam(g, (0.10, 0.07, 2.91), tip, 0.126, "bark")
        crown(g, tip, (0.83, 0.64, 0.68), "willow")
        for j in range(3):
            x, y, z = tip
            a = (x + rng.uniform(-0.36, 0.36), y + rng.uniform(-0.38, 0.38), z - 0.13)
            b = (
                a[0] + 0.18 * math.cos(ang),
                a[1] + 0.16 * math.sin(ang),
                z - rng.uniform(1.02, 1.64),
            )
            beam(g, a, b, 0.035, "bark")
            crown(
                g,
                ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2),
                (0.115, 0.13, (a[2] - b[2]) * 0.54),
                "willow",
                5,
            )

    g = part("tree_black_pine")
    trunk(
        g,
        [
            (0, 0, 0),
            (0.21, 0.06, 1.2),
            (0.50, 0.01, 2.14),
            (0.27, 0.06, 3.25),
            (0.66, 0.04, 4.50),
        ],
        0.43,
    )
    for a, b, c, size in (
        ((0.21, 0.06, 1.5), (-0.65, 0.27, 2.48), (-1.38, 0.42, 2.75), 1.04),
        ((0.44, 0.01, 2.08), (1.05, 0.40, 2.91), (1.87, 0.46, 3.15), 1.18),
        ((0.32, 0.04, 2.74), (-0.15, -0.75, 3.35), (-0.54, -1.17, 3.74), 0.88),
        ((0.43, 0.06, 3.37), (0.73, 0.25, 4.17), (1.25, 0.41, 4.54), 0.73),
    ):
        beam(g, a, b, 0.135, "bark")
        beam(g, b, c, 0.091, "bark")
        crown(g, c, (size, size * 0.71, 0.39), "pine")
    crown(g, (0.66, 0.04, 4.58), (0.82, 0.65, 0.42), "pine")

    g = part("tree_ginkgo")
    trunk(
        g,
        [
            (0, 0, 0),
            (-0.11, 0.06, 1.20),
            (0.03, 0.10, 2.52),
            (-0.15, 0.14, 3.70),
            (0.09, 0.10, 5.26),
        ],
        0.45,
    )
    for i in range(12):
        a = i * 2.39996
        height = 3.12 + i * 0.191
        radius = 1.44 * (1 - i * 0.043)
        tip = (
            radius * math.cos(a),
            radius * 0.77 * math.sin(a),
            height + rng.uniform(-0.13, 0.25),
        )
        beam(g, (0, 0.09, height - 0.86), tip, 0.115 - i * 0.004, "bark")
        crown(g, tip, (0.78 - i * 0.026, 0.65 - i * 0.018, 0.73 - i * 0.014), "ginkgo")

    g = part("tree_dead_locust")
    trunk(
        g,
        [
            (0, 0, 0),
            (0.11, -0.05, 1.18),
            (-0.23, 0.19, 2.29),
            (-0.11, 0.20, 3.44),
            (-0.46, 0.38, 4.39),
        ],
        0.55,
    )
    for i in range(8):
        a = i * 2.39996
        root = (0, 0.13, 1.46 + i * 0.23)
        elbow = (0.82 * math.cos(a), 0.76 * math.sin(a), root[2] + 0.49)
        tip = (
            1.37 * math.cos(a),
            1.22 * math.sin(a),
            root[2] + 0.98 + rng.uniform(-0.09, 0.38),
        )
        beam(g, root, elbow, 0.146, "bark")
        beam(g, elbow, tip, 0.074, "bark")
        beam(
            g,
            elbow,
            (tip[0] * 0.70 - 0.21, tip[1] * 0.74 + 0.18, tip[2] + 0.31),
            0.043,
            "bark",
        )
    for i in range(4):
        a = i * math.tau / 4 + 0.48
        beam(
            g,
            (0, 0, 0.29),
            (0.69 * math.cos(a), 0.62 * math.sin(a), 0.035),
            0.14,
            "bark",
        )

    # Props have base-height pivots except hanging items, whose pivots sit at the hook.
    g = part("prop_ceramic_jar")
    profile(
        g,
        (0, 0),
        [
            (0.015, 0.18),
            (0.12, 0.28),
            (0.48, 0.34),
            (0.63, 0.29),
            (0.75, 0.16),
            (0.77, 0.17),
        ],
        "clay",
        inside=[(0.77, 0.137), (0.65, 0.13), (0.49, 0.24), (0.135, 0.18)],
    )
    for z, r in ((0.20, 0.302), (0.43, 0.337), (0.72, 0.182)):
        profile(
            g,
            (0, 0),
            [(z, r), (z + 0.025, r + 0.005), (z + 0.049, r - 0.005)],
            "wood",
            inside=[(z + 0.049, r - 0.016), (z, r - 0.014)],
        )
    g.bounds.append({"center": (0, 0, 0.36), "size": (0.60, 0.60, 0.72), "yaw": 0})

    g = part("prop_woven_basket")
    profile(
        g,
        (0, 0),
        [(0.018, 0.18), (0.14, 0.23), (0.33, 0.32), (0.37, 0.33)],
        "rope",
        12,
        [(0.37, 0.30), (0.32, 0.28), (0.07, 0.16)],
    )
    for i in range(12):
        a = i * math.tau / 12
        beam(
            g,
            (0.21 * math.cos(a), 0.21 * math.sin(a), 0.083),
            (0.317 * math.cos(a + 0.22), 0.317 * math.sin(a + 0.22), 0.36),
            0.019,
            "wood",
        )
    for i in range(9):
        a, b = i * math.pi / 9, (i + 1) * math.pi / 9
        beam(
            g,
            (0.31 * math.cos(a), 0, 0.34 + 0.34 * math.sin(a)),
            (0.31 * math.cos(b), 0, 0.34 + 0.34 * math.sin(b)),
            0.040,
            "rope",
        )

    g = part("prop_bamboo_fish_trap")
    for z, r in ((0.028, 0.20), (0.13, 0.24), (0.29, 0.18), (0.57, 0.085)):
        profile(
            g,
            (0, 0),
            [(z, r), (z + 0.024, r + 0.006)],
            "rope",
            9,
            [(z + 0.024, r - 0.018), (z, r - 0.018)],
        )
    for i in range(9):
        a = i * math.tau / 9
        pts = [
            (r * math.cos(a), r * math.sin(a), z)
            for z, r in ((0.02, 0.20), (0.16, 0.25), (0.40, 0.13), (0.58, 0.086))
        ]
        for first, second in zip(pts, pts[1:]):
            beam(g, first, second, 0.021, "wood")

    g = part("prop_grain_sack")
    profile(
        g,
        (0, 0),
        [
            (0.01, 0.18),
            (0.10, 0.25),
            (0.35, 0.24),
            (0.52, 0.15),
            (0.58, 0.092),
            (0.64, 0.118),
        ],
        "cloth",
        8,
    )
    g.cylinder((0, 0, 0.562), (0.104, 0.095), 0.039, "rope", 8)
    beam(g, (0.05, 0, 0.56), (0.16, 0.077, 0.48), 0.028, "rope")

    g = part("prop_handcart")
    g.box((0, 0, 0.51), (1.20, 0.82, 0.13), "timber", 0.023, collision=True)
    for i in range(6):
        g.box((-0.50 + i * 0.20, 0, 0.598), (0.187, 0.76, 0.068), "wood", 0.012)
    for y in (-0.46, 0.46):
        g.box((0, y, 0.67), (1.23, 0.095, 0.24), "wood", 0.012)
        for i in range(10):
            a, b = i * math.tau / 10, (i + 1) * math.tau / 10
            start = (0.35 * math.cos(a), y, 0.365 + 0.35 * math.sin(a))
            end = (0.35 * math.cos(b), y, 0.365 + 0.35 * math.sin(b))
            beam(g, start, end, 0.075, "timber")
            if i % 2 == 0:
                beam(g, (0, y, 0.365), start, 0.056, "wood")
        beam(g, (0.29, y, 0.46), (1.26, y * 0.75, 0.60), 0.093, "timber")
    beam(g, (0, -0.54, 0.36), (0, 0.54, 0.36), 0.095, "metal")

    g = part("prop_mooring_post")
    g.box((0, 0, 0.40), (0.26, 0.25, 0.80), "bark", 0.037, collision=True)
    g.box((0, 0, 0.81), (0.32, 0.28, 0.11), "wood", 0.027)
    for z in (0.57, 0.63, 0.69):
        profile(
            g,
            (0, 0),
            [(z, 0.16), (z + 0.044, 0.163)],
            "rope",
            9,
            [(z + 0.044, 0.131), (z, 0.131)],
        )

    g = part("prop_wash_basin")
    profile(
        g,
        (0, 0),
        [(0.02, 0.23), (0.20, 0.30), (0.33, 0.38), (0.37, 0.40)],
        "wood",
        12,
        [(0.37, 0.35), (0.30, 0.32), (0.075, 0.20)],
    )
    for z, r in ((0.11, 0.29), (0.305, 0.382)):
        profile(
            g,
            (0, 0),
            [(z, r), (z + 0.043, r + 0.013)],
            "metal",
            12,
            [(z + 0.043, r - 0.016), (z, r - 0.016)],
        )

    g = part("prop_oil_lamp")
    profile(
        g,
        (0, 0),
        [(0.01, 0.10), (0.10, 0.09), (0.14, 0.06), (0.20, 0.14), (0.24, 0.171)],
        "clay",
        9,
        [(0.24, 0.133), (0.19, 0.105), (0.166, 0.061)],
    )
    g.cylinder((0.085, -0.034, 0.235), (0.033, 0.029), 0.046, "shadow", 7)
    crown(g, (0.080, -0.037, 0.283), (0.026, 0.022, 0.055), "amber", 5)

    g = part("prop_incense_burner")
    profile(
        g,
        (0, 0),
        [(0.04, 0.13), (0.13, 0.20), (0.23, 0.21), (0.28, 0.18), (0.31, 0.207)],
        "metal",
        9,
        [(0.31, 0.171), (0.26, 0.158), (0.14, 0.128)],
    )
    for i in range(3):
        a = i * math.tau / 3
        g.box(
            (0.125 * math.cos(a), 0.125 * math.sin(a), 0.048),
            (0.078, 0.076, 0.093),
            "metal",
            0.011,
        )
    for x, y, z in ((-0.032, -0.01, 0.45), (0.012, 0.026, 0.43), (0.057, -0.032, 0.41)):
        beam(g, (x, y, 0.223), (x + 0.013, y + 0.007, z), 0.011, "wood")

    g = part("prop_shop_banner")
    beam(g, (-0.39, 0, 0), (0.39, 0, 0), 0.047, "timber")
    for i in range(6):
        x = -0.32 + i * 0.106
        foot = -0.87 + rng.uniform(-0.048, 0.073)
        g.solid(
            [
                (x, 0, -0.06),
                (x + 0.106, 0, -0.06),
                (x + 0.106, -0.066, foot),
                (x, -0.053, foot + 0.026),
            ],
            [(0, 1, 2, 3)],
            "cloth",
        )
    for z in (-0.24, -0.36, -0.51):
        beam(g, (-0.10, -0.071, z), (0.10, -0.073, z + 0.031), 0.028, "paper")

    def entry(name, x, y, z=0, yaw=0):
        return {"part": name, "p": [x, y, z], "yaw": yaw}

    def courtyard_frame(bays, walls):
        width = bays * 3
        rows = []
        for side, x, y, heading in (
            (0, 0, 0, 0),
            (1, width, 0, math.pi / 2),
            (2, width, 6, math.pi),
            (3, 0, 6, -math.pi / 2),
        ):
            for i, panel in enumerate(walls[side]):
                u, v = x + 3 * i * math.cos(heading), y + 3 * i * math.sin(heading)
                rows.extend(
                    [
                        entry("post_corner" if i == 0 else "post", u, v, yaw=heading),
                        entry("header_3m", u, v, yaw=heading),
                        entry("foundation_3m", u, v, yaw=heading),
                        entry(panel, u, v, yaw=heading),
                    ]
                )
        for i in range(bays):
            u = 3 * i
            rows.extend(
                [
                    entry("floor_3m", u, 0),
                    entry("floor_3m", u, 3),
                    entry("roof_slope_3m", u, 3, 3),
                    entry("roof_slope_3m", u + 3, 3, 3, math.pi),
                    entry("ridge_3m", u, 3, 3),
                    entry("eave_3m", u, 3, 3),
                    entry("eave_3m", u + 3, 3, 3, math.pi),
                ]
            )
        rows.extend(
            [
                entry("gable", 0, 3, 3),
                entry("gable", width, 3, 3),
                entry("ridge_cap", 0, 3, 3, math.pi),
                entry("ridge_cap", width, 3, 3),
            ]
        )
        return rows

    def small_roof(rails):
        rows = [entry("floor_3m", 0, 0), entry("pavilion_roof_3m", 0, 0, 2.96)]
        for x, y, a in (
            (0, 0, 0),
            (3, 0, math.pi / 2),
            (3, 3, math.pi),
            (0, 3, -math.pi / 2),
        ):
            rows.extend(
                [entry("post_corner", x, y, yaw=a), entry("header_3m", x, y, yaw=a)]
            )
        rows.extend(rails)
        return rows

    solid = "wall_solid_3m"
    tea = courtyard_frame(
        3,
        [
            ["wall_tea_open", "wall_tea_open", "wall_window"],
            [solid, solid],
            [solid] * 3,
            [solid, solid],
        ],
    )
    for x in (0, 3):
        tea.extend(
            [entry("awning", x, -0.035, 2.74), entry("tea_valance", x, -1.13, 2.42)]
        )
    tea.extend(
        [
            entry("prop_shop_banner", 6.55, -0.23, 2.44),
            entry("prop_oil_lamp", 1.81, -0.24, 0.90),
        ]
    )
    granary = courtyard_frame(
        2,
        [
            ["wall_granary_entry", "wall_granary_vent"],
            [solid, "wall_granary_vent"],
            [solid, solid],
            [solid, "wall_granary_vent"],
        ],
    )
    granary.extend(
        [entry("awning", 0, -0.049, 2.77), entry("prop_grain_sack", 2.73, -0.64)]
    )
    pavilion = small_roof(
        [
            entry("pavilion_rail", 3, 0, yaw=math.pi / 2),
            entry("pavilion_rail", 3, 3, yaw=math.pi),
            entry("pavilion_rail", 0, 3, yaw=-math.pi / 2),
            entry("lantern", 1.5, 1.5, 2.73),
            entry("table", 1.5, 2.30),
            entry("prop_oil_lamp", 1.1, 2.31, 0.795),
            entry("prop_incense_burner", 1.65, 2.29, 0.795),
        ]
    )
    gate = small_roof(
        [
            entry("gate_wing", 0, 0),
            entry("gate_wing", 2.55, 0),
            entry("gate_wing", 0, 3),
            entry("gate_wing", 2.55, 3),
            entry("gate_sign", 1.5, -0.16, 2.58),
        ]
    )

    assemblies = {
        "riverside_tea_shop": tea,
        "grain_store": granary,
        "watch_pavilion": pavilion,
        "market_gate": gate,
    }
    buildings = [
        {"assembly": "riverside_tea_shop", "p": [16.85, 10.5, 0], "yaw": -math.pi / 2},
        {"assembly": "grain_store", "p": [16.85, 0.5, 0], "yaw": -math.pi / 2},
        {"assembly": "watch_pavilion", "p": [13.10, 17.5, 0], "yaw": -math.pi / 2},
        {"assembly": "market_gate", "p": [12.65, 10.65, 0], "yaw": 0},
    ]
    extras = [
        entry("tree_willow", 12.19, 12.0, yaw=0.2),
        entry("tree_willow", 3.94, 28.3, yaw=1.55),
        entry("tree_black_pine", 18.52, 15.35, yaw=-0.56),
        entry("tree_black_pine", -9.35, 16.5, yaw=0.69),
        entry("tree_ginkgo", 16.21, 24.48, yaw=0.45),
        entry("tree_ginkgo", -12.6, 8.0, yaw=0.45),
        entry("tree_dead_locust", 17.6, -7.85, yaw=0.77),
        entry("tree_dead_locust", -11.66, 6.16, yaw=1.12),
        entry("prop_ceramic_jar", 0.47, 13.15),
        entry("prop_ceramic_jar", 16.19, 6.63, yaw=1.2),
        entry("prop_woven_basket", 16.22, 5.56, yaw=0.7),
        entry("prop_woven_basket", -11.0, 11.25),
        entry("prop_bamboo_fish_trap", 12.30, 13.14),
        entry("prop_bamboo_fish_trap", 4.01, 26.9, yaw=0.84),
        entry("prop_grain_sack", 16.05, -1.8, yaw=0.7),
        entry("prop_grain_sack", 16.15, -2.37),
        entry("prop_handcart", 15.20, 1.0, yaw=math.pi * 0.45),
        entry("prop_mooring_post", 11.66, 17.9),
        entry("prop_mooring_post", 4.1, 27.8),
        entry("prop_wash_basin", -10.53, 10.71),
    ]
    extras.extend(
        entry("earth", x, y) for x in (19, 22) for y in (-9, -6, -3, 0, 3, 6, 9, 12)
    )
    return {
        "assemblies": assemblies,
        "buildings": buildings,
        "placements": extras,
        "new_modules": [
            "wall_tea_open",
            "wall_granary_vent",
            "wall_granary_entry",
            "tea_valance",
            "pavilion_roof_3m",
            "pavilion_rail",
            "gate_sign",
            "gate_wing",
            "tree_willow",
            "tree_black_pine",
            "tree_ginkgo",
            "tree_dead_locust",
            "prop_ceramic_jar",
            "prop_woven_basket",
            "prop_bamboo_fish_trap",
            "prop_grain_sack",
            "prop_handcart",
            "prop_mooring_post",
            "prop_wash_basin",
            "prop_oil_lamp",
            "prop_incense_burner",
            "prop_shop_banner",
        ],
    }
