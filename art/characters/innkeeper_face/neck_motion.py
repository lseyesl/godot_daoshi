"""Smooth the head's influence near the welded neckline in rig coordinates."""


def refine(face, name):
    """Apply once, immediately after stitch. All offsets are in metres."""
    m = face.data
    seam = m.attributes["Neck seam"].data
    head = face.vertex_groups["head"]
    neck = face.vertex_groups["neck"]
    pivot = face.find_armature().data.bones["head"].head_local.z
    skin = {i for p in m.polygons if p.material_index == 0 for i in p.vertices}
    for i in skin:
        v = m.vertices[i]
        _, y, z = v.co
        # Move both stationary rings identically in Basis and every target.
        # On the worker, let the front of the collar follow the jaw slightly.
        # Transfer only between head and neck to retain the chest contribution.
        if seam[i].value == 1:
            if name == "ferry-worker" and y < -0.018:
                t = min(1.0, (-y - 0.018) / 0.012)
                v.co.y += t * 0.0025
                for key in m.shape_keys.key_blocks:
                    key.data[i].co = v.co
                h, n = [
                    sum(g.weight for g in v.groups if g.group == group.index)
                    for group in (head, neck)
                ]
                delta = (0.48 - h) * t
                head.add([i], h + delta, "REPLACE")
                neck.add([i], n - delta, "REPLACE")
            continue
        # Give the underside of the jaw clearance at full opening.
        if seam[i].value == 2 and name in ("ferry-worker", "paper-artisan", "keeper"):
            amount = max(0.0, min(1.0, (-y - 0.006) / 0.016))
            drop = 0.0046 if name == "ferry-worker" else 0.0016
            if name == "ferry-worker":
                v.co.y += amount * max(0.0, -y - 0.029) * 0.45
            v.co.z -= amount * drop
            for key in m.shape_keys.key_blocks:
                key.data[i].co = v.co
        # A weight jump across even a short seam edge folds it on yaw.
        # Use original rest height for both the upper ring and its neighbours.
        height = z - pivot
        if height > 0.023:
            continue
        amount = min(1.0, max(0.3, 0.69 + 17 * height + max(0.0, -y - 0.032) * 11))
        head.add([i], amount, "REPLACE")
        neck.add([i], 1 - amount, "REPLACE")
    m.update()
