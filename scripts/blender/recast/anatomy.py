"""Fit the GNM V4 snapshot to the game's rest joints, retaining game bone names."""

import numpy as np
from mathutils import Vector
from studio import B, w


def axes(x):
    return x[:, [0, 2, 1]] * [1, -1, 1]


def fit(rig, j, name):
    data = np.load(w / "body.npz")
    p = axes(data["bind"])
    src = axes(data["joints"])
    weights = data["weights"]
    height = (j["neck"].z - j["foot.l"].z) / 1.32
    labels = {b.name.lower().replace("_", ""): b.name for b in rig.data.bones}
    mapped = np.zeros_like(p)
    groups = {}

    def segment(i, k, a, b, key, ids, rad=1.0):
        weight = weights[ids].sum(axis=0)
        u = Vector(src[k] - src[i])
        v = b - a
        rotation = np.array(u.rotation_difference(v).to_matrix())
        offset = p - src[i]
        t = (offset @ np.array(u)) / u.length_squared
        target = (
            np.array(a)
            + t[:, None] * np.array(v)
            + (offset - t[:, None] * np.array(u)) @ rotation.T * height * rad
        )
        mapped[:] += weight[:, None] * target
        groups.setdefault(labels[key], np.zeros(len(p)))[:] += weight

    for i, k, a, b, key, ids in [
        (0, 1, "pelvis", "spine", "pelvis", [0]),
        (1, 3, "spine", "chest", "spine", [1, 2]),
        (3, 4, "chest", "neck", "chest", [3]),
        (4, 5, "neck", "head", "neck", [4]),
        (4, 5, "neck", "head", "head", [5, 6, 7]),
    ]:
        segment(i, k, j[a], j[b], key, ids)
    for n, side in enumerate((".r", ".l")):
        s = 8 + 24 * n
        leg = 56 + 4 * n
        t = 3 * n

        def bone(key):
            return j[key + side]

        for i, k, a, b, ids in [
            (s, s + 1, "clavicle", "upperarm", [s]),
            (s + 1, s + 2, "upperarm", "forearm", [s + 1, 76 + t, 77 + t, 78 + t]),
            (s + 2, s + 3, "forearm", "hand", [s + 2, 82 + t, 83 + t, 84 + t]),
            (leg, leg + 1, "thigh", "shin", [leg, 64 + t, 65 + t, 66 + t]),
            (leg + 1, leg + 2, "shin", "foot", [leg + 1, 70 + t, 71 + t, 72 + t]),
            (leg + 2, leg + 3, "foot", "toes", [leg + 2, leg + 3]),
        ]:
            segment(i, k, bone(a), bone(b), a + side, ids, 0.9)
        wrist = bone("hand")
        direction = (
            j.get(
                "fingers" + side,
                wrist + Vector(((-1 if not n else 1) * 0.014, -0.008, -0.09)),
            )
            - wrist
        )
        end = wrist + direction.normalized() * 0.084 * height
        segment(
            s + 3, s + 12, wrist, end, "hand" + side, list(range(s + 3, s + 24)), 1.06
        )
        # Curl the distal phalanges inward. Props stay on the original hand sockets.
        grasp = (
            side == ".r"
            and name in ("elder", "trader", "scholar")
            or side == ".l"
            and name in ("butcher", "embroiderer")
        )
        hand = groups[labels["hand" + side]] > 0.55
        bend = np.clip((wrist.z - mapped[hand, 2]) / height - 0.074, 0, 0.105)
        mapped[hand, 0] += (
            (1 if n == 0 else -1) * height * bend**2 * (6 if grasp else 2.8)
        )
        mapped[hand, 2] += height * bend**2 * (6 if grasp else 1)
    assert np.max(abs(sum(groups.values()) - 1)) < 0.001
    mesh = B.data.meshes.new("GNM V4 fitted")
    mesh.from_pydata(mapped.tolist(), [], data["quads"].tolist())
    mesh.update()
    obj = B.data.objects.new("GNM Body", mesh)
    B.context.collection.objects.link(obj)
    mat = B.data.materials.new("Warm skin")
    mat.diffuse_color = (
        (0.47, 0.27, 0.16, 1) if name == "shen-zhao" else (0.49, 0.34, 0.23, 1)
    )
    mat.use_nodes = True
    mat.node_tree.nodes.get("Principled BSDF").inputs[
        0
    ].default_value = mat.diffuse_color
    mesh.materials.append(mat)
    for key, values in groups.items():
        group = obj.vertex_groups.new(name=key)
        for idx in np.flatnonzero(values > 0.0001):
            group.add([int(idx)], float(values[idx]), "REPLACE")
    obj.modifiers.new("Game skin", "ARMATURE").object = rig
    obj["source"] = str(data["source"])
    # Keep full anatomy editable. Only expose arms distal to the sleeve lining.
    mask = obj.vertex_groups.new(name="Exposed")
    keep = []
    for side in (".l", ".r"):
        a = j["hand" + side]
        u = (j["forearm" + side] - a).normalized()
        ids = np.flatnonzero(
            ((mapped - np.array(a)) @ np.array(u) < 0.132 * height)
            & ((groups[labels["forearm" + side]] + groups[labels["hand" + side]]) > 0.8)
        )
        keep.extend(ids.tolist())
    mask.add(keep, 1, "REPLACE")
    obj.modifiers.new("Under clothing", "MASK").vertex_group = mask.name
    return obj
