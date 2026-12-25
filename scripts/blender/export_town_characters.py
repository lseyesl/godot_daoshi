"""Blender 4.3: re-export the five editable rigs to a separate staging directory."""
import json
from pathlib import Path
import struct
import sys

import bpy
import bmesh

sys.path.insert(0, str(Path(__file__).resolve().parent))
from shen_zhao_runtime import export_hero

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art/characters"


def load_scene(path):
    bpy.ops.wm.open_mainfile(filepath=str(path), load_ui=False, use_scripts=False)
    if bpy.context.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    return bpy.context.scene


def export_shen_zhao(output):
    scene = load_scene(ART / "shen_zhao_bare_arm_aligned/shen-zhao-arms.blend")
    rig = bpy.data.objects["Shen Zhao • FK Rig"]
    meshes = list(bpy.data.collections["Shen Zhao | low poly"].objects)
    body = next(ob for ob in meshes if ob.name.startswith("Shen Zhao body"))
    frames = {}
    for name, clip in json.loads(scene["Locomotion clips"]).items():
        rig.animation_data.action = bpy.data.actions[clip["action"]]
        frames[name] = []
        for frame in range(1, clip["frames"] + 2):
            scene.frame_set(frame)
            pose = rig.evaluated_get(bpy.context.evaluated_depsgraph_get()).pose
            frames[name].append({p.name: p.matrix.copy() for p in pose.bones if p.bone.use_deform})
    export_hero(scene, rig, meshes, body, frames, output / "shen-zhao.glb")


def check_weld(scene, name):
    sys.path.insert(0, str(ART / "innkeeper_face"))
    from weld import validate

    if any(key in scene.objects for key in ("geometry_0", "Ear.L", "Ear.R")):
        raise ValueError(f"{name}: leftover body or ears")
    mesh = scene.objects["InnkeeperFace" if name == "keeper" else "SpiritFace"].data
    if mesh.color_attributes["Pigment"].domain != "CORNER":
        raise ValueError(f"{name}: skin and textured collar need separate corner colors")
    bm = bmesh.new()
    bm.from_mesh(mesh)
    validate(bm, name)
    if name == "temple-keeper" and any(
        f.material_index and f.calc_center_median().z > .39 for f in bm.faces
    ):
        raise ValueError("Guardian: original scalp overlaps the expressive head")
    bm.free()


def export_spirit(name, output):
    scene = load_scene(ART / "innkeeper_face" / (name + ".blend"))
    check_weld(scene, name)
    rig = next(o for o in scene.objects if o.type == "ARMATURE")
    bpy.ops.object.select_all(action="DESELECT")
    for ob in scene.objects:
        if ob == rig or (ob.type == "MESH" and ob.find_armature() == rig):
            ob.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(
        filepath=str(output / (name + ".glb")),
        export_morph=True, export_morph_normal=True,
        export_vertex_color="MATERIAL", export_all_vertex_colors=False,
        export_format="GLB", use_selection=True, export_rest_position_armature=True,
        export_animations=name == "temple-keeper", export_animation_mode="ACTIVE_ACTIONS",
    )


def check_export(path, expected_bones, expected_clips, fabric):
    # Check the file itself. Blender can omit unused color layers on export.
    with path.open("rb") as stream:
        stream.seek(12)
        length, kind = struct.unpack("<I4s", stream.read(8))
        if kind != b"JSON":
            raise ValueError(f"{path}: expected a binary glTF scene")
        data = json.loads(stream.read(length))
    if len(data["skins"][0]["joints"]) != expected_bones:
        raise ValueError(f"{path}: unexpected deform rig")
    if {a["name"] for a in data.get("animations", [])} != expected_clips:
        raise ValueError(f"{path}: check exported actions")
    if expected_bones == 24:
        keys = list(json.loads((ART / "innkeeper_face/recipes.json").read_text()))
        faces = [m for m in data["meshes"] if m["name"] in ("InnkeeperFace", "SpiritFace")]
        if len(faces) != 1 or faces[0].get("extras", {}).get("targetNames") != keys:
            raise ValueError(f"{path}: wrong facial channels or order")
        for part in faces[0]["primitives"]:
            if len(part.get("targets", [])) != len(keys) or "COLOR_0" not in part["attributes"]:
                raise ValueError(f"{path}: missing morphs or facial pigments")
    surfaces = set()
    for mesh in data["meshes"]:
        for primitive in mesh["primitives"]:
            name = data["materials"][primitive["material"]]["name"]
            if "stitch" in name.lower() or name.startswith("Repaired ochre"):
                raise ValueError(f"{path}: old shoulder patch")
            if not name.startswith(fabric):
                continue
            surfaces.add(name)
            attrs = primitive["attributes"]
            if "COLOR_0" not in attrs or "TEXCOORD_0" not in attrs:
                raise ValueError(f"{path}: missing fabric color or atlas UV")
            if fabric == "Blue-grey robe" and "TEXCOORD_1" not in attrs:
                raise ValueError(f"{path}: missing robe coordinates")
    if len(surfaces) != (2 if fabric == "Blue-grey robe" else 1):
        raise ValueError(f"{path}: check fabric material names")
    print("Verified", path)


if __name__ == "__main__":
    output = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
    if output.is_relative_to(ROOT / "prototypes"):
        raise ValueError("Export to a staging directory outside the Godot project")
    (output / "spirits").mkdir(parents=True, exist_ok=True)
    export_shen_zhao(output)
    check_export(output / "shen-zhao.glb", 22, {"Walk", "Run", "Jump"}, "Blue-grey robe")
    for name in ("keeper", "ferry-worker", "paper-artisan", "temple-keeper"):
        folder = output / "spirits" / ("innkeeper" if name == "keeper" else "faces")
        folder.mkdir(exist_ok=True)
        export_spirit(name, folder)
        clips = {"Animation"} if name == "temple-keeper" else set()
        check_export(folder / (name + ".glb"), 24, clips, "Material_0")
