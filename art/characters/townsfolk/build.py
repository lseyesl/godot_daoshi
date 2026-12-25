"""Build one or more town residents from fresh expressive rigs in a staging folder."""

from pathlib import Path
import sys, json
import bpy
import numpy as np

here = Path(__file__).resolve().parent
root = here.parents[2]
sys.path[:0] = [str(here), str(root / ".agents/skills/blender-python-modeling/scripts")]
from gnm_npc import bake, Identity, deform

sys.path.insert(0, str(here.parent / "innkeeper_face"))
from wardrobe import dress
from modules import ROLES, prepare, export_set
from portrait import draw
from drape import bind
from motion import animate, dress_weights

sources = here.parent / "innkeeper_face"
profiles = json.loads((here / "profiles.json").read_text())
frame_eyes = {
    "ferry-worker": (0.401, 0.002),
    "keeper": (0.398, 0),
    "paper-artisan": (0.397, 0.007),
}
expected = set(json.loads((sources / "recipes.json").read_text()))


def build(role, out):
    config = profiles[role]
    source = config["source"]
    bpy.ops.wm.open_mainfile(
        filepath=str(sources / (source + ".blend")), load_ui=False, use_scripts=False
    )
    bpy.context.preferences.filepaths.save_version = 0
    face = next(
        o for o in bpy.context.scene.objects if o.type == "MESH" and o.data.shape_keys
    )
    rig = face.find_armature()
    rig.animation_data_clear()
    rig.name = role + " rig"
    face.name = "SpiritFace"
    keys = face.data.shape_keys.key_blocks
    assert len(keys) == 25 and set(keys.keys()[1:]) == expected
    eye, cx = frame_eyes[source]
    shape = Identity(**config["shape"])
    frame = dict(floor=-0.5, stature=1.0, eye=eye, center=cx)
    draw(face, role, eye * 1000, cx * 1000)
    dress(role, config, face, rig)
    dress_weights(rig, role)
    if role in ROLES:
        face = prepare(role, face, shape, frame)
        keys = face.data.shape_keys.key_blocks
        assert set(keys.keys()[1:]) == expected
    else:
        bake(rig, shape, **frame)
    eye_point = deform([cx, -0.06, eye], shape, **frame)
    for k in list(keys)[1:]:
        assert any(
            (v.co - w.co).length > 1e-6 for v, w in zip(k.data, keys[0].data)
        ), k.name
        k.value = 0.0
    bpy.ops.object.select_all(action="DESELECT")
    for ob in bpy.context.scene.objects:
        if ob == rig:
            ob.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bind(rig, face, role)
    animate(rig, role)
    bpy.ops.wm.save_as_mainfile(filepath=str(out / (role + ".blend")), compress=True)
    export(rig, role, out)
    print(role, "eye", eye_point, "keys", len(keys) - 1, flush=True)


def export(rig, role, out):
    face = bpy.data.objects["SpiritFace"]
    keys = face.data.shape_keys.key_blocks
    assert len(keys)==25 and set(keys.keys()[1:])==expected
    for k in list(keys)[1:]:
        assert any((v.co-w.co).length>1e-6 for v,w in zip(k.data,keys[0].data)), k.name
        k.value = 0.
    parts = export_set(rig, role)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = rig
    for ob in [rig, *parts]:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(
        filepath=str(out / (role + ".glb")),
        export_format="GLB",
        use_selection=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_frame_range=False,
        export_rest_position_armature=True,
        export_morph=True,
        export_morph_normal=True,
        export_vertex_color="MATERIAL",
        export_all_vertex_colors=False,
    )


args = sys.argv[sys.argv.index("--") + 1 :]
out = Path(args[0]).resolve()
out.mkdir(parents=True, exist_ok=True)
if args[1:2] == ["--from-blend"]:
    for role in args[2:] or ROLES:
        bpy.ops.wm.open_mainfile(filepath=str(here / (role+".blend")), load_ui=False,
                                 use_scripts=False)
        export(bpy.data.objects[role+" rig"], role, out)
else:
    for role in args[1:] or profiles:
        build(role, out)
