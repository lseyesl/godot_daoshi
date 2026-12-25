"""Rest-space character drawing in millimetres. Keep the neck and all shared edges fixed."""

import numpy as np
from painted_planes import surface_groups

# brow tilt, arch, weight, eye tilt, eye opening, nose width, mouth width, smile
FEATURES = {
    "scholar": (1.8, 2.6, 0.65, 1.3, 1.14, 0.83, 0.90, 0.75),
    "physician": (-2.8, 2.5, 1.0, -0.65, 1.27, 0.86, 0.95, -0.45),
    "butcher": (6.0, 0.4, 1.37, 0.75, 1.08, 1.32, 1.18, -0.95),
    "elder": (-6.0, 1.3, 0.9, -1.65, 1.04, 1.12, 0.95, -1.8),
    "trader": (3.0, 2.0, 1.0, 1.45, 1.54, 1.18, 1.17, 2.1),
    "embroiderer": (1.0, 3.1, 0.76, 1.65, 1.24, 0.84, 0.91, 1.9),
}


def draw(face, role, eye, cx):
    m = face.data
    groups = surface_groups(m)
    pos = np.array([v.co[:] for v in m.vertices]) * 1000
    x, y, z = pos.T
    u = x - cx
    a = abs(u)
    lip = 365 if role in ("butcher", "scholar") else 366
    slope, arch, weight, tilt, opening, nose, mouth, smile = FEATURES[role]
    front = np.clip((-y - 31) / 17, 0, 1) * (groups != 0)
    dx, dy, dz = np.zeros_like(pos.T)

    def wash(x, z, w, h):
        return np.exp(-((x / w) ** 2 + (z / h) ** 2))

    # The lids, inner eyes and mouth parts share one local displacement field.
    def lid_shift(vertices):
        lateral = abs(vertices[:, 0] - cx) - 17
        vertical = vertices[:, 2] - eye
        return wash(lateral, vertical, 13, 8) * (
            vertical * (opening - 1) + tilt * lateral / 9
        )

    dz += lid_shift(pos)
    nose_area = wash(u, z - 380, 10, 8)
    dx += (nose - 1) * u * nose_area
    dy += (
        dict(physician=-2.4, elder=-2.0, embroiderer=1.4, trader=0.7).get(role, 0)
        * nose_area
    )
    lips = wash(a - 10, z - lip, 13, 6)
    dx += lips * (mouth - 1) * u
    dz += lips * smile * np.clip(a / 12, 0, 1)
    t = np.clip((a - 7) / 24, 0, 1)
    curved = slope * (t - 0.5) + 4 * t * (1 - t) * arch
    brow = groups == 2
    dz[brow] = curved[brow] + (weight - 1) * (z[brow] - eye - 15)
    dy[brow] -= 0.55
    if role in ("physician", "trader"):
        dz += curved * wash(a - 19, z - eye - 12, 17, 5)
    delta = (np.stack([dx, dy, dz], axis=1) * front[:, None] / 1000).astype("f")
    buf = np.empty_like(delta)
    for key in m.shape_keys.key_blocks:
        key.data.foreach_get("co", buf.ravel())
        # Re-evaluate the field at each posed lid. A fixed rest offset would
        # push a closed eyelid apart when increasing the neutral opening.
        posed = buf + delta
        posed[:, 2] += (lid_shift(buf * 1000) - lid_shift(pos)) * front / 1000
        key.data.foreach_set("co", posed.ravel())
    m.vertices.foreach_set("co", (pos / 1000 + delta).astype("f").ravel())
    m.update()

    layer = m.color_attributes["Pigment"]
    colors = np.empty((len(m.loops), 4), "f")
    layer.data.foreach_get("color", colors.ravel())
    idx = np.empty(len(m.loops), "i")
    m.loops.foreach_get("vertex_index", idx)
    rgb = colors[:, :3]
    strength = front * (groups == 1)
    skin = strength[idx] * np.clip((rgb[:, 0] - 0.16) / 0.23, 0, 1)

    def glaze(field, color):
        rgb[:] *= 1 + (field[idx] * skin)[:, None] * (np.array(color) - 1)

    if role in ("elder", "physician"):
        for d in (7, 11):
            glaze(
                wash(a - 24, z - eye + d - 0.18 * (a - 20), 13, 1.6), (0.78, 0.71, 0.68)
            )
        glaze(wash(a - 15 - 0.28 * (375 - z), z - 368, 2.3, 11), (0.75, 0.69, 0.64))
        glaze(wash(u, z - 420 - abs(u) * 0.06, 24, 1.6), (0.68, 0.61, 0.55))
        if role == "physician":
            grey = (
                (strength[idx] > 0.4)
                & (z[idx] < 363)
                & (rgb[:, 0] < 0.24)
                & (a[idx] < 20)
            )
            rgb[grey] = [0.50, 0.44, 0.36]
    if role == "butcher":
        glaze(wash(a - 20, z - 386, 16, 10), (1.01, 0.87, 0.83))
        glaze(wash(u, z - 351, 29, 11), (0.5, 0.53, 0.6))
        glaze(wash(u + 23 + 0.29 * (z - 391), z - 391, 1.6, 13), (0.56, 0.31, 0.29))
    if role == "scholar":
        glaze(wash(u, z - 393, 30, 45), (1.09, 1.17, 1.22))
        glaze(wash(a - 17, z - eye + 6, 11, 3), (0.7, 0.68, 0.74))
    if role in ("trader", "embroiderer"):
        glaze(wash(a - 23, z - eye + 11, 13, 6), (1.035, 0.93, 0.91))
        glaze(wash(u, z - lip, 11, 2.9), (1.08, 0.75, 0.76))
        glaze(
            wash(
                u - (23 if role == "trader" else -21),
                z - (377 if role == "trader" else 389),
                2.2,
                2.1,
            ),
            (0.56, 0.43, 0.40),
        )
    if brow.any():
        rgb[brow[idx]] = dict(
            scholar=(0.20, 0.15, 0.13),
            butcher=(0.135, 0.094, 0.082),
            elder=(0.37, 0.32, 0.29),
            embroiderer=(0.26, 0.16, 0.14),
        )[role]
    layer.data.foreach_set("color", colors.ravel())
