"""Low-poly costume pieces in the unscaled bind frame, in millimetres."""

import bpy, numpy as np
from math import sin, cos, pi
from mathutils import Vector
from painted_planes import surface_groups
from textiles import fabric, tailor

INK = "30242a"
GOLD = "c48a47"
RED = "9f3c32"
WOOD = "6c3926"
PAPER = "e1c99a"
JADE = "497e72"


def pigment(hexcode):
    return (np.array(list(bytes.fromhex(hexcode))) / 255) ** 1.36


class Kit:
    def __init__(self):
        self.points = []
        self.faces = []
        self.colors = []
        self.bind = []
        self.bone = "pelvis"

    def solid(self, rings, color, closed=True):
        start = len(self.points)
        n = len(rings[0])
        for ring in rings:
            self.points.extend(ring)
            self.bind.extend([self.bone] * n)

        def poly(indices, shade):
            self.faces.append(tuple(indices))
            self.colors.append(pigment(color) * shade)

        if closed:
            poly(reversed(range(start, start + n)), 0.74)
        for row in range(len(rings) - 1):
            for i in range(n):
                a = start + row * n + i
                b = start + row * n + (i + 1) % n
                poly((a, b, b + n, a + n), (0.94, 1.05, 0.90, 1, 0.86, 1.12)[i % 6])
        if closed:
            poly(range(len(self.points) - n, len(self.points)), 1.12)

    def band(self, levels, color, x=0, y=0, n=12, closed=True):
        self.solid(
            [
                [
                    (x + rx * sin(i * 2 * pi / n), y - ry * cos(i * 2 * pi / n), z)
                    for i in range(n)
                ]
                for z, rx, ry in levels
            ],
            color,
            closed,
        )

    def box(self, c, size, color):
        x, y, z = c
        a, b, d = np.array(size) / 2
        self.solid(
            [
                [
                    (x + i * a, y + j * b, z + h * d)
                    for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))
                ]
                for h in (-1, 1)
            ],
            color,
        )

    def rod(self, a, b, r, color, n=7):
        axis = (Vector(b) - Vector(a)).normalized()
        u = axis.orthogonal().normalized()
        v = axis.cross(u)
        self.solid(
            [
                [
                    tuple(
                        Vector(p)
                        + r * (cos(i * 2 * pi / n) * u + sin(i * 2 * pi / n) * v)
                    )
                    for i in range(n)
                ]
                for p in (a, b)
            ],
            color,
        )

    def bead(self, c, r, color):
        x, y, z = c
        self.band(
            [(z - r, 0.2 * r, 0.2 * r), (z, r, r), (z + r, 0.2 * r, 0.2 * r)],
            color,
            x,
            y,
            7,
        )

    def finish(self, rig, role):
        mesh = bpy.data.meshes.new("Trade details")
        mesh.from_pydata((np.asarray(self.points) / 1000).tolist(), [], self.faces)
        mesh.update()
        layer = mesh.color_attributes.new(
            name="Dye", type="FLOAT_COLOR", domain="CORNER"
        )
        for p, c in zip(mesh.polygons, self.colors):
            for j in p.loop_indices:
                layer.data[j].color = (*c, 1)
        mat = bpy.data.materials.new("Hand painted trim")
        mat.use_nodes = True
        tree = mat.node_tree
        tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value = 1.0
        attr = tree.nodes.new("ShaderNodeVertexColor")
        attr.layer_name = layer.name
        tree.links.new(
            attr.outputs["Color"],
            tree.nodes.get("Principled BSDF").inputs["Base Color"],
        )
        fabric(mesh, tree, attr, self, role)
        mesh.materials.append(mat)
        o = bpy.data.objects.new("Costume_" + role, mesh)
        bpy.context.collection.objects.link(o)
        o.parent = rig
        if self.bind:
            # Persist authoring labels before blending calf and hip weights.
            o["kit_parts"] = ["head", "hand", "foot", "pelvis", "chest"]
            o["kit_faces"] = [list(o["kit_parts"]).index(self.bind[p.vertices[0]].split(".")[0])
                              for p in mesh.polygons]
        for bone in sorted(set(self.bind)):
            assert rig.data.bones.get(bone)
            o.vertex_groups.new(name=bone).add(
                [i for i, b in enumerate(self.bind) if b == bone], 1.0, "REPLACE"
            )
        o.modifiers.new("Bind", "ARMATURE").object = rig


def dye(role, config, face):
    m = face.data
    layer = m.color_attributes["Pigment"]
    groups = surface_groups(m)
    pos = np.array([v.co[:] for v in m.vertices]) * 1000
    old = role in ("elder", "physician")
    girl = config["source"] == "paper-artisan"
    for p in m.polygons:
        for i in p.loop_indices:
            index = m.loops[i].vertex_index
            x, y, z = pos[index]
            c = np.array(layer.data[i].color[:3])
            if p.material_index == 1:
                # Leave hands, collar and hair in their original atlas space.
                if -60 < z < 298 and (abs(x) < 130 or z > 125):
                    c *= 1 + (np.array(config["coat"]) - 1) * np.clip(
                        (266 - z) / 35, 0, 1
                    ) * np.clip((z + 46) / 52, 0, 1)
                elif z <= -45 and girl:
                    c *= 1 + (
                        np.array([0.34, 0.45, 0.49] if old else [0.54, 0.81, 0.96]) - 1
                    ) * np.clip((-z - 45) / 65, 0, 1)
                elif z <= -45 and not girl:
                    c *= 1 + (
                        np.array(
                            [0.63, 0.6, 0.58]
                            if role != "trader"
                            else [0.94, 0.65, 0.38]
                        )
                        - 1
                    ) * np.clip((-z - 45) / 52, 0, 1)
                if old and z > 345:
                    c *= [2.3, 2.65, 2.95]
            elif p.material_index == 0:
                if (
                    old
                    and groups[index] in (1, 2)
                    and c[0] < 0.20
                    and (z > 408 or (role == "physician" and z < 371 and y < -49))
                ):
                    c = np.array([0.42, 0.38, 0.33])
                if old and groups[index] == 1 and c[0] > 0.24 and y < -39 and z < 425:
                    # Angular lower eyelid washes and a pair of short cheek creases.
                    u = abs(x - (7 if girl else 0))
                    h = 397 if girl else 398
                    w = np.exp(
                        -(((z - h + 7 + 0.14 * (u - 18)) / 2.2) ** 2)
                        - ((u - 19) / 12) ** 2
                    )
                    crease = np.exp(
                        -(((u - 9 - (h - 18 - z) * 0.42) / 2.5) ** 2)
                        - ((z - h + 26) / 11) ** 2
                    )
                    c *= 1 - 0.21 * w - 0.21 * crease
                if role == "butcher" and groups[index] == 1:
                    c *= [1.0, 0.88, 0.83]
                if role == "embroiderer" and groups[index] == 1 and y < -45:
                    blush = np.exp(
                        -(((abs(x - 7) - 22) / 10) ** 2) - ((z - 387) / 6) ** 2
                    )
                    c *= [1, 0.99 - 0.125 * blush, 1 - 0.08 * blush]
            layer.data[i].color = (*c, 1.0)
    if old:
        for obj in bpy.context.scene.objects:
            if obj.type == "MESH" and obj != face:
                for mat in obj.data.materials:
                    if mat and mat.use_nodes:
                        shader = mat.node_tree.nodes.get("Principled BSDF")
                        if shader:
                            shader.inputs["Base Color"].default_value = (
                                0.21,
                                0.205,
                                0.19,
                                1,
                            )


def dress(role, config, face, rig):
    dye(role, config, face)
    if role in ("scholar", "elder"):
        # Tuck the crown under the headwear, including secondary locks.
        # Apply the same displacement to every shape to keep the original deltas.
        for ob in bpy.context.scene.objects:
            if ob.type != "MESH" or ob.find_armature() != rig:
                continue
            m = ob.data
            mat = np.array(rig.matrix_world.inverted() @ ob.matrix_world)
            coords = np.empty((len(m.vertices), 3), "f")
            m.vertices.foreach_get("co", coords.ravel())
            points = coords @ mat[:3, :3].T + mat[:3, 3]
            h = np.clip((points[:, 2] - 0.411) / 0.018, 0, 1)
            delta = np.zeros_like(points)
            delta[:, :2] = -points[:, :2] * (0.27 * h * h * (3 - 2 * h))[:, None]
            offset = delta @ np.linalg.inv(mat[:3, :3]).T
            if m.shape_keys:
                for key in m.shape_keys.key_blocks:
                    key.data.foreach_get("co", coords.ravel())
                    key.data.foreach_set("co", (coords + offset).astype("f").ravel())
            m.vertices.foreach_get("co", coords.ravel())
            m.vertices.foreach_set("co", (coords + offset).astype("f").ravel())
            m.update()
    k = Kit()
    if role in ("scholar", "butcher"):
        for sign, suffix in ((1, "L"), (-1, "R")):
            k.bone = "foot." + suffix
            k.band([(-499, 44, 91), (-488, 46, 92)], "624734", sign * 77, -11)
            k.band(
                [(-489, 46, 92), (-467, 46, 91), (-448, 39, 55)],
                "353334",
                sign * 77,
                -10,
            )
            k.band(
                [(-451, 38, 55), (-425, 38, 45), (-347, 44, 51)],
                "565052",
                sign * 77,
                10,
            )
        k.bone = "head"

    if role == "scholar":
        k.bone = "head"
        k.band(
            [(430, 76, 80), (452, 77, 80), (486, 62, 73), (504, 57, 65)], "293845", y=6
        )
        k.band([(432, 81, 84), (440, 81, 84)], "475566", y=6)
        k.bead((0, -79, 437), 6, JADE)
        k.rod((-65, 3, 464), (65, 3, 464), 3, GOLD)
        for x in [-32, 32]:
            k.rod((x, -71, 447), (x * 0.76, -57, 498), 1.7, "79898b")
        k.bone = "pelvis"
        k.band(
            [
                (-414, 158, 117),
                (-395, 156, 115),
                (-300, 148, 108),
                (-198, 141, 96),
                (-89, 132, 90),
                (-36, 120, 88),
                (28, 110, 83),
                (66, 98, 76),
                (99, 75, 55),
            ],
            "456a78",
            y=5,
            n=20,
            closed=False,
        )
        k.bone = "hand.R"
        k.box((-188, -49, -69), (75, 23, 107), "334561")
        k.box((-188, -49, -69), (70, 26, 101), PAPER)
        k.box((-188, -63, -69), (76, 4, 107), "344667")
        k.box((-170, -66, -43), (12, 2, 42), PAPER)
        for z in range(-109, -29, 18):
            k.box((-218, -66, z), (12, 3, 3), PAPER)
    elif role == "physician":
        k.bone = "chest"
        k.box((-82, 96, 161), (136, 92, 156), WOOD)
        k.box((-82, 96, 231), (145, 102, 22), "874d2e")
        for z in (92, 216):
            k.box((-82, 96, z), (141, 96, 10), INK)
        for x in (-140, -28):
            k.box((x, 96, 160), (8, 98, 154), GOLD)
        k.bone = "pelvis"
        k.band(
            [
                (-52, 7, 7),
                (-43, 27, 27),
                (-20, 32, 31),
                (9, 15, 15),
                (30, 21, 21),
                (52, 7, 7),
                (63, 6, 6),
            ],
            "c78c43",
            102,
            -65,
        )
        k.rod((100, -65, 63), (69, -40, 99), 4, RED)
        k.rod((102, -65, 57), (102, -65, 65), 8, INK)
        k.bone = "head"
        k.band(
            [(286, 3, 3), (308, 12, 8), (329, 16, 9), (347, 11, 6)], "96816d", 0, -67, 8
        )
        for x, end in [(-10, 296), (0, 284), (9, 300)]:
            k.band(
                [(end, 1, 1), (314, 4, 3), (333, 4, 3), (344, 2, 2)],
                "b6a691",
                x,
                -73 + abs(x) * 0.22,
                5,
            )
        k.bead((0, -71, 430), 6, "6aab96")
        k.band([(425, 56, 63), (435, 56, 63)], "46534e", y=-6)
        k.rod((-36, 18, 461), (38, 19, 461), 3, WOOD)
        k.bead((38, 19, 461), 5, JADE)
    elif role == "butcher":
        k.bone = "pelvis"
        # The apron turns round the hips and falls free below the tunic.
        levels = [
            (-238, 95, -86),
            (-211, 97, -86),
            (-175, 99, -85),
            (-133, 99, -84),
            (-80, 99, -82),
            (-35, 96, -78),
            (15, 93, -74),
            (55, 83, -68),
            (91, 71, -54),
            (110, 65, -42),
        ]
        k.solid(
            [
                [
                    (w * q, y + q * q * (12 if 15 <= z < 110 else 25) + back, z)
                    for back, order in [(0, range(-4, 5)), (3, range(4, -5, -1))]
                    for i in order
                    for q in [i / 4]
                ]
                for z, w, y in levels
            ],
            "83503a",
        )
        k.bone = "head"
        k.bead((78, 2, 433), 15, "973429")
        k.rod((78, 2, 430), (84, 27, 393), 7, "88322c")
        k.bone = "hand.L"
        k.rod((190, -27, 15), (194, -32, -146), 8, WOOD)
        k.box((226, -32, -99), (69, 9, 103), "64656a")
        k.box((260, -32, -99), (7, 10, 104), "b3b2a6")
        k.bone = "head"
        k.band([(420, 83, 78), (438, 84, 82), (448, 76, 77)], "80332b", y=2)
        k.bead((73, -17, 436), 13, RED)
    elif role == "elder":
        k.bone = "head"
        k.band(
            [(426, 67, 74), (441, 72, 79), (466, 64, 79), (490, 47, 69), (501, 22, 41)],
            "636260",
            y=6,
        )
        k.band([(424, 70, 79), (437, 74, 83)], "87816c", y=6)
        k.bead((-55, -43, 437), 11, "999582")
        k.bone = "hand.R"
        k.rod((-213, -28, -497), (-199, -36, 38), 7, WOOD)
        k.rod((-199, -36, 38), (-173, -37, 43), 9, WOOD)
        k.bead((-199, -36, 38), 11, "986337")
    elif role == "trader":
        k.bone = "head"
        k.band(
            [(422, 61, 68), (444, 63, 69), (478, 54, 57), (497, 37, 39), (505, 16, 18)],
            "492e30",
        )
        k.band([(422, 63, 69), (438, 65, 71)], "2b2526")
        k.bead((0, -71, 431), 6, GOLD)
        k.bead((0, 0, 510), 10, "993a30")
        k.bone = "hand.R"
        k.rod((-209, -52, -12), (-193, -29, 8), 5, WOOD)
        k.rod((-193, -29, 8), (-166, -52, -12), 5, WOOD)
        for z in (-12, -108):
            k.box((-177, -53, z), (128, 13, 10), WOOD)
        for x in (-236, -118):
            k.box((x, -53, -60), (10, 13, 100), WOOD)
        k.box((-177, -54, -45), (121, 13, 6), WOOD)
        for x in range(-225, -120, 16):
            k.rod((x, -54, -104), (x, -54, -16), 2, GOLD)
            for z in (-28, -57, -69, -81, -93):
                k.bead((x, -55, z), 6, INK)
    else:
        k.bone = "head"
        for i in range(6):
            a = pi * i / 3
            k.bead(
                (54 + 12 * cos(a), -43, 442 + 12 * sin(a)),
                10,
                "bc4942" if i % 2 else "d26858",
            )
        k.bead((54, -53, 442), 7, GOLD)
        for j in range(3):
            x = 62 + 5 * j
            k.rod((x, -32, 433), (x, -31, 385 + 10 * j), 1.3, GOLD)
            k.bead((x, -31, 385 + 10 * j), 4, JADE)
        k.bone = "hand.L"
        for i in range(18):
            a = i * pi / 9
            b = (i + 1) * pi / 9
            k.rod(
                (190 + 62 * cos(a), -38, -55 + 62 * sin(a)),
                (190 + 62 * cos(b), -38, -55 + 62 * sin(b)),
                4,
                GOLD,
            )
        k.rod((146, -37, -12), (232, -39, -97), 2, PAPER)
        k.rod((211, -38, 5), (229, -41, -66), 2, RED)
    # Bring the grip edge to the crook between the palm and curled fingers.
    shift = {
        "scholar": (8, 17, 4),
        "butcher": (-10, 15, 0),
        "trader": (9, 8, -14),
        "elder": (10, 11, 0),
        "embroiderer": (-11, 17, -4),
    }.get(role, (0, 0, 0))
    for i, bone in enumerate(k.bind):
        if bone.startswith("hand."):
            k.points[i] = tuple(np.array(k.points[i]) + shift)
    k.finish(rig, role)
    tailor(face, role)
    tuck_legacy_trim(face, role)


def tuck_legacy_trim(face, role):
    """Flatten the inherited knots and hip pouch under the new sash in all keys."""
    if role not in ("scholar", "butcher", "physician", "trader"):
        return
    mesh = face.data
    xyz = np.array([v.co[:] for v in mesh.vertices]) * 1000
    x, y, z = xyz.T
    broad = role in ("physician", "trader")
    # Depth of the coat surface sampled down the centre, with falloff at the hip.
    if broad:
        centre = np.interp(
            z, [-100, -50, 0, 50, 90, 125, 162], [68, 65, 62, 57, 56, 59, 60]
        )
        lateral = np.clip((92 - np.abs(x)) / 15, 0, 1)
    else:
        centre = np.interp(
            z, [-100, -40, 0, 45, 95, 135, 170], [40, 42, 53, 49, 44, 49, 62]
        )
        lateral = np.clip((94 - np.abs(x)) / 14, 0, 1)
    limit = centre - (0.002 if broad else 0.0026) * x**2
    fade = lateral * np.clip((z + 100) / 32, 0, 1) * np.clip((175 - z) / 30, 0, 1)
    delta = (np.maximum(0, -y - limit - 2) * fade * 0.94 / 1000).astype("f")
    dx = np.zeros_like(delta)
    if role == "scholar":
        # Pack the old flared tunic and breeches inside the robe. Leave the
        # hands, ankle and the upper edge sewn into the belt untouched.
        under = (
            np.clip((78 - z) / 60, 0, 1)
            * np.clip((z + 381) / 55, 0, 1)
            * np.clip((154 - abs(x)) / 15, 0, 1)
        )
        dx -= 0.135 * x * under / 1000
        delta -= 0.23 * (y - 8) * under / 1000
    for data in [mesh.vertices] + [key.data for key in mesh.shape_keys.key_blocks]:
        buf = np.empty((len(data), 3), "f")
        data.foreach_get("co", buf.ravel())
        buf[:, 0] += dx
        buf[:, 1] += delta
        data.foreach_set("co", buf.ravel())
    mesh.update()
