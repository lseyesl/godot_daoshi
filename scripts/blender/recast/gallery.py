"""Render the actual GLBs together in two rows, with a common studio setup."""

from pathlib import Path
import bpy as B
from math import pi
import os
from sys import argv

second = "--second" in argv
out = (Path(os.environ.get("RECAST_DIR", ".local/recast/v02")) / "models" if second else Path(".local/recast/delivery")).resolve()
B.ops.wm.read_factory_settings(use_empty=True)
sc = B.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 5
sc.cycles.use_denoising = True
sc.render.resolution_percentage = 100
sc.render.resolution_x = 2400
sc.render.resolution_y = 1740
sc.world = B.data.worlds.new("Fill")
sc.world.color = (0.72, 0.74, 0.78)
font = B.data.fonts.load(os.environ.get("RECAST_FONT", str(Path(__file__).resolve().parents[3] / "prototypes/gui_deng_town/assets/type/traveller.otf")))


def ink(name, rgba):
    m = B.data.materials.new(name)
    m.use_nodes = True
    tree = m.node_tree
    shader = tree.nodes.new("ShaderNodeEmission")
    shader.inputs[0].default_value = (*rgba, 1)
    tree.links.new(shader.outputs[0], tree.nodes.get("Material Output").inputs[0])
    return m


paper = ink("Paper", (0.86, 0.8, 0.68))
dark = ink("Ink", (0.026, 0.036, 0.039))
red = ink("Cinnabar", (0.33, 0.055, 0.025))


def label(s, x, z, size, mat=dark, latin=False):
    B.ops.object.text_add(location=(x, -1, z), rotation=(pi / 2, 0, 0))
    txt = B.context.object
    txt.data.body = s
    if not latin:
        txt.data.font = font
    txt.data.size = size
    txt.data.align_x = "CENTER"
    txt.data.align_y = "CENTER"
    txt.data.materials.append(mat)


def bar(x, z, width, height, m):
    B.ops.mesh.primitive_plane_add(
        size=1, location=(x, 1.05 if m == paper else 0.98, z), rotation=(pi / 2, 0, 0)
    )
    obj = B.context.object
    obj.scale = (width, height, 1)
    obj.data.materials.append(m)


bar(0, 0, 10, 8, paper)
bar(0, 2.08, 6.95, 0.006, red)
bar(0, -0.24, 6.95, 0.004, red)
label("归 灯 镇", -2.9, 2.34, 0.28)
label("人 物 造 型", 0, 2.33, 0.152, red)
label("GNM   /   TripoSG      " + (out.parent.name[1:] if second else "01"), 2.71, 2.33, 0.137, dark, True)
rows = [
    [
        ("shen-zhao", "沈照", 1.78),
        ("keeper", "掌柜", 1.70),
        ("ferry-worker", "船工", 1.76),
        ("paper-artisan", "纸扎女匠", 1.66),
        ("temple-keeper", "守殿人", 1.72),
    ],
    [
        ("scholar", "书生", 1.83),
        ("physician", "郎中", 1.70),
        ("butcher", "屠夫", 1.76),
        ("elder", "老妪", 1.50),
        ("trader", "商贩", 1.66),
        ("embroiderer", "绣娘", 1.63),
    ],
]
for r, row in enumerate(rows):
    for i, (name, title, height) in enumerate(row):
        x = (i - (len(row) - 1) / 2) * (1.36 if not r else 1.15)
        z = 0.10 - 2.31 * r
        label(title, x, z - 0.155, 0.142)
        path = out / (name + ".glb")
        if not path.exists():
            if "--draft" in argv:
                continue
            raise FileNotFoundError(path)
        B.ops.object.select_all(action="DESELECT")
        B.ops.import_scene.gltf(filepath=str(path))
        models = list(B.context.selected_objects)
        for obj in models:
            obj.animation_data_clear()
            if obj.type == "ARMATURE":
                obj.data.pose_position = "REST"
        B.context.view_layer.update()
        zs = [
            (o.matrix_world @ v.co).z
            for o in models
            if o.type == "MESH"
            and not o.hide_render
            and o.name.split(".")[0] != "Icosphere"
            for v in o.data.vertices
        ]
        B.ops.object.empty_add()
        base = B.context.object
        for o in models:
            if not o.parent:
                o.parent = base
        scale = height / (max(zs) - min(zs))
        base.scale = (scale,) * 3
        base.rotation_euler.z = -0.21 if i < len(row) // 2 else 0.21
        base.location = (x, 0, z - min(zs) * scale)
for x, y, z, e in [(-5, -7, 6, 1350), (4, -5, 4, 850), (0, 0.8, 5, 400)]:
    B.ops.object.light_add(type="AREA", location=(x, y, z))
    o = B.context.object
    o.rotation_euler = (-o.location).to_track_quat("-Z", "Y").to_euler()
    o.data.energy = e
    o.data.size = 5
B.ops.object.camera_add(location=(0, -10, 0), rotation=(pi / 2, 0, 0))
sc.camera = B.context.object
sc.camera.data.type = "ORTHO"
sc.camera.data.ortho_scale = 7.4
if "--draft" in argv:
    sc.render.resolution_percentage = 45
sc.render.filepath = str(out / ("draft.png" if "--draft" in argv else "gallery.png"))
B.ops.render.render(write_still=True)
