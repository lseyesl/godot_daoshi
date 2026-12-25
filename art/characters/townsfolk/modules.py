"""Dressed civilian sources. All cuts are made in the stock rig's rest frame."""
import bpy
from gnm_wardrobe import fit_outfit, fit_panel, merge_copy, split_parts

PANELS = {
    "scholar": ("Jacket", .095, .264),
    "butcher": ("Bib", .11, .208),
    "elder": ("Shawl", .164, .29),
    "physician": ("Tunic", .105, .215),
    "trader": ("Vest", .095, .20),
    "embroiderer": ("Bodice", .12, .235),
}
ROLES = tuple(PANELS)


def prepare(role, face, shape, frame):
    kit = bpy.data.objects["Costume_" + role]

    def classify(p):
        label = kit["kit_parts"][kit["kit_faces"][p.index]]
        return {"head":"Headwear","hand":"Prop","foot":"Boots",
                "chest":"MedicineBox",
                "pelvis":{"scholar":"Robe","butcher":"Apron","physician":"Flask"}.get(role)}[label]

    parts = split_parts(kit, classify)
    bpy.data.objects.remove(kit, do_unlink=True)
    for obj in parts.values():
        del obj["kit_faces"], obj["kit_parts"]
        obj["gnm_module"] = "costume"
    # Transfer an atlas panel with its exact seam weights. Avoid sleeves, throat
    # and hands, which can overlap the same volume in the rest pose.
    groups = face.vertex_groups
    mesh = face.data
    torso = {v.index for v in mesh.vertices if any(
        groups[g.group].name in ("chest", "spine", "pelvis") and g.weight > .35
        for g in v.groups)}
    name, low, high = PANELS[role]
    panel = {p.index for p in mesh.polygons if p.material_index == 1
             and low < p.center.z < high and all(i in torso for i in p.vertices)}
    if role in ("butcher","trader","physician","embroiderer"):
        panel={i for i in panel if mesh.polygons[i].center.y < -.014 and
               abs(mesh.polygons[i].center.x) < .055}
    outer = fit_panel(face, panel, name,
                      ease=.001 if role=="elder" else .0006)
    outer["gnm_module"] = "fitted"
    covered = set(panel)
    if role == "scholar":
        # Keep cuffs and the overlapping hem. Exclude hands by skin weights.
        legs = {v.index for v in mesh.vertices if any(
            groups[g.group].name.split(".")[0] in ("pelvis","thigh","shin") and g.weight>.35
            for g in v.groups)}
        covered.update(p.index for p in mesh.polygons if p.material_index==1 and
                       all(i in legs and -.365 < mesh.vertices[i].co.z < .048
                           for i in p.vertices))
    visible = fit_outfit(face, shape, covered, **frame)
    print(role, parts.keys(), "panel", len(panel), "masked", visible["gnm_hidden_faces"])
    return visible


def export_set(rig, role):
    meshes = [o for o in bpy.context.scene.objects if o.type=="MESH"
              and o.find_armature()==rig and not o.hide_render]
    if role not in ROLES:
        return meshes
    costume = [o for o in meshes if o.get("gnm_module")=="costume"]
    hair = [o for o in meshes if not o.get("gnm_module") and o.name!="SpiritFace"]
    result = [bpy.data.objects["SpiritFace"],
            next(o for o in meshes if o.get("gnm_module")=="fitted"),
            merge_copy(costume, "Costume_"+role)]
    if hair:
        result.append(merge_copy(hair, "Hair", flat_colors=True))
    return result
