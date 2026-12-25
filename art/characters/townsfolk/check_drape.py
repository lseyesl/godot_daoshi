"""Read-only Blender checks for the six baked wardrobes, including seated compression."""
from pathlib import Path
from statistics import mean
import json
import sys
import bpy

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parents[2] / ".agents/skills/blender-python-modeling/scripts"))
from gnm_drape_checks import Surface, sample

SOURCES = Path(sys.argv[sys.argv.index("--")+1]).resolve() if "--" in sys.argv else ROOT
EXPECTED = set(json.loads((ROOT.parent / "innkeeper_face/recipes.json").read_text()))


def check(role):
    bpy.ops.wm.open_mainfile(filepath=str(SOURCES / (role + ".blend")),
                            load_ui=False, use_scripts=False)
    body = bpy.data.objects["SpiritFace"]
    rig = body.find_armature()
    keys = body.data.shape_keys.key_blocks
    assert len(keys) == 25 and set(keys.keys()[1:]) == EXPECTED
    for key in list(keys)[1:]:
        assert any((a.co-b.co).length > 1e-6 for a, b in zip(key.data, keys[0].data)), key.name
    helpers = {"Hem.L", "Hem.R", "Sleeve.L", "Sleeve.R"}
    if role in ("elder", "embroiderer"):
        helpers.add("Sash")
    for clip in ("Trade", "Stride", "Run", "Bow", "Reach", "Turn", "Sit"):
        curves = bpy.data.actions[clip].fcurves
        for name in helpers:
            bone = rig.pose.bones[name]
            paths = ["rotation_quaternion", "location"] if name == "Sash" else ["rotation_quaternion"]
            for path in paths:
                for index in range(len(getattr(bone, path))):
                    curve = curves.find(bone.path_from_id(path), index=index)
                    assert curve and len(curve.keyframe_points) >= 2, (role, clip, name, path, index)
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH" or obj.hide_render or obj.find_armature() != rig:
            continue
        for vertex in obj.data.vertices:
            for group in vertex.groups:
                if group.weight > .05:
                    helpers.discard(obj.vertex_groups[group.group].name)
    assert not helpers, (role, helpers)
    rig.animation_data.action = bpy.data.actions["Sit"]
    bpy.context.scene.frame_set(30)
    if role == "elder":
        # Use the same rest-space region throughout the clip.
        region = [p.index for p in body.data.polygons if -.197 < p.center.z < -.034
                  and abs(p.center.x) < .076 and p.center.y < -.032]
        assert len(region) == 562
        rest = len(Surface(body, region, rest=True).overlaps())
        pair = ("waist", "waist")
        rows = sample([0, 30, 60], {"waist": (body, region)}, [pair])
        assert rows[0][pair] == rows[60][pair], "Sit loop seam"
        seated = len(rows[30][pair])
        print("Elder waist nonadjacent pairs, rest / seated", rest, seated)
        assert seated <= rest + 5
    if role == "butcher":
        apron = bpy.data.objects["Apron"]
        tips = [v.index for v in apron.data.vertices if v.co.z < -.218]
        gaps = Surface(apron).distances(Surface(body), tips)
        print("Apron tip mean clearance in world units", mean(gaps))
        assert len(gaps) == 18 and .005 < mean(gaps) < .04
    print("PASS", role, "helper skin, seven clips and 24 face keys")


for resident in ("scholar", "butcher", "elder", "physician", "trader", "embroiderer"):
    check(resident)
