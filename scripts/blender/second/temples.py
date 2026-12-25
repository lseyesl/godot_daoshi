"""Fit swept temple hair to v10 head surfaces. Usage: temples.py SOURCE_ASSETS TARGET_ASSETS."""

import sys
from pathlib import Path

import numpy as np

from runtime import Asset
from skin import indices, smooth

# Tip below eye, sweep depth and width (mm), pigment in display space.
STYLES = {
    "shen-zhao": (41, 59, 24, (.19, .163, .148)),
    "keeper": (25, 61, 27, (.34, .287, .257)),
    "ferry-worker": (40, 59, 25, (.157, .125, .104)),
    "paper-artisan": (35, 56, 21, (.198, .154, .136)),
    "trader": (23, 56, 26, (.185, .136, .108)),
    "butcher": (30, 60, 26, (.185, .131, .105)),
    "elder": (18, 51, 21, (.46, .42, .39)),
    "scholar": (34, 62, 22, (.156, .134, .121)),
    "physician": (37, 59, 22, (.38, .344, .318)),
    "embroiderer": (31, 56, 20, (.165, .121, .106)),
}


def surface(vertices, triangles, sign):
    # Intersect lateral rays with the actual triangles. Keep UV seams intact.
    face = vertices[triangles]
    mask = ((sign * face[:, :, 0].max(1) > 20) & (face[:, :, 2].max(1) > -62)
            & (face[:, :, 2].min(1) < 92) & (face[:, :, 1].min(1) < 79)
            & (face[:, :, 1].max(1) > -65))
    a, b, c = face[mask].transpose(1, 0, 2)
    b, c = b - a, c - a
    det = b[:, 1] * c[:, 2] - b[:, 2] * c[:, 1]
    valid = abs(det) > 1e-6
    a, b, c, det = (x[valid] for x in (a, b, c, det))

    def cast(y, z):
        result = []
        for yy, zz in zip(np.array_split(y, 12), np.array_split(z, 12)):
            dy, dz = yy[:, None] - a[:, 1], zz[:, None] - a[:, 2]
            u = (dy * c[:, 2] - dz * c[:, 1]) / det
            v = (dz * b[:, 1] - dy * b[:, 2]) / det
            x = sign * (a[:, 0] + u * b[:, 0] + v * c[:, 0])
            result.append(
                np.where((u >= 0) & (v >= 0) & (u + v <= 1), x, 0).max(1))
        hit = np.concatenate(result)
        assert hit.min() > 18, hit.min()
        return hit

    return cast


def sweep(style, sign, cast, fine):
    length, center, width, _ = style
    # Overlapping tapered locks. The broad root tucks into the cap or crown.
    paths = [(0, 0, 1, 1, 1.5), (-.29, -8, .49, .59, 1.6),
             (.30, 6, .36, .78, 1.8)]
    if fine:
        paths = [(.44, 5, .17, 1.05, 1.65), (-.36, -6, .24, .57, 1.45)]
    points, colors, faces = [], [], []
    rows, cols = 19, 9
    for offset, tip, breadth, reach, raise_by in paths:
        start = len(points)
        t, r = np.mgrid[0:1:complex(rows), -1:1:complex(cols)].reshape(2, -1)
        y = 54 - (54 + length * reach + sign * 1.35) * t
        taper = (1 - t)**1.28
        z = center - 8 * (1 - t) - 3 * t + 13 * np.sin(t * np.pi) + sign * 1.3
        z += offset * width * (
            1 - t) + tip * t + width * breadth * r * taper * 1.07
        z += .09 * r
        arch = np.sqrt(np.maximum(0, 1 - r * r))
        lift = (raise_by + 1.35 * taper) * arch * (1 - .9 * t**5)
        lift -= 1.8 * (1 - arch) + 5 * (1 - smooth(t / .34))
        x = cast(y, z) + lift
        points.extend(np.stack([sign * x, y, z], axis=1))
        shade = .81 + .16 * arch + .13 * np.sin(12 * r + .8 * t) + .1 * np.cos(
            9 * t + 2 * r) + .20 * t**3
        colors.extend(np.tile(shade[:, None] / 1.27, (1, 3)).clip(0, 1))
        for i in range(rows - 1):
            for j in range(cols - 1):
                k = start + i * cols + j
                faces.extend([[k, k + 1, k + cols],
                              [k + cols, k + 1, k + cols + 1]])
    pos = np.asarray(points)
    tri = np.array(faces)[:, ::sign]
    a, b, c = pos[tri].transpose(1, 0, 2)
    norms = np.zeros_like(pos)
    for idx in tri.T:
        np.add.at(norms, idx, np.cross(b - a, c - a))
    norms /= np.linalg.norm(norms, axis=1)[:, None]
    assert np.isfinite(norms).all() and np.median(norms[:, 0]) * sign > 0
    return pos, norms, np.array(colors), tri


def swept_sides(cast, sign, eye):
    """Sweep from under the cap over the helix and down behind the ear, in mm."""
    from scipy.interpolate import PchipInterpolator
    rows, cols = 19, 45
    t, u = np.mgrid[0:1:19j, 0:1:45j].reshape(2, -1)
    z = -48 + u * 129
    # Follow the upper ear margin. Do not fit the hair to the protruding ear itself.
    edge = PchipInterpolator(
        [-48, -36, -18, -7, 0, 6, 18, 30, 40, 46, 53, 59, 67, 75, 81], [
            1611, 1594, 1577, 1591, 1610, 1629, 1640, 1641, 1637, 1630, 1617,
            1610, 1627, 1651, 1663
        ])
    bottom = edge(z) + .55 * np.sin(.53 * z + sign)
    y = bottom * (1 - t) + 1681 * t - eye
    # Angle the rear seam along the sweep toward the nape.
    z += (10 * np.sin(3 * t) - 6 * t +
          1.5 * np.sin(16 * t)) * (1 - smooth(u / .34))
    # Sample skull on either side of the ear, interpolating behind the cartilage.
    a = cast(y, np.minimum(z, -5))
    b = cast(y, np.maximum(z, 50))
    blend = np.clip((z + 5) / 55, 0, 1)
    radius = a * (1 - blend) + b * blend + 3.0 * np.sin(np.pi * blend)
    margin = smooth(t / .18) * smooth(
        (1 - t) / .26) * smooth(u / .18) * smooth((1 - u) / .10)
    flow = (y - .44 * z + .009 * z * z + 2 * np.sin(.07 * z + sign)) * .57
    ridge = np.sin(flow) + .48 * np.sin(2.5 * flow + .4 * sign)
    x = radius - 2.8 + margin * (6.35 + .33 * ridge - 1.1 * smooth(
        (z - 48) / 18))
    pos = np.stack([sign * x, y, z], axis=1)
    tone = .76 + .082 * ridge + .05 * np.cos(flow * .4) - .11 * (1 - margin)
    rear = 1 - smooth((z + 33) / 37)
    tone *= 1 - .32 * rear - .10 * smooth((y - 20) / 15)
    col = np.tile(tone[:, None], (1, 3)).clip(.35, 1.)
    col[:, 2] += .11 * rear
    col[:, 1] += .035 * rear
    faces = []
    for i in range(rows - 1):
        for j in range(cols - 1):
            q = i * cols + j
            faces.extend([[q, q + cols, q + 1],
                          [q + 1, q + cols, q + cols + 1]])
    tri = np.asarray(faces)[:, ::sign]
    a, b, c = pos[tri].transpose(1, 0, 2)
    n = np.zeros_like(pos)
    for idx in tri.T:
        np.add.at(n, idx, np.cross(b - a, c - a))
    n /= np.linalg.norm(n, axis=1)[:, None]
    return pos, n, col, tri, np.stack([t, u], axis=1)


def fit(asset, key):
    meshes = asset.doc["meshes"]
    body = next(m for m in meshes if m["name"] == "Body")
    head = body["primitives"][0]
    patch = body["primitives"][-1]
    assert asset.doc["materials"][
        patch["material"]]["name"] == "Temple and ear"
    eyes = next(p for p in body["primitives"]
                if asset.doc["materials"][p["material"]]["name"] == "Hands")
    xyz = asset.array(eyes["attributes"]["POSITION"])
    eye = np.median(xyz[abs(xyz[:, 0]) < .12, 1])
    origin = [0, eye, 0]
    skin = (asset.array(head["attributes"]["POSITION"]) - origin) * 1000
    tri = np.concatenate([asset.array(p["indices"])
                          for p in (head, patch)]).reshape(-1, 3)
    # Blend the base into the existing temple pigment. Keep the ear rim,
    # cheek, eyes and all expression offsets unchanged.
    x, y, z = skin.T
    _, center, width, tone = STYLES[key]
    weight = smooth((y + 14) / 44) * smooth((59 - y) / 18)
    weight *= smooth((abs(x) - 38) / 15) * smooth((z - 33) / 12)
    weight *= smooth((width + 7 - abs(z - center - 6)) / 14)
    attr = patch["attributes"]["COLOR_0"]
    rgb = asset.array(attr)
    asset.replace(
        attr, rgb + (np.array(tone) - rgb) * weight[:, None] *
        (.16 if key == "shen-zhao" else .92))
    joint = asset.joints.index(
        next(i for name, i in asset.by_name.items() if name.lower() == "head"))
    mat = len(asset.doc["materials"])
    asset.doc["materials"].append(
        dict(
            name="Loose hair",
            doubleSided=True,
            pbrMetallicRoughness=dict(
                metallicFactor=0,
                roughnessFactor=.94,
                baseColorFactor=[
                    *(((np.array(STYLES[key][3]) * 1.27 + .055) / 1.055)**2.4),
                    1.
                ])))
    locks = [
        m for m in meshes if m["name"].startswith(("Temple lock", "Wisp"))
    ]
    assert len(locks) in (0, 4)
    for sign in (-1, 1):
        cast = surface(skin, tri, sign)
        for fine in ([False, True] if locks else [False]):
            pos, norm, col, faces = sweep(STYLES[key], sign, cast, fine)
            grid = np.mgrid[0:1:19j, 0:1:9j].reshape(2, -1).T
            uv = np.tile(grid, (len(pos) // len(grid), 1))
            if not fine:
                # Fit the same sweep to each skull using the eye plane and depth.
                relative = np.median(xyz[abs(xyz[:, 0]) < .12, 2]) * 1000 / 112
                scale = 1. if key == "shen-zhao" else float(relative)

                def scaled_cast(y, z):
                    return cast(y * scale, z * scale) / scale

                shell, normals, colors, triangles, coords = swept_sides(
                    scaled_cast, sign,
                    eye * 1000 if key == "shen-zhao" else 1633.)
                shell *= scale
                faces = np.vstack([faces, triangles + len(pos)])
                pos = np.vstack([pos, shell])
                norm = np.vstack([norm, normals])
                col = np.vstack([col, colors])
                uv = np.vstack([uv, coords])
            pos = pos / 1000 + origin
            idx = asset.add(pos, "VEC3")
            asset.doc["accessors"][idx].update(min=pos.min(0).tolist(),
                                               max=pos.max(0).tolist())
            joints = np.zeros((len(pos), 4), dtype="<u2")
            joints[:, 0] = joint
            views = asset.doc["bufferViews"]
            views.append(
                dict(buffer=0,
                     byteOffset=len(asset.data),
                     byteLength=joints.nbytes,
                     target=34962))
            asset.data.extend(joints.tobytes())
            j = len(asset.doc["accessors"])
            asset.doc["accessors"].append(
                dict(bufferView=len(views) - 1,
                     componentType=5123,
                     count=len(pos),
                     type="VEC4"))

            attrs = dict(POSITION=idx,
                         TEXCOORD_0=asset.add(uv, "VEC2"),
                         NORMAL=asset.add(norm, "VEC3"),
                         COLOR_0=asset.add(col, "VEC3"),
                         JOINTS_0=j,
                         WEIGHTS_0=asset.add(
                             np.tile([1, 0, 0, 0], (len(pos), 1)), "VEC4"))
            prim = dict(attributes=attrs,
                        indices=indices(asset, faces),
                        material=mat)
            if locks:
                name = ("Wisp" if fine else "Temple lock") + (".001" if sign
                                                              > 0 else "")
                mesh = next(m for m in locks if m["name"] == name)
                mesh["primitives"] = [prim]
            else:
                mesh = next(m for m in meshes
                            if m["name"] in ("Hair crown", "Cap"))
                mesh["primitives"].append(prim)


if __name__ == "__main__":
    src, dst = map(Path, sys.argv[1:])
    assert src.resolve() != dst.resolve()
    for key in STYLES:
        file, = [
            f for f in src.rglob(key + ".glb") if f.parent.name != "spirits"
        ]
        asset = Asset(file)
        fit(asset, key)
        asset.save(dst / file.relative_to(src))
        print(key, flush=True)
