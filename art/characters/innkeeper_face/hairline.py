"""Seat the textured hair returns inside the animated scalp."""

import numpy as np


def refine(face, name):
    if name == "temple-keeper":
        return set()
    mesh = face.data
    pos = np.array([v.co[:] for v in mesh.vertices])
    motion = np.zeros_like(pos)
    atlas = [p for p in mesh.polygons if p.material_index == 1]
    if name == "keeper":
        # Taper the original rear hair shell against the narrower GNM nape.
        ids = sorted({i for p in atlas for i in p.vertices})
        _, y, z = pos[ids].T
        strength = (
            np.clip((y - 0.008) / 0.020, 0, 1)
            * np.clip((0.395 - z) / 0.027, 0, 1)
            * (z > 0.352)
        )
        motion[ids, 1] = -0.011 * strength
        motion[ids, 2] = 0.003 * strength
    else:
        uv = mesh.uv_layers.active.data
        # Dark hair swatches from the original face and temple atlases.
        swatch = np.array((0.545, 0.982) if name == "paper-artisan" else (0.685, 0.850))
        offsets = np.array([(-1, 1), (1, 1), (1, -1), (-1, -1)]) * 0.00065
        # open_rig folds each cut edge into a quad, copying UVs in ABBA
        # order. Pull its inner edge toward the skull without moving the fringe.
        for p in atlas:
            if (
                len(p.vertices) != 4
                or p.center.y > -0.015
                or not 0.395 < p.center.z < 0.460
            ):
                continue
            coords = [tuple(uv[i].uv) for i in p.loop_indices]
            if coords[:2] != coords[2:][::-1]:
                continue
            a, b, c, d = p.vertices
            for outer, inner in ((a, d), (b, c)):
                _, y, z = pos[outer]
                strength = np.clip((-y - 0.015) / 0.018, 0, 1) * np.clip(
                    (0.46 - z) / 0.018, 0, 1
                )
                motion[inner] = (
                    (np.array([0.003, -0.012, 0.408]) - pos[inner]) * 0.40 * strength
                )
            for j, offset in zip(p.loop_indices, offsets):
                uv[j].uv = swatch + offset

        # Retire skin texels caught on the outside of the cut hairline.
        image = next(
            n.image for n in mesh.materials[1].node_tree.nodes if n.type == "TEX_IMAGE"
        )
        w, h = image.size
        pixels = np.empty((h, w, 4), dtype="f")
        image.pixels.foreach_get(pixels.ravel())
        for p in atlas:
            if (
                abs(p.center.x) > 0.042
                or p.center.y > -0.035
                or not 0.421 < p.center.z < 0.455
            ):
                continue
            for j in p.loop_indices:
                u, v = uv[j].uv
                if pixels[int(h * v) % h, int(w * u) % w, 0] > 0.51:
                    for k, offset in zip(p.loop_indices, offsets):
                        uv[k].uv = swatch + offset
                    break
    ids = np.flatnonzero(motion.any(axis=1)).tolist()
    if any(mesh.attributes["Neck seam"].data[i].value for i in ids):
        raise ValueError("Hair fit reached the neck seam")
    for key in mesh.shape_keys.key_blocks:
        for i in ids:
            key.data[i].co = np.array(key.data[i].co[:]) + motion[i]
    for i in ids:
        mesh.vertices[i].co = pos[i] + motion[i]
    mesh.update()
    return set()
