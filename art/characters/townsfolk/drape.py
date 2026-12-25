"""Town-specific garment masks and proportions in the fitted rig's rest space."""
import bpy
import gnm_drape as drape

LOOSE = {"scholar": "Robe", "butcher": "Apron"}
LOWER = ("pelvis", "thigh.L", "thigh.R", "shin.L", "shin.R")


def bind(rig, body, role):
    bones = rig.data.bones
    hip = bones["thigh.L"].head_local.z
    knee = bones["shin.L"].head_local.z

    def depth(point):
        return (hip - point.z) / (hip - knee)

    hem = {}
    if role == "butcher":
        hem = dict(start=.55, fade=.31, offset=(0, -.102, 0))
    helpers = []
    for side in (".L", ".R"):
        helpers.append(drape.sleeve(rig, "Sleeve"+side, "forearm"+side, "hand"+side))
        helpers.append(drape.hem(rig, "Hem"+side, "thigh"+side, "shin"+side, depth, **hem))

    cloth = ["Hem.L", "Hem.R"]
    if role in ("elder", "embroiderer"):
        # Span both legs and UV seams. Include the elder's overlapping jacket edge.
        start, width = (-.006, .048) if role == "elder" else (.01, .05)
        band = dict(rise=.46, end=1.07, fall=.48) if role == "elder" else {}

        def front(point):
            return drape.ramp(-point.y, start, width)

        helpers.append(drape.sash(rig, "Sash", "pelvis", depth, front, **band))
        cloth.append("Sash")

    def garment_mask(vertex, point, weights):
        side = ".L" if point.x > 0 else ".R"
        if weights.get("forearm"+side, 0) > .05:
            return ["Sleeve"+side]
        if role not in LOOSE and point.z > knee-.08 and sum(weights.get(b, 0) for b in LOWER) > .65:
            return cloth
        return []

    masks = {body: garment_mask}
    if role in LOOSE:
        masks[bpy.data.objects[LOOSE[role]]] = lambda *args: cloth
    print(role, "garment weights", drape.bind(rig, helpers, masks))
