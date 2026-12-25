"""Final brushwork in the welded actors' neutral, local coordinates."""

import numpy as np

# Centre, nose tip height, depth of the alar base, nose width scale,
# mouth corner height and distance from centre (millimetres except scale).
LANDMARKS = {
    "keeper": (0, 378, 63, 1, 356, 16),
    "ferry-worker": (2, 384, 65, 0.9, 366, 14),
    "paper-artisan": (7, 382, 64, 0.72, 367, 10),
    "temple-keeper": (2, 417, 72, 1.05, 398, 16),
}


def refine(face, name):
    """Unify tiny facets around the nose and lip corners without moving vertices."""
    mesh = face.data
    cx, tip, depth, scale, lip, width = LANDMARKS[name]
    x, y, z = np.asarray([v.co[:] for v in mesh.vertices]).T * 1000
    u = abs(x - cx)
    layer = mesh.color_attributes["Pigment"]
    colors = np.asarray([v.color[:] for v in layer.data])
    rgb = colors[:, :3]
    nose = (u < 13 * scale) & (y < -(depth - 3)) & (z > tip - 8) & (z < tip + 4)
    corner = (abs(u - width) < 4) & (abs(z - lip) < 4) & (y < -55)
    # Keep the surrounding cheeks and nose bridge visibly faceted.
    for p in mesh.polygons:
        if p.material_index == 0 and any(nose[i] or corner[i] for i in p.vertices):
            p.use_smooth = True

    def stroke(mask, color):
        alpha = np.clip(mask, 0, 1)[:, None]
        rgb[:] += alpha * (np.asarray(color) - rgb)

    def dab(horizontal, height, rx, rz, slope=0):
        return np.exp(
            -(((u - horizontal) / rx) ** 2)
            - ((z - height - slope * (u - horizontal)) / rz) ** 2
        )

    # Paint one warm shadow per nostril instead of darkening each facet.
    stroke(
        nose * dab(5.5 * scale, tip - 3, 3.2 * scale, 1.8, 0.23) * 0.68,
        (0.32, 0.145, 0.070),
    )
    stroke(
        corner * (rgb[:, 0] > 0.38) * dab(width, lip, 3.4, 2.4) * 0.50,
        (0.53, 0.32, 0.21),
    )

    if name == "temple-keeper":
        # Smoky ochre under the lower lids and cheekbones. Paired warm and
        # light marks on each nasolabial fold follow the existing planes.
        skin = (
            (y < -48) & (rgb[:, 0] > 0.36) & (z > 389) & (abs(rgb[:, 0] - 0.46) > 0.001)
        )
        stroke(skin * dab(19, 431, 14, 3, 0.09) * 0.57, (0.23, 0.13, 0.085))
        stroke(skin * dab(21, 427, 11, 2.4, 0.08) * 0.42, (0.97, 0.70, 0.45))
        stroke(skin * dab(30, 410, 9, 10, 0.6) * 0.42, (0.29, 0.17, 0.11))
        stroke(skin * dab(16, 406, 6, 3.1, -1.65) * 0.58, (0.24, 0.13, 0.08))
        stroke(skin * dab(19, 406, 6, 3.1, -1.65) * 0.52, (0.94, 0.67, 0.44))
        stroke(skin * dab(19, 395, 3.5, 4, -1.1) * 0.57, (0.21, 0.13, 0.09))
        stroke(skin * dab(13, 461, 19, 2.6, 0.09) * 0.32, (0.37, 0.22, 0.15))

    layer.data.foreach_set("color", colors.astype("f").ravel())
    mesh.update()
