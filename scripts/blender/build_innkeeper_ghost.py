"""Build the guardian innkeeper as an editable, low-poly neutral-pose asset."""

import argparse
import hashlib
import json
import math
from pathlib import Path
import sys

import bmesh
import bpy
from mathutils import Vector

PROJECT = Path(__file__).resolve().parents[2]
SKILL = PROJECT / ".agents/skills/blender-python-modeling"
DEFAULT_REFERENCES = PROJECT / "art/characters/innkeeper_ghost/model_v01"
parser = argparse.ArgumentParser()
parser.add_argument("output", type=Path)
parser.add_argument("--references", type=Path, default=DEFAULT_REFERENCES)
parser.add_argument("--previews", type=Path)
parser.add_argument("--body-only", action="store_true")
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
args.output.mkdir(parents=True, exist_ok=True)
if args.previews:
    args.previews.mkdir(parents=True, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"


def layer(name, parent=scene.collection):
    collection = bpy.data.collections.new(name)
    parent.children.link(collection)
    return collection


character = layer("CHARACTER | editable A pose")
props = layer("PROPS | ledger and empty hook")
references = layer("REFERENCES | reviewed design views")
donor_layer = layer("SOURCE | fitted full body before decimation")
archive = layer("SOURCE | unmodified reference body")
studio = layer("STUDIO")


def srgb(hexadecimal):
    def channel(i):
        value = int(hexadecimal[i : i + 2], 16) / 255
        return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4

    return tuple(channel(i) for i in (0, 2, 4))


def material(name, color, roughness=0.84, metal=0, glow=0, opacity=1):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*srgb(color), opacity)
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metal
    shader.inputs["Emission Color"].default_value = mat.diffuse_color
    shader.inputs["Emission Strength"].default_value = glow
    shader.inputs["Alpha"].default_value = opacity
    if opacity < 1:
        mat.surface_render_method = "BLENDED"
    return mat


skin = [
    material("Aged skin " + str(i), c)
    for i, c in enumerate(("92846c", "9d8c73", "8a7b66", "807360", "a6977d"))
]
robe = [
    material("Tea-brown cloth " + str(i), c, roughness=0.97)
    for i, c in enumerate(("563126", "5d3528", "4e2d23", "472a21", "5f3629"))
]
upper_robe = [
    material("Dark wrapped upper cloth " + str(i), c, roughness=0.98)
    for i, c in enumerate(("4b2b22", "522f24", "44271f", "41251d", "533024"))
]
damp = [
    material("Damp hem " + str(i), c, roughness=0.94)
    for i, c in enumerate(("3f2d28", "49342d", "4c3630", "362821"))
]
for cloth in robe + upper_robe + damp:
    cloth.node_tree.nodes["Principled BSDF"].inputs[
        "Specular IOR Level"
    ].default_value = 0.10

sash = [
    material("Flax " + str(i), c)
    for i, c in enumerate(("967350", "9f7d59", "825f43", "a68360"))
]
hair = [
    material("Hair facet " + str(i), c, roughness=0.98)
    for i, c in enumerate(("2d2521", "322922", "372c24", "2c241f"))
]
gray = [
    material("Beard facet " + str(i), c)
    for i, c in enumerate(("7f807d", "a09a91", "656465"))
]
ribbon = [
    material("Russet tie " + str(i), c)
    for i, c in enumerate(("894b36", "a36244", "764331"))
]
shoes = [
    material("Charcoal shoe " + str(i), c)
    for i, c in enumerate(("544b49", "615653", "464148", "6c6056"))
]
shoe_sole = material("Dark cloth sole with worn edge", "78634f", roughness=0.98)
rope = material("Waxed cord", "46332e")
brass = material("Weathered yellow bronze", "9c713e", 0.48, 0.74)
pages = material("Old paper edge", "bb9e72")
cover = material("Ledger dark leather", "60362c")
stitch = material("Book linen stitching", "b59b73")
socket = material("Eye socket", "53463b")
eye = material("Dull black-brown eye", "292428", 0.26)
glint = material("Cold eye", "689ec4", 0.43, 0, 0.22)


def mesh(name, vertices, faces, mats, collection=character, style=None, recalc=False):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    for mat in mats:
        data.materials.append(mat)
    if recalc:
        editable = bmesh.new()
        editable.from_mesh(data)
        bmesh.ops.recalc_face_normals(editable, faces=editable.faces[:])
        editable.to_mesh(data)
        editable.free()
    for p in data.polygons:
        if style:
            p.material_index = style(p.index, p.center)
        elif len(mats) > 1:
            p.material_index = (p.index * 37 + (p.index // 4) * 11) % len(mats)
    data.update()
    if data.validate():
        raise RuntimeError(f"Invalid geometry: {name}")
    obj = bpy.data.objects.new(name, data)
    collection.objects.link(obj)
    return obj


def rings(name, rows, mats, collection=character, caps=True, stagger=True, style=None):
    count = len(rows[0])
    assert all(len(row) == count for row in rows)
    faces = []
    for j in range(len(rows) - 1):
        for i in range(count):
            n = (i + 1) % count
            a, b, c, d = (
                j * count + i,
                j * count + n,
                (j + 1) * count + n,
                (j + 1) * count + i,
            )
            faces.extend(
                ((a, b, d), (b, c, d))
                if stagger and (i + j) % 2
                else ((a, b, c), (a, c, d))
            )
    if caps:
        faces.append(tuple(reversed(range(count))))
        if caps != "bottom":
            faces.append(tuple(range((len(rows) - 1) * count, len(rows) * count)))
    return mesh(
        name,
        [v for row in rows for v in row],
        faces,
        mats,
        collection,
        style,
        recalc=caps,
    )


def ell(z, rx, ry, x=0, y=0, n=12):
    return [
        (x + rx * math.cos(i * math.tau / n), y + ry * math.sin(i * math.tau / n), z)
        for i in range(n)
    ]


def ico(name, pos, size, mats, collection=character, subdivisions=2):
    bpy.ops.mesh.primitive_ico_sphere_add(
        subdivisions=subdivisions, radius=1, location=pos
    )
    ob = bpy.context.object
    ob.name = name
    for current in list(ob.users_collection):
        current.objects.unlink(ob)
    collection.objects.link(ob)
    for v in ob.data.vertices:
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z *= size[2]
    for mat in mats:
        ob.data.materials.append(mat)
    if len(mats) > 1:
        for p in ob.data.polygons:
            p.material_index = (p.index // 3 + p.index) % len(mats)
    return ob


def strip(name, samples, mats, collection=character, thickness=0.006, yaw=0):
    # Front-facing cloth strip with visible edge thickness.
    vertices = []
    wx, wy = math.cos(yaw), math.sin(yaw)
    for x, y, z, w in samples:
        dx, dy = wx * w * 0.5, wy * w * 0.5
        vertices.extend(
            [
                (x - dx, y - dy, z),
                (x + dx, y + dy, z),
                (x - dx - wy * thickness, y - dy + wx * thickness, z),
                (x + dx - wy * thickness, y + dy + wx * thickness, z),
            ]
        )
    faces = []
    for i in range(0, len(vertices) - 4, 4):
        faces.extend(
            (
                (i, i + 1, i + 5),
                (i, i + 5, i + 4),
                (i + 2, i + 6, i + 7, i + 3),
                (i, i + 4, i + 6, i + 2),
                (i + 1, i + 3, i + 7, i + 5),
            )
        )
    faces.extend(
        (
            (0, 2, 3, 1),
            (
                len(vertices) - 4,
                len(vertices) - 3,
                len(vertices) - 1,
                len(vertices) - 2,
            ),
        )
    )
    return mesh(name, vertices, faces, mats, collection, recalc=True)


def tube(name, points, radius, mats, collection=character, sides=6):
    rows = []
    points = [Vector(p) for p in points]
    if not isinstance(radius, (tuple, list)):
        radius = [radius] * len(points)
    for i, p in enumerate(points):
        tangent = (
            points[min(i + 1, len(points) - 1)] - points[max(0, i - 1)]
        ).normalized()
        broad = tangent.cross(Vector((0, 1, 0)))
        if broad.length < 0.0001:
            broad = tangent.cross(Vector((1, 0, 0)))
        broad.normalize()
        depth = tangent.cross(broad).normalized()
        rows.append(
            [
                p
                + radius[i]
                * (
                    broad * math.cos(j * math.tau / sides)
                    + depth * math.sin(j * math.tau / sides)
                )
                for j in range(sides)
            ]
        )
    return rings(name, rows, mats, collection)


def box(name, center, dimensions, mats, collection=props):
    x, y, z = center
    a, b, c = [s * 0.5 for s in dimensions]
    return mesh(
        name,
        [
            (x + dx * a, y + dy * b, z + dz * c)
            for dz in (-1, 1)
            for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1))
        ],
        (
            (3, 2, 1, 0),
            (4, 5, 6, 7),
            (0, 1, 5, 4),
            (1, 2, 6, 5),
            (2, 3, 7, 6),
            (3, 0, 4, 7),
        ),
        mats,
        collection,
    )


# Image profiles are calibrated from the foot baseline and topknot in the approved views.
pose_views = (
    ("a-front", 25, 1356, 0.500, 0),
    ("a-side", 27, 1350, 0.489, math.pi / 2),
    ("a-back", 20, 1355, 0.500, math.pi),
    ("t-front", 24, 1053, 0.500, 0),
    ("t-back", 26, 1041, 0.500, math.pi),
)
manifest = {}
for pose, top, bottom, cx, yaw in pose_views:
    path = args.references / f"innkeeper-{pose}.png"
    pic = bpy.data.images.load(str(path), check_existing=True)
    pic.pack()
    width, height = pic.size
    ref = bpy.data.objects.new(f"Ref {pose}", None)
    ref.empty_display_type = "IMAGE"
    ref.data = pic
    ref.empty_display_size = 1.78 * max(width, height) / (bottom - top)
    ref.empty_image_offset = (-cx, -(height - bottom) / height)
    ref.rotation_euler = (math.pi / 2, 0, yaw)
    ref.location = {
        "a-front": (0, 0.26, 0),
        "a-side": (-0.49, 0, 0),
        "a-back": (0, -0.29, 0),
        "t-front": (2.6, 0.26, 0),
        "t-back": (2.6, -0.29, 0),
    }[pose]
    ref.color[3] = 0.32
    ref.empty_image_depth = "BACK"
    ref.show_empty_image_orthographic = True
    ref.show_empty_image_perspective = False
    ref.hide_select = True
    references.objects.link(ref)
    manifest[pose] = {
        "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "size": list(pic.size),
        "head_top_px": top,
        "sole_px": bottom,
        "world_height_m": 1.78,
    }
references.hide_render = True
references.hide_viewport = True
scene["Construction reference calibration"] = json.dumps(manifest)

# The selected collection is appended intact and kept as the source snapshot.
BODY_COLLECTION = "Body Male - Realistic"
library = SKILL / "assets/characters/Human-Base-Bodies.blend"
with bpy.data.libraries.load(str(library), link=False) as (_, destination):
    destination.collections = [BODY_COLLECTION]
base_group = destination.collections[0]
original = next(o for o in base_group.objects if o.type == "MESH" and o.parent is None)
generated_objects = list(base_group.objects)
for obj in generated_objects:
    archive.objects.link(obj)
bpy.data.collections.remove(base_group)
original.location = (0, 0, 0)
original.name = "Reference | Body Male - Realistic"
body = original.copy()
body.data = original.data.copy()
body.name = "Fitted source | full body"
donor_layer.objects.link(body)
archive.hide_viewport = archive.hide_render = True
donor_layer.hide_viewport = donor_layer.hide_render = True


def influence(x, z, cx, cz, wx, wz):
    return math.exp(-(((x - cx) / wx) ** 2) - ((z - cz) / wz) ** 2)


def smoothstep(start, end, value):
    t = max(0.0, min(1.0, (value - start) / (end - start)))
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def fit_body(v):
    x, y, z = v
    width = abs(x)
    side = 1 if x >= 0 else -1
    if z <= 1.42:
        # Keep the joints at their original connected topology while reducing
        # the donor's chest and drawing both feet inward from its wide stance.
        leg = 1 - smoothstep(0.40, 0.82, z)
        foot = 1 - smoothstep(0.07, 0.19, z)
        fitted_width = width * lerp(0.82, 0.98, smoothstep(1.28, 1.44, z))
        fitted_width -= leg * (0.018 + 0.025 * foot)
        # Blend the ankle-spacing compromise into the old stance above the calf.
        fitted_width += (
            0.012 * smoothstep(0.013, 0.115, z) * (1 - smoothstep(0.16, 0.38, z))
        )
        fitted_width = max(0, fitted_width)
        fitted_y = y * lerp(0.82, 0.94, foot) - leg * (0.027 + 0.018 * foot)
        fitted_z = max(0, z - 0.002 - 0.003 * foot)
        # Blend across the actual shoulder insertion, then reposition each
        # complete arm with a progressively narrower sleeve support profile.
        arm = smoothstep(0.163, 0.235, width) * smoothstep(0.60, 0.70, z)
        arm *= 1 - smoothstep(1.37, 1.42, z)
        if arm > 0:
            wrist = 1 - smoothstep(0.875, 1.37, z)
            reach = smoothstep(0.75, 0.875, z)
            arm_x = width + wrist * (0.052 - 0.025 * (1 - reach)) - 0.016
            hand = 1 - smoothstep(0.853, 0.913, z)
            arm_x += 0.042 * hand
            arm_y = (
                lerp(y, -0.088 + (y + 0.088) * 0.72, hand)
                + 0.056 * wrist
                + 0.019 * hand
            )
            arm_z = z + wrist * (0.025 + 0.022 * (1 - reach)) - 0.026 * hand
            fitted_width = lerp(fitted_width, arm_x, arm)
            fitted_y = lerp(fitted_y, arm_y, arm)
            fitted_z = lerp(fitted_z, arm_z, arm)
        x, y, z_out = side * fitted_width, fitted_y, fitted_z
    else:
        z_out = z
    # Blend the face sculpt into the fitted neck above the collar.
    if z > 1.36:
        blend = smoothstep(1.36, 1.425, z)
        original_x, original_y, original_z = v
        f = max(0, min(1, (-original_y - 0.048) / 0.08))
        orbit = influence(abs(original_x), z, 0.035, 1.574, 0.023, 0.024)
        cheeks = influence(abs(original_x), z, 0.056, 1.534, 0.023, 0.050)
        jaw = influence(abs(original_x), z, 0.042, 1.481, 0.031, 0.029)
        head_x = original_x * (0.94 - 0.24 * jaw + 0.042 * cheeks) * 1.04
        nose = influence(head_x, z, 0, 1.534, 0.013, 0.034)
        head_y = original_y + f * (
            0.020 + 0.024 * orbit - 0.006 * cheeks + 0.009 * jaw - 0.009 * nose
        )
        head_y += f * 0.021 * math.exp(-(((z - 1.489) / 0.034) ** 2))
        lower_cheek = influence(abs(original_x), z, 0.050, 1.508, 0.025, 0.021)
        head_y += 0.010 * f * lower_cheek
        head_x *= 1 - 0.044 * lower_cheek
        posterior_neck = max(0, min(1, (original_y + 0.018) / 0.075))
        head_y += posterior_neck * 0.038 * math.exp(-(((z - 1.468) / 0.058) ** 2))
        x = lerp(x, head_x, blend)
        y = lerp(y, head_y, blend)
        z_out = lerp(z_out, 1.36 + (original_z - 1.36) * 1.018, blend)
    return Vector((x, y, z_out + 0.002))


def topology(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    seen = set()
    components = []
    for root in bm.verts:
        if root in seen:
            continue
        pending = [root]
        seen.add(root)
        count = 0
        while pending:
            current = pending.pop()
            count += 1
            for edge in current.link_edges:
                other = edge.other_vert(current)
                if other not in seen:
                    pending.append(other)
                    seen.add(other)
        components.append(count)
    boundaries = sum(edge.is_boundary for edge in bm.edges)
    bm.free()
    return {
        "component_vertices": sorted(components, reverse=True),
        "boundary_edges": boundaries,
    }


for v in body.data.vertices:
    v.co = fit_body(v.co)
body.data.update()
surface = body.copy()
surface.data = body.data.copy()
surface.name = "Innkeeper | continuous full body"
character.objects.link(surface)
surface["body_source"] = f"{library.name} / {BODY_COLLECTION} (CC0)"
surface["derived_from"] = body.name
surface["full_body_chain"] = (
    "Head, neck, torso, pelvis, shoulders, elbows, wrists, hands, hips, knees, ankles, feet"
)
surface.data.materials.clear()
for m in skin + [socket, shoes[0]]:
    surface.data.materials.append(m)

bpy.context.view_layer.objects.active = surface
surface.select_set(True)
reduce = surface.modifiers.new("Low-poly whole body", "DECIMATE")
reduce.ratio = 0.38
bpy.ops.object.modifier_apply(modifier=reduce.name)
surface.data.update()
for p in surface.data.polygons:
    x, y, z = p.center
    orbit = influence(abs(x), z, 0.035, 1.58, 0.025, 0.023)
    if y < -0.090 and orbit > 0.71:
        p.material_index = len(skin)
    elif z < 0.70 or (0.70 <= z < 1.07 and abs(x) < 0.22):
        # Neutral dark underlayer on the same continuous anatomy.
        p.material_index = len(skin) + 1
    else:
        p.material_index = (0, 0, 0, 1, 2, 0, 3, 1, 2, 4)[
            (p.index * 23 + p.index // 13) % 10
        ]
    p.use_smooth = False
surface.select_set(False)

body_audit = {
    "library_sha256": hashlib.sha256(library.read_bytes()).hexdigest(),
    "collection": BODY_COLLECTION,
    "reference_object": original.name,
    "fitted_object": body.name,
    "production_object": surface.name,
    "original": topology(original),
    "fitted": topology(body),
    "production": topology(surface),
}
assert body_audit["original"] == body_audit["fitted"]
assert len(body_audit["production"]["component_vertices"]) == len(
    body_audit["fitted"]["component_vertices"]
)
(args.output / "body-lineage.json").write_text(json.dumps(body_audit, indent=2) + "\n")
if args.body_only:
    bpy.ops.wm.save_as_mainfile(
        filepath=str(args.output / "innkeeper-body-blockout.blend")
    )
    sys.exit(0)

for sign, suffix in ((-1, "R"), (1, "L")):
    x = sign * 0.034
    ico(f"Dark inset eye.{suffix}", (x, -0.111, 1.579), (0.014, 0.008, 0.0057), [eye])
    if sign > 0:
        ico(
            "Blue reflection.L",
            (x + 0.001, -0.120, 1.580),
            (0.005, 0.0033, 0.0040),
            [glint],
            subdivisions=1,
        )
    else:
        ico(
            "Dull pupil.R",
            (x, -0.118, 1.578),
            (0.0045, 0.002, 0.0035),
            [hair[0]],
            subdivisions=1,
        )
    tube(
        f"Raised brow.{suffix}",
        [
            (sign * 0.012, -0.123, 1.595),
            (sign * 0.034, -0.120, 1.607),
            (sign * 0.052, -0.113, 1.601),
            (sign * 0.065, -0.100, 1.591),
        ],
        [0.004, 0.0064, 0.0045, 0.0020],
        hair[:3],
    )
    tube(
        f"Moustache.{suffix}",
        [
            (sign * 0.002, -0.131, 1.531),
            (sign * 0.016, -0.127, 1.526),
            (sign * 0.028, -0.117, 1.519),
            (sign * 0.031, -0.105, 1.509),
        ],
        [0.0032, 0.0057, 0.004, 0.0011],
        gray,
        sides=5,
    )
    tube(
        f"Short grey sideburn.{suffix}",
        [
            (sign * 0.078, -0.050, 1.613),
            (sign * 0.082, -0.059, 1.578),
            (sign * 0.077, -0.073, 1.551),
        ],
        [0.008, 0.006, 0.0013],
        hair,
    )
rings(
    "Small pointed beard core",
    [
        ell(1.422, 0.001, 0.001, y=-0.104, n=8),
        ell(1.445, 0.009, 0.006, y=-0.106, n=8),
        ell(1.463, 0.017, 0.009, y=-0.102, n=8),
        ell(1.484, 0.022, 0.012, y=-0.101, n=8),
        ell(1.495, 0.018, 0.009, y=-0.101, n=8),
    ],
    gray,
)

# The fixed side comparison places the tied knot behind the crown.
hair_rows = []
for row in range(5):
    points = []
    for i in range(20):
        a = i * math.tau / 20
        front = max(0, -math.sin(a))
        rear = max(0, math.sin(a))
        sideburn_drop = 0.012 * max(0, 1 - abs(front - 0.48) / 0.23)
        base = 1.585 + 0.067 * front**1.35 - 0.069 * rear**1.9
        base -= sideburn_drop + 0.026 * front**15
        if row == 0:
            base += (0.009, -0.010, 0.006, -0.005)[i % 4] * rear
        height = (
            base,
            1.637 + 0.017 * front,
            1.694 + 0.022 * front + 0.008 * rear,
            1.716 + 0.025 * front + 0.003 * rear,
            1.735,
        )[row]
        rad_x = (0.091, 0.093, 0.078, 0.041, 0.020)[row]
        rad_y = (0.099, 0.110, 0.101, 0.065, 0.039)[row]
        cy = (-0.012, -0.014, -0.020, 0.010, 0.044)[row]
        nape_tuck = (0.026, 0.010, 0, 0, 0)[row] * rear**2
        points.append(
            (rad_x * math.cos(a), cy + rad_y * math.sin(a) - nape_tuck, height)
        )
    hair_rows.append(points)


def hair_flow(index, _):
    # Follow the sector from the nape into the knot across the ring transitions.
    return (0, 1, 1, 0, 2, 1, 3, 0, 0, 1)[index // 2 % 10]


hair_cap = rings(
    "Hair cap | swept into the knot", hair_rows, hair, caps=True, style=hair_flow
)
for polygon in hair_cap.data.polygons:
    polygon.use_smooth = True
for material_slot in hair:
    material_slot.node_tree.nodes["Principled BSDF"].inputs[
        "Specular IOR Level"
    ].default_value = 0.20

ico("Faceted topknot", (0, 0.099, 1.748), (0.052, 0.044, 0.036), hair)
rings(
    "Copper-russet hair tie",
    [ell(1.711, 0.037, 0.036, y=0.092), ell(1.731, 0.041, 0.038, y=0.100)],
    ribbon,
)
strip(
    "Hair tie tail 1",
    [
        (-0.010, 0.117, 1.722, 0.025),
        (-0.062, 0.134, 1.700, 0.028),
        (-0.114, 0.181, 1.646, 0.024),
        (-0.151, 0.199, 1.599, 0.004),
    ],
    ribbon,
    thickness=0.004,
    yaw=0.67,
)
strip(
    "Hair tie tail 2",
    [
        (0.009, 0.121, 1.722, 0.024),
        (0.005, 0.135, 1.674, 0.026),
        (-0.015, 0.173, 1.623, 0.028),
        (-0.032, 0.206, 1.594, 0.003),
    ],
    ribbon,
    thickness=0.004,
    yaw=0.82,
)

# Clip the fitted skin at each garment station. The design radii are
# silhouette targets; the actual body stations drive clearance and centering.
fitted_edges = [
    tuple(body.data.vertices[index].co.copy() for index in edge.vertices)
    for edge in body.data.edges
]


def section(center, normal, accepts):
    points = []
    for start, end in fitted_edges:
        a = (start - center).dot(normal)
        b = (end - center).dot(normal)
        if (a <= 0 < b) or (b <= 0 < a):
            point = start.lerp(end, -a / (b - a))
            if accepts(point):
                points.append(point)
    return points


def horizontal(z, accepts):
    return section(Vector((0, 0, z)), Vector((0, 0, 1)), accepts)


def ring_fit(points, center, u, v, width, depth, clearance=0.008, facets=12, phase=0):
    if not points:
        raise ValueError(f"No skin section at garment station {tuple(center)}")
    # circumscribe the cross-section with a faceted ring, leaving clearance
    margin = 1 / math.cos(math.pi / facets)
    scale = max(
        1.0,
        max(
            math.hypot((p - center).dot(u) / width, (p - center).dot(v) / depth)
            for p in points
        )
        * margin,
    )
    return [
        center
        + u * ((width * scale + clearance) * math.cos(i * math.tau / facets + phase))
        + v * ((depth * scale + clearance) * math.sin(i * math.tau / facets + phase))
        for i in range(facets)
    ]


def centered_cut(points, z):
    return Vector(
        (
            (min(p.x for p in points) + max(p.x for p in points)) / 2,
            (min(p.y for p in points) + max(p.y for p in points)) / 2,
            z,
        )
    )


axis_x, axis_y = Vector((1, 0, 0)), Vector((0, 1, 0))
waist = horizontal(1.075, lambda p: abs(p.x) < 0.22)
pelvis = horizontal(0.825, lambda p: abs(p.x) < 0.23)
waist_x = max(abs(p.x) for p in waist)
waist_front = min(p.y for p in waist)
hip_x = max(abs(p.x) for p in pelvis)
hip_rear = max(p.y for p in pelvis)

# A crossed opening cut into the robe, traced from the front V and side nape.
# The two rows are corresponding edges (clockwise when seen from below).
neck_inside = [
    (0.061, 0.000, 1.482),
    (0.056, 0.033, 1.503),
    (0.041, 0.051, 1.507),
    (0.018, 0.061, 1.505),
    (-0.020, 0.061, 1.505),
    (-0.043, 0.051, 1.507),
    (-0.057, 0.034, 1.500),
    (-0.063, 0.000, 1.482),
    (-0.055, -0.041, 1.477),
    (-0.041, -0.066, 1.438),
    (-0.017, -0.073, 1.378),
    (-0.011, -0.073, 1.379),
    (0.032, -0.064, 1.426),
    (0.053, -0.032, 1.477),
]
neck_outside = [
    (0.078, 0.003, 1.458),
    (0.074, 0.045, 1.460),
    (0.057, 0.079, 1.461),
    (0.023, 0.071, 1.460),
    (-0.024, 0.071, 1.460),
    (-0.056, 0.079, 1.461),
    (-0.074, 0.047, 1.459),
    (-0.078, 0.002, 1.457),
    (-0.073, -0.060, 1.460),
    (-0.067, -0.061, 1.422),
    (-0.044, -0.083, 1.370),
    (0.032, -0.074, 1.367),
    (0.064, -0.044, 1.419),
    (0.078, -0.013, 1.454),
]
torso_rows = []
for z, rx, ry, cy, end_x in (
    (1.035, 0.125, 0.113, -0.012, 0.157),
    (1.095, 0.127, 0.117, -0.013, 0.155),
    (1.215, 0.145, 0.126, -0.005, 0.160),
    (1.327, 0.178, 0.117, 0.001, 0.181),
    (1.412, 0.156, 0.088, 0.003, 0.150),
):
    cut = horizontal(z, lambda p: abs(p.x) < end_x)
    points = ring_fit(cut, Vector((0, cy, z)), axis_x, axis_y, rx, ry, 0.003, 14)
    if z == 1.412:
        for i in (9, 10, 11, 12):
            points[i].z = min(points[i].z, neck_outside[i][2] - 0.024)
            points[i].y = min(points[i].y, neck_outside[i][1] - 0.005)
    if z >= 1.215:
        # Fit the upper chest to the actual body before projecting the trim.
        for point in points:
            if point.y >= -0.035 or abs(point.x) > 0.144:
                continue
            weight = 1 - smoothstep(0.087, 0.144, abs(point.x))
            lift = 0.013 + 0.021 * smoothstep(1.215, 1.327, point.z)
            shifted = point.y + lift * weight
            hit, body_point, _, _ = surface.ray_cast((point.x, -1, point.z), (0, 1, 0))
            point.y = min(shifted, body_point.y - 0.013) if hit else shifted
    if z >= 1.215:
        # The back facing lies on the back panel; the fuller shoulder
        # should occlude its outer edge from a strict profile.
        for point in points:
            if point.y > 0.06:
                cutoff = 0.096 + 0.027 * (1 - smoothstep(1.222, 1.40, z))
                shoulder = smoothstep(0.045, 0.11, abs(point.x))
                outward_fold = cutoff - 0.011 + 0.018 * shoulder
                fold_weight = smoothstep(1.223, 1.353, z) * smoothstep(
                    0.059, 0.078, point.y
                )
                shifted = lerp(min(point.y, cutoff), outward_fold, fold_weight)
                hit, skin_point, _, _ = surface.ray_cast(
                    (point.x, 1, point.z), (0, -1, 0)
                )
                point.y = max(shifted, skin_point.y + 0.010) if hit else shifted
    torso_rows.append(points)
torso_rows.append(neck_outside)
torso = rings("Wrapped upper robe", torso_rows, upper_robe, caps=False)


# A small fitted inner tunic connects the sleeve roots under the wrap.
# Offsetting the very same skin triangles gives the shoulder gusset clearance
# without changing the outer A-pose silhouette.
def below_neck_opening(point):
    # Follow the same V to leave the intended visible skin under the trim.
    limit = 1.361 + 1.25 * abs(point.x + 0.010)
    near_facing = smoothstep(0.012, 0.037, point.x) * (
        1 - smoothstep(0.053, 0.078, point.x)
    )
    limit -= 0.027 * near_facing
    return point.y >= -0.020 or abs(point.x) > 0.078 or point.z < limit


tunic_polygons = [
    poly
    for poly in surface.data.polygons
    if all(
        1.102 < surface.data.vertices[i].co.z < 1.427
        and abs(surface.data.vertices[i].co.x) < 0.252
        and below_neck_opening(surface.data.vertices[i].co)
        for i in poly.vertices
    )
]
tunic_indices = sorted({i for face in tunic_polygons for i in face.vertices})
source_to_tunic = {index: position for position, index in enumerate(tunic_indices)}
tunic = mesh(
    "Fitted inner tunic | underarm gussets",
    [
        surface.data.vertices[i].co + surface.data.vertices[i].normal * 0.007
        for i in tunic_indices
    ],
    [tuple(source_to_tunic[i] for i in face.vertices) for face in tunic_polygons],
    [robe[2], robe[3]],
)
tunic["fit_source"] = surface.name


collar_cloth = [
    material("Cross collar flax", "967858", roughness=0.98),
    material("Cross collar selvedge", "a07e5d", roughness=0.98),
]
for fabric in collar_cloth:
    fabric.node_tree.nodes["Principled BSDF"].inputs[
        "Specular IOR Level"
    ].default_value = 0.15


def cloth_depth(x, z, side):
    hit, point, _, _ = torso.ray_cast((x, side, z), (0, -side, 0))
    if not hit:
        raise ValueError(f"Collar leaves the robe at {x:.3f}, {z:.3f}")
    return point.y


def sampled_lapel(stations, side, margin=0.0065):
    """Project the edges and interior of the tape to the folded shell."""
    dense = []
    for start, end in zip(stations, stations[1:]):
        for step in range(8):
            t = step / 8
            dense.append(tuple(lerp(a, b, t) for a, b in zip(start, end)))
    dense.append(stations[-1])
    cols = (-0.5, -0.25, 0, 0.25, 0.5)
    return [
        [(x + u * w, cloth_depth(x + u * w, z, side) + side * margin, z) for u in cols]
        for x, z, w in dense
    ]


def linen_band(name, rows):
    stride = len(rows[0])
    faces = []
    for i in range(len(rows) - 1):
        for j in range(stride - 1):
            k = i * stride + j
            faces.extend(((k, k + 1, k + stride), (k + 1, k + stride + 1, k + stride)))
    strip = mesh(
        name,
        [p for row in rows for p in row],
        faces,
        collar_cloth,
        style=lambda i, _: 1 if i % (2 * (stride - 1)) == 0 else 0,
    )
    edge = strip.modifiers.new("Folded linen thickness", "SOLIDIFY")
    edge.thickness = 0.003
    edge.offset = 0
    bpy.context.view_layer.objects.active = strip
    bpy.ops.object.modifier_apply(modifier=edge.name)
    return strip


# Trace the right underlap around the neckline to the overlapping left
# lapel. Its topological path continues down across the front chest.
collar_path = list(range(10, -1, -1)) + [13, 12, 11]
wrap_sections = []
for index in collar_path:
    inner = Vector(neck_inside[index])
    outer = Vector(neck_outside[index])
    inner.y += 0.002 if inner.y > 0 else -0.002
    outer.y += 0.004 if outer.y > 0 else -0.004
    wrap_sections.append([tuple(inner.lerp(outer, i / 4)) for i in range(5)])

# The right underlap ends underneath the main chest band at the crossover.
under_inner = Vector((0.007, -0.078, 1.362))
under_outer = Vector((-0.017, -0.091, 1.343))
wrap_sections.insert(0, [tuple(under_inner.lerp(under_outer, i / 4)) for i in range(5)])
# Conform the near-facing cloth strip to the real neck in the side plane.
# Intermediate samples keep the strip above the curved skin between stations.
neck_sections = []
for row_index, (start, end) in enumerate(zip(wrap_sections, wrap_sections[1:])):
    steps = 5 if row_index >= len(wrap_sections) - 5 else 1
    for step in range(steps):
        t = step / steps
        row = []
        for a, b in zip(start, end):
            pos = Vector(a).lerp(Vector(b), t)
            if row_index >= len(wrap_sections) - 5 and pos.x > 0.012 and pos.y < -0.012:
                hit, skin_point, _, _ = surface.ray_cast((1, pos.y, pos.z), (-1, 0, 0))
                if hit:
                    pos.x = max(pos.x, skin_point.x + 0.005)
            row.append(tuple(pos))
        neck_sections.append(row)
neck_sections.append(wrap_sections[-1])
wrap_sections = neck_sections
wrap_sections.extend(
    sampled_lapel(
        [
            (-0.002, 1.354, 0.043),
            (-0.029, 1.321, 0.047),
            (-0.055, 1.291, 0.047),
            (-0.078, 1.257, 0.047),
            (-0.103, 1.224, 0.044),
            (-0.124, 1.193, 0.029),
            (-0.131, 1.180, 0.022),
        ],
        -1,
        margin=0.0055,
    )
)
wrap_collar = linen_band("Continuous crossed collar and nape", wrap_sections)
wrap_collar["opening"] = (
    "Open V; right underlap travels around the nape to left overlap"
)

rear_sections = [
    [
        tuple(Vector((0.043, 0.070, 1.469)).lerp(Vector((0.079, 0.057, 1.466)), i / 4))
        for i in range(5)
    ]
]
rear_sections.extend(
    sampled_lapel(
        [
            (0.057, 1.448, 0.038),
            (0.054, 1.431, 0.052),
            (0.035, 1.404, 0.058),
            (0.012, 1.374, 0.059),
            (-0.011, 1.349, 0.063),
            (-0.034, 1.322, 0.064),
            (-0.060, 1.298, 0.064),
            (-0.083, 1.270, 0.063),
            (-0.108, 1.237, 0.050),
            (-0.120, 1.206, 0.031),
            (-0.132, 1.188, 0.014),
        ],
        1,
        margin=0.0027,
    )
)
linen_band("Back collar wrapping seam", rear_sections)

waist_rows = []
for z, profile in (
    (1.043, 0.96),
    (1.056, 1.0),
    (1.078, 0.99),
    (1.096, 1.0),
    (1.108, 0.985),
):
    waist_rows.append(
        ell(
            z,
            (waist_x + 0.025) * profile,
            (abs(waist_front) + 0.019) * profile,
            y=-0.005,
            n=14,
        )
    )
belt = rings("Double waist wrap", waist_rows, sash, caps=False)


def apron(name, start, end, hems, tone, offset):
    angles = [
        math.radians(start + (end - start) * i / (len(hems) - 1))
        for i in range(len(hems))
    ]
    rows = []
    for row in range(4):
        points = []
        for i, a in enumerate(angles):
            h = (1.055, 0.883, (0.68 + hems[i]) * 0.51, hems[i])[row]
            rx = max(waist_x + 0.006, hip_x - 0.039) + 0.151 * (1.055 - h) + offset
            lateral = math.cos(a)
            front_bias = (1 - math.sin(a)) / 2
            rx -= (0.004 + 0.017 * max(0, lateral) * front_bias) * (
                1 - smoothstep(0.35, 0.94, h)
            )
            waist_blend = smoothstep(0.88, 1.06, h)
            ry = (
                max(0.104, hip_rear + 0.010)
                + 0.074 * (1.055 - h)
                + offset
                + 0.014 * waist_blend
            )
            wave = 1 + 0.016 * math.cos(7 * a) + 0.012 * math.sin(13 * a)
            points.append((rx * wave * math.cos(a), ry * wave * math.sin(a) - 0.008, h))
        rows.append(points)
    vertices = [p for row in rows for p in row]
    n = len(hems)
    faces = []
    for j in range(3):
        for i in range(n - 1):
            a, b, c, d = j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i
            faces.extend(
                ((a, d, b), (b, d, c)) if (i + j) % 2 == 0 else ((a, d, c), (a, c, b))
            )
    ob = mesh(name, vertices, faces, tone)
    shell = ob.modifiers.new("Cloth hems have real thickness", "SOLIDIFY")
    shell.thickness = 0.004
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=shell.name)


# The continuous lower robe crosses its seam beneath the overlapping outer panels.
apron(
    "Inner long robe and wet torn hem",
    -110,
    251,
    [
        0.22,
        0.184,
        0.178,
        0.254,
        0.195,
        0.235,
        0.179,
        0.222,
        0.199,
        0.244,
        0.195,
        0.224,
        0.171,
        0.204,
        0.191,
        0.249,
        0.194,
        0.241,
        0.22,
    ],
    damp,
    0,
)
apron(
    "Outer right front panel",
    -188,
    -79,
    [0.44, 0.375, 0.43, 0.32, 0.36, 0.265, 0.33, 0.56],
    robe,
    0.022,
)
apron(
    "Outer left front panel",
    -96,
    10,
    [0.34, 0.47, 0.495, 0.465, 0.55, 0.565, 0.61, 0.66],
    robe,
    0.025,
)
apron(
    "Outer back drape",
    -6,
    190,
    [0.47, 0.39, 0.43, 0.34, 0.41, 0.31, 0.49, 0.45, 0.57, 0.59, 0.65, 0.54],
    robe,
    0.027,
)

front_panels = [
    torso,
    belt,
    bpy.data.objects["Outer right front panel"],
    bpy.data.objects["Outer left front panel"],
    bpy.data.objects["Inner long robe and wet torn hem"],
]


def sash_clearance(x, z, half_width):
    hits = []
    for point in (x - half_width, x, x + half_width):
        for panel in front_panels:
            hit, location, _, _ = panel.ray_cast(Vector((point, -1, z)), axis_y)
            if hit:
                hits.append(location.y)
    return min(hits, default=-0.13)


def sash_tail(name, samples, order, yaw):
    adjusted = []
    for start, finish in zip(samples, samples[1:]):
        for t in (0, 0.25, 0.5, 0.75):
            adjusted.append(tuple(lerp(a, b, t) for a, b in zip(start, finish)))
    adjusted.append(samples[-1])
    return strip(
        name,
        [(x, sash_clearance(x, z, w * 0.55) - order, z, w) for x, z, w in adjusted],
        sash,
        thickness=0.004,
        yaw=yaw,
    )


ico(
    "Front sash knot",
    (0.006, sash_clearance(0.006, 1.078, 0.020) - 0.014, 1.078),
    (0.025, 0.016, 0.024),
    sash,
    subdivisions=2,
)
sash_tail(
    "Sash wide tail",
    [
        (0.014, 1.074, 0.026),
        (0.030, 1.005, 0.043),
        (0.040, 0.885, 0.043),
        (0.037, 0.807, 0.047),
        (0.048, 0.797, 0.023),
    ],
    0.011,
    0.10,
)
sash_tail(
    "Sash long tapered tail",
    [
        (-0.008, 1.075, 0.029),
        (-0.010, 1.014, 0.037),
        (-0.002, 0.870, 0.048),
        (0.006, 0.731, 0.051),
        (0.020, 0.684, 0.006),
    ],
    0.019,
    -0.15,
)


for side, suffix in ((-1, "R"), (1, "L")):
    broad = Vector((side * 0.921, 0, 0.39)).normalized()
    depth = Vector((0, -1, 0))
    normal = Vector((side * 0.39, 0, -0.921)).normalized()
    # The opening uses the same actual forearm cross-sections as the sleeve.
    rows = []
    for cx, y, z, width, thickness, shift, phase, inner_x in (
        (0.122, 0.013, 1.371, 0.055, 0.072, -0.007, 0, 0.109),
        (0.176, 0.015, 1.322, 0.067, 0.077, -0.012, 0.03, 0.146),
        (0.205, 0.013, 1.282, 0.069, 0.086, -0.009, 0.12, 0.170),
        (0.252, 0.025, 1.184, 0.072, 0.095, -0.008, 0.23, 0.189),
        (0.321, 0.036, 1.070, 0.089, 0.106, -0.012, 0.18, 0.203),
        (0.407, 0.027, 0.936, 0.118, 0.116, -0.023, 0.11, 0.320),
        (0.407, 0.027, 0.939, 0.108, 0.106, -0.023, 0.11, 0.320),
        (0.378, 0.031, 0.983, 0.085, 0.086, -0.020, 0.17, 0.300),
    ):
        center = Vector((side * cx, y, z)) + broad * shift
        cuff_tilt = math.radians(5) * (1 - smoothstep(0.934, 1.067, z))
        rim_depth = depth * math.cos(cuff_tilt) - normal * math.sin(cuff_tilt)
        rim_normal = normal * math.cos(cuff_tilt) + depth * math.sin(cuff_tilt)
        points = section(center, rim_normal, lambda p: side * p.x > inner_x)
        rows.append(
            ring_fit(
                points, center, broad, rim_depth, width, thickness, 0.001, 10, phase
            )
        )
    sleeve = rings(f"Wide sleeve and rolled inner rim.{suffix}", rows, robe, caps=False)
    sleeve["fit_source"] = surface.name

    def foot_side(p):
        return side * p.x > 0.025

    ankle = horizontal(0.133, foot_side)
    ankle_center = centered_cut(ankle, 0.133)
    ankle_band = []
    for z, profile in (
        (0.109, 1.04),
        (0.137, 1.00),
        (0.164, 1.02),
        (0.197, 1.00),
        (0.232, 1.06),
        (0.275, 1.13),
    ):
        cut = horizontal(z, foot_side)
        center = centered_cut(cut, z)
        ankle_band.append(
            ring_fit(
                cut, center, axis_x, axis_y, 0.041 * profile, 0.054 * profile, 0.006, 12
            )
        )
    bindings = rings(
        f"Ankle wrap from fitted calf.{suffix}", ankle_band, shoes[1:], caps=False
    )
    bindings["fit_source"] = surface.name

    # Side-view toe and ankle landmarks keep the vamp shallow. Intersect
    # the fitted foot at each height to preserve real toe and instep clearance.
    shoe_rows = []
    profile = (
        (0.001, -0.157, 0.049),
        (0.016, -0.157, 0.053),
        (0.024, -0.156, 0.052),
        (0.046, -0.126, 0.052),
        (0.063, -0.095, 0.049),
        (0.080, -0.067, 0.045),
        (0.104, -0.041, 0.040),
        (0.129, -0.031, 0.037),
    )
    for z, toe, design_half_width in profile:
        cut = horizontal(max(z, 0.009), foot_side)
        center = centered_cut(cut, z)
        front_y = min(toe, min(p.y for p in cut) - 0.004)
        back_y = max(0.055, max(p.y for p in cut) + 0.007)
        center.y = (front_y + back_y) / 2
        width = max(design_half_width, max(abs(p.x - center.x) for p in cut) + 0.006)
        shoe_rows.append(
            ring_fit(
                cut,
                center,
                axis_x,
                axis_y,
                width,
                (back_y - front_y) / 2,
                0.0015,
                12,
                math.pi / 12,
            )
        )

    def shoe_material(index, _):
        row = index // 24
        if index == 24 * (len(profile) - 1) or row == 0:
            return 0
        if row == 1:
            return 1
        return 2 if index % 24 < 13 else 3

    shoe = rings(
        f"Low cloth shoe and continuous sole.{suffix}",
        shoe_rows,
        [shoe_sole, shoes[2], shoes[0], shoes[2]],
        caps="bottom",
        style=shoe_material,
    )
    shoe["fit_source"] = surface.name

    body_audit[f"fitting_{suffix}"] = {
        "sleeve_stations": len(rows),
        "ankle_center": list(ankle_center),
        "foot_front_back": [
            min(p.y for p in shoe_rows[1]),
            max(p.y for p in shoe_rows[1]),
        ],
        "shoe_stations": len(shoe_rows),
    }

# Separate spectral geometry leaves the editable dry costume available for rigging.
fx = layer("FX | optional ankle vapor")
haze = [
    material(
        "Thin blue spectral hem", "789db3", roughness=0.76, glow=0.05, opacity=0.105
    )
]
for i, (x, y, z, w, h) in enumerate(
    (
        (-0.20, -0.034, 0.143, 0.30, 0.17),
        (0.17, -0.017, 0.141, 0.25, 0.16),
        (0.043, 0.080, 0.13, 0.35, 0.15),
        (-0.015, -0.072, 0.090, 0.36, 0.09),
    )
):
    verts = [
        (x - w * 0.54, y - 0.015, z - h * 0.32),
        (x - w * 0.15, y - 0.066, z + h * 0.36),
        (x + w * 0.29, y + 0.017, z + h * 0.55),
        (x + w * 0.53, y + 0.017, z - h * 0.18),
        (x + w * 0.08, y - 0.054, z - h * 0.52),
    ]
    mesh(
        f"Low translucent shard {i + 1}",
        verts,
        [(0, 1, 4), (1, 2, 4), (2, 3, 4)],
        haze,
        fx,
    )


# The two props retain independent pivots and editable child meshes.
def prop_root(name, location):
    node = bpy.data.objects.new(name, None)
    props.objects.link(node)
    node.location = location
    node.empty_display_size = 0.045
    return node


def assign_prop(root, maker):
    existing = set(props.objects)
    maker()
    for ob in set(props.objects) - existing:
        ob.parent = root


ledger = prop_root("Ledger | left-arm prop", (-0.177, 0, 0))


def make_ledger():
    box("Paper block", (0, 0, 0.125), (0.159, 0.029, 0.234), [pages])
    for y in (-0.022, 0.022):
        box("Warped tea-brown cover", (0, y, 0.125), (0.170, 0.013, 0.248), [cover])
    box("Dark spine", (-0.083, 0, 0.125), (0.011, 0.050, 0.248), [cover])
    for z in (0.05, 0.104, 0.163, 0.216):
        tube(
            "Linen spine stitch",
            [
                (-0.066, -0.031, z),
                (-0.094, -0.031, z),
                (-0.096, 0.022, z),
                (-0.072, 0.031, z),
            ],
            0.0029,
            [stitch],
            props,
        )


assign_prop(ledger, make_ledger)

hook = prop_root("Empty hook | right-hand prop", (0.174, 0, 0.30))


def make_hook():
    tube(
        "Black doubled wrist cord",
        [
            (0, 0, 0),
            (-0.019, 0, -0.028),
            (0.003, 0, -0.103),
            (0.022, 0, -0.030),
            (0, 0, 0),
        ],
        0.0036,
        [rope],
        props,
    )
    loop = [
        (
            0.003 + 0.018 * math.cos(i * math.tau / 10),
            0,
            -0.117 + 0.018 * math.sin(i * math.tau / 10),
        )
        for i in range(11)
    ]
    tube("Small bronze ring", loop, 0.0039, [brass], props)
    curve = [
        (
            0.008 + 0.048 * math.cos(math.radians(a)),
            0,
            -0.187 + 0.048 * math.sin(math.radians(a)),
        )
        for a in (93, 55, 20, -11, -44, -78, -110, -144, -172)
    ]
    tube(
        "Faceted empty C hook",
        curve,
        [0.009, 0.010, 0.011, 0.011, 0.010, 0.009, 0.008, 0.006, 0.0028],
        [brass],
        props,
    )


assign_prop(hook, make_hook)
props.hide_render = True

world = bpy.data.worlds.new("Slate studio")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (*srgb("657181"), 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.53
scene.world = world


def area(name, where, goal, energy, size, color):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    data.color = color
    obj = bpy.data.objects.new(name, data)
    studio.objects.link(obj)
    obj.location = where
    obj.rotation_euler = (
        (Vector(goal) - obj.location).to_track_quat("-Z", "Y").to_euler()
    )


area("Large soft key", (-2.8, -4, 4.15), (0, 0, 0.98), 430, 3.0, (1, 0.91, 0.80))
area("Front fill", (2.5, -3.7, 2.75), (0, 0, 1.0), 265, 3.0, (0.78, 0.86, 1))
area("Cold rim", (0.8, 2.5, 3.3), (0, 0, 0.96), 560, 2.2, (0.52, 0.70, 1))
ground = box(
    "Slate ground",
    (0, 0, -0.031),
    (200, 200, 0.06),
    [material("Ground slate", "566478")],
    studio,
)
cam_data = bpy.data.cameras.new("Review camera")
camera = bpy.data.objects.new("Review camera", cam_data)
studio.objects.link(camera)
scene.camera = camera
scene.render.engine = "CYCLES"
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.resolution_percentage = 100
scene.render.resolution_x = 640
scene.render.resolution_y = 720
scene.render.image_settings.file_format = "PNG"
scene.render.threads_mode = "FIXED"
scene.render.threads = 8
scene.view_settings.view_transform = "AgX"


def camera_view(offset, scale, focus):
    aim = Vector(focus)
    camera.location = aim + Vector(offset)
    camera.rotation_euler = (aim - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = scale


camera_view((2.9, -5.0, 1.02), 2.04, (0, 0, 0.896))
scene["Asset stage"] = (
    "Static low-poly A pose. T pose orthographic references are packed."
)
scene["Body credit"] = "Blender Studio Human Base Meshes (CC0)"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.object.select_all(action="DESELECT")
bpy.ops.wm.save_as_mainfile(filepath=str(args.output / "innkeeper-ghost-lowpoly.blend"))


def export_subset(output, collections):
    bpy.ops.object.select_all(action="DESELECT")
    for collection in collections:
        for obj in collection.objects:
            obj.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(output),
        export_format="GLB",
        use_selection=True,
        export_animations=False,
        export_extras=True,
    )


export_subset(args.output / "innkeeper-ghost-lowpoly.glb", (character, fx))
export_subset(args.output / "innkeeper-ghost-props.glb", (props,))
for ob in character.objects:
    if ob.type == "MESH":
        ob.data.calc_loop_triangles()
summary = {
    "body_lineage": body_audit,
    "character_triangles": sum(
        len(ob.data.loop_triangles) for ob in character.objects if ob.type == "MESH"
    ),
    "character_objects": len(character.objects),
    "refs": manifest,
}
(args.output / "innkeeper-build-audit.json").write_text(
    json.dumps(summary, indent=2) + "\n"
)

if args.previews:
    shots = (
        ("front", (0, -5, 0.04)),
        ("side", (5, 0, 0.04)),
        ("back", (0, 5, 0.04)),
        ("angle-left", (-2.8, -5, 0.69)),
        ("angle-right", (2.8, -5, 0.69)),
    )
    for label, offset in shots:
        fx.hide_render = label in ("front", "side", "back")
        ground.hide_render = label in ("front", "side", "back")
        camera_view(offset, 2.05, (0, 0, 0.891))
        scene.render.filepath = str(args.previews / f"{label}.png")
        bpy.ops.render.render(write_still=True)
    character.hide_render = True
    fx.hide_render = True
    props.hide_render = False
    ground.hide_render = False
    camera_view((0.45, -2, 0.34), 0.60, (0, 0, 0.152))
    scene.render.resolution_x = 570
    scene.render.resolution_y = 365
    scene.render.filepath = str(args.previews / "props.png")
    bpy.ops.render.render(write_still=True)
