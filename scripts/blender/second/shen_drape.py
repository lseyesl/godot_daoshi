"""Blender CLI: -- GNM_SCRIPTS v13.glb output.blend weights.json
Re-export edited weights with -- GNM_SCRIPTS - unused weights.json on that blend.
"""

import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector

scripts, src, blend, output = sys.argv[sys.argv.index("--") + 1 :]
sys.path.insert(0, scripts)
import gnm_drape as cloth

if src != "-":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src, bone_heuristic="BLENDER")
(rig,) = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
objects = bpy.data.objects
bones = rig.data.bones
assert len(objects["SpiritFace"].data.shape_keys.key_blocks) == 25
leg_names = ["Leg0", "Leg1"]
names = [
    "Tailored_shen-zhao",
    "Bell",
    "Talisman pouch",
    "Folded paper",
    "Waxed tie",
    "Waxed tie.001",
]


def bind():
    helpers = []
    hip = bones["Thigh.L"].head_local.z
    length = hip - bones["Shin.L"].head_local.z

    def depth(p):
        return (hip - p.z) / length

    # Each half transfers only from its own driver. Preserve the elbow and
    # pelvis blends and keep the sleeve opening separate from the hand.
    for side, donor, sign in [(".L", "DEF.left_leg", 1), (".R", "DEF.right_leg", -1)]:
        arm = "Forearm" + side
        hand = "Hand" + side
        for label, start, end, pivot in [
            ("Sleeve", -0.1, 0.65, 0.05),
            ("Cuff", 0.42, 1.48, 0.56),
        ]:
            h = cloth.sleeve(
                rig, label + side, arm, hand, start=start, end=end, fade=0.31
            )
            joint = h.pivot.lerp(bones[hand].head_local, pivot)
            helpers.append(cloth.Helper(h.name, arm, joint, h.fraction))
        for label, offset in [("HemFront", -0.08), ("HemBack", 0.08)]:
            h = cloth.hem(
                rig,
                label + side,
                "Thigh" + side,
                "Shin" + side,
                depth,
                pivot=0.32,
                offset=(0, offset, 0),
                start=0.21,
                fade=0.55,
            )

            # Fade both panels onto the original side seam so an abrupt
            # knee lift cannot create a step between front and back.
            def panel(point, weights, transfer=h.fraction):
                return transfer(point, weights) * cloth.ramp(abs(point.y), 0.0, 0.087)

            helpers.append(cloth.Helper(h.name, donor, h.pivot, panel))
        # The knot stays at the belt. The hanging pocket, paper and bell
        # follow the same side, including their cord.
        sash = cloth.sash(
            rig,
            "Sash" + side,
            "Pelvis",
            depth,
            lambda p: 1.0,
            start=-0.32,
            rise=0.34,
            end=1.0,
            fall=0.3,
        )
        helpers.append(
            cloth.Helper(
                sash.name,
                sash.parent,
                Vector((0.13 * sign, -0.09, 1.095)),
                sash.fraction,
                True,
            )
        )

    def robe(v, p, w):
        side = ".L" if p.x > 0 else ".R"
        arm = "Forearm" + side
        if w.get(arm, 0) > 0:
            origin = bones[arm].head_local
            axis = bones["Hand" + side].head_local - origin
            u = (p - origin).dot(axis) / axis.length_squared
            return [("Sleeve" if u < 0.535 else "Cuff") + side]
        label = "HemFront" if p.y < 0 else "HemBack"
        return [label + ".L", label + ".R"]

    def trim(v, p, w):
        return ["Sash.L" if p.x > 0 else "Sash.R"]

    masks = {objects[n]: trim for n in names[1:]}
    masks[objects[names[0]]] = robe
    print("GNM", cloth.bind(rig, helpers, masks))
    rig["drape"] = [h.name for h in helpers]


def fit():
    # Stable mapping for split vertices, even after editing garment positions.
    for name in names + leg_names:
        obj = objects[name]
        attr = obj.data.attributes.new("v13_position", "FLOAT_VECTOR", "POINT")
        for v in obj.data.vertices:
            attr.data[v.index].vector = v.co
            if name in leg_names:
                # Concealed trouser tops must converge towards the inside of
                # the skirt and follow its hip blend as the knee rises.
                t = cloth.ramp(v.co.z, 0.485, 0.165)
                if not t:
                    continue
                sign = 1 if v.co.x > 0 else -1
                v.co.x += (0.112 * sign - v.co.x) * (0.68 * t)
                v.co.y += (0.004 - v.co.y) * (0.65 * t)
                mix = min(0.52, 0.60 * t)
                for g in v.groups:
                    g.weight *= 1 - mix
                obj.vertex_groups["Pelvis"].add([v.index], mix, "ADD")
            elif name in names[2:]:
                # Move paper and pouch together, taper the cords to their knot.
                t = cloth.ramp(1.11 - v.co.z, 0.0, 0.115)
                v.co.x -= 0.014 * t
                v.co.y -= 0.049 * t


if src != "-":
    assert len(bones) == 93
    bind()
    fit()
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
assert len(bones) == 103
data = {"bones": {}, "parts": {}}
for name in rig["drape"]:
    bone = bones[name]
    data["bones"][name] = [bone.parent.name, [list(row) for row in bone.matrix_local]]
for name in names + leg_names:
    obj = objects[name]
    vertices = []
    for v in obj.data.vertices:
        w = {
            obj.vertex_groups[g.group].name: g.weight for g in v.groups if g.weight > 0
        }
        assert len(w) <= 4 and abs(sum(w.values()) - 1) < 0.001
        orig = obj.data.attributes["v13_position"].data[v.index].vector
        vertices.append([[orig.x, orig.z, -orig.y], w, [v.co.x, v.co.z, -v.co.y]])
    data["parts"][obj.data.name] = vertices
Path(output).write_text(json.dumps(data))
