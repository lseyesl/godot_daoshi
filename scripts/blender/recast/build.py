import sys
from pathlib import Path

sys.path[:0] = [
    str(Path(__file__).parent.resolve()),
    str(Path(".agents/skills/blender-python-modeling/scripts").resolve()),
]
from studio import B, w, files, load, bones, meshes, shoot, bmesh
from anatomy import fit
from sleeve import source, tailor, fit_jacket
import json

out = w / "delivery"
out.mkdir(exist_ok=True)


def process(f):
    points, stats = source(w / f.name)
    load(f)
    name = f.stem
    j = bones()
    rig = next(o for o in B.context.scene.objects if o.type == "ARMATURE")
    base = max(meshes(), key=lambda o: len(o.data.vertices))
    h = (j["neck"].z - j["foot.l"].z) / 1.32
    fit_jacket(j, base, points, h, stats)
    # Cut inside the new sleeve. Preserve face shape keys.
    bm = bmesh.new()
    bm.from_mesh(base.data)
    remove = []
    for v in bm.verts:
        p = base.matrix_world @ v.co
        side = ".l" if p.x > 0 else ".r"
        wrist = j["hand" + side]
        u = (j["forearm" + side] - wrist).normalized()
        along = (p - wrist).dot(u)

        arm = sum(
            g.weight
            for g in base.data.vertices[v.index].groups
            if base.vertex_groups[g.group]
            .name.lower()
            .startswith(("forearm", "hand", "finger", "sleeve", "upper"))
        )
        if arm > 0.42 and along < (wrist - j["upperarm" + side]).length * (
            0.82 if name == "shen-zhao" else 0.66
        ):
            remove.append(v)
    bmesh.ops.delete(bm, geom=remove, context="VERTS")
    bm.to_mesh(base.data)
    bm.free()
    tailor(rig, j, name, points, stats, h)
    print(stats, flush=True)
    body = fit(rig, j, name)
    B.context.view_layer.update()
    rig.data.pose_position = "POSE"
    B.context.preferences.filepaths.save_version = 0
    B.ops.file.pack_all()
    B.ops.wm.save_as_mainfile(filepath=str(out / (name + ".blend")), compress=True)
    B.context.view_layer.objects.active = body
    B.ops.object.modifier_move_up(modifier="Under clothing")
    B.ops.object.modifier_apply(modifier="Under clothing")
    dec = body.modifiers.new("Hand budget", "DECIMATE")
    dec.ratio = 0.32
    B.ops.object.modifier_move_up(modifier=dec.name)
    B.ops.object.modifier_apply(modifier=dec.name)
    for poly in body.data.polygons:
        poly.use_smooth = True
    B.ops.export_scene.gltf(
        filepath=str(out / f.name), export_animations=False, export_format="GLB"
    )
    load(out / f.name)
    stats["meshes"] = {
        o.name: len(o.data.vertices) for o in meshes() if not o.hide_render
    }
    stats["keys"] = {
        o.name: len(o.data.shape_keys.key_blocks) - 1
        for o in meshes()
        if o.data.shape_keys
    }
    stats["bones"] = len(bones())
    print("CHECK", name, stats["keys"], stats["meshes"], flush=True)
    (out / (name + ".json")).write_text(json.dumps(stats, indent=2))
    center = (0, 0, j["foot.l"].z + 0.766 * h)
    shoot(out / (name + ".png"), center, 2.13 * h, 0.24, 960)


for f in files:
    if f.stem in sys.argv:
        process(f)
