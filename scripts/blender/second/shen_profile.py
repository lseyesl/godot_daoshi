"""Repair Shen Zhao's v10 side projection and chin tuft without rebinding the head."""
import numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

from skin import indices, smooth


def repair(asset):
    body = next(m for m in asset.doc["meshes"] if m["name"] == "Body")
    front, side = body["primitives"][0], body["primitives"][-1]
    attr = front["attributes"]
    v = asset.array(attr["POSITION"]) * 1000.
    n = asset.array(attr["NORMAL"])
    pigment = side["attributes"]["COLOR_0"]
    rgb = asset.array(pigment)
    f, s = [asset.array(p["indices"]).reshape(-1, 3) for p in (front, side)]
    tri = np.vstack([f, s])
    unique, ids = np.unique(v, axis=0, return_inverse=True)
    ids = ids.ravel()
    i = ids[tri].ravel()
    j = ids[tri[:, [1, 2, 0]]].ravel()
    count, groups = connected_components(coo_matrix((np.ones(len(i)), (i, j)),
                                                    shape=(len(unique), ) * 2),
                                         directed=False)
    assert count == 2
    tuft = groups[ids] == np.argmin(np.bincount(groups))
    assert len(np.unique(ids[tuft])) == 64
    # Fade out the baked hair shadow on the anatomical right cheek using
    # the corresponding clean skin on the left. Preserve eye and mouth UVs.
    x, y, z = v.T.copy()
    fade = smooth((-x - 35) / 13) * smooth((y - 1530) / 26) * smooth(
        (1662 - y) / 29)
    fade *= smooth((z - 45) / 28) * smooth((117 - z) / 17)
    fade[tuft] = 0
    mirror = cKDTree(v).query(v * [-1, 1, 1])[1]
    rgb += (rgb[mirror] - rgb) * fade[:, None]
    # Feather both temples into the roots. Only tint skin in front of the pinna.
    shade = smooth((y - 1627) / 33) * smooth((1670 - y) / 24) * smooth(
        (abs(x) - 43) / 12)
    shade *= smooth((z - 35) / 14) * smooth((98 - z) / 21)
    rgb += (np.array([.205, .17, .15]) - rgb) * shade[:, None] * .35
    # Keep all original jaw morph deltas. Embed the top ring in chin skin,
    # curve under the jaw and taper toward the neck, without sampling the robe.
    for row, (height, cx, cz, width,
              depth) in zip(sorted(np.unique(y[tuft]), reverse=True),
                            [(1552, 0, 118, 15, 11), (1534, 0, 116, 17, 14),
                             (1514, 1, 112, 10, 9), (1500, 2, 108, .7, .9)]):
        mask = tuft & (y == row)

        def unit(q):
            return (q - q.min()) * 2 / np.ptp(q) - 1

        dx = unit(x[mask])
        dz = unit(z[mask])
        a = np.arctan2(dx, dz)
        grain = .90 + .13 * np.sin(7 * a) + .08 * np.cos(5 * a)
        v[mask, 0] = cx + width * dx
        v[mask, 1] = height + np.cos(a) * 1.3
        v[mask, 2] = cz + depth * dz
        rgb[mask] = grain[:, None] * [.185, .147, .122]
    tuft_faces = tri[tuft[tri].all(1)]
    a, b, c = v[tuft_faces].transpose(1, 0, 2)
    normals = np.zeros_like(unique)
    for idx in tuft_faces.T:
        np.add.at(normals, ids[idx], np.cross(b - a, c - a))
    normal = normals[ids[tuft]]
    n[tuft] = normal / np.linalg.norm(normal, axis=1)[:, None]
    asset.replace(attr["NORMAL"], n)
    original = asset.array(attr["POSITION"])
    original[tuft] = v[tuft] * .001
    asset.replace(attr["POSITION"], original)
    asset.replace(pigment, rgb)
    select = (tuft | (fade > .001) | (shade > .001))[f].any(1)
    front["indices"] = indices(asset, f[~select])
    side["indices"] = indices(asset, np.vstack([s, f[select]]))

    # The original front projection also painted a stationary, triangular
    # duplicate of the beard across the throat. Keep collar and lapel UVs.
    for m in asset.doc["meshes"]:
        if m["name"] not in ("Body", "Coat facing", "Tailored_shen-zhao"):
            continue
        t = m["primitives"][0]["attributes"]
        px, py, pz = asset.array(t["POSITION"]).T * 1000
        uv = asset.array(t["TEXCOORD_0"])
        row = uv[:, 1] * 1024
        influence = smooth((31 - abs(px)) / 15) * smooth(
            (1542 - py) / 13) * smooth((110 - pz) / 17)
        influence *= smooth((pz - 10) / 22) * smooth((py - 1465) / 23)
        uv[:, 1] += influence * np.maximum(174 - row, 0) * .67 / 1024
        uv[:, 0] += influence * smooth((176 - row) / 19) * 6. / 1536
        # Retain submental shade after removing the painted goatee.
        if "COLOR_0" in t:
            values = asset.array(t["COLOR_0"])
            values[:, :3] *= (1 - .25 * influence * smooth(
                (py - 1470) / 55))[:, None]
            asset.replace(t["COLOR_0"], values)
        asset.replace(t["TEXCOORD_0"], uv)
    beard(asset, body, front, side, np.flatnonzero(tuft)[0])


def beard(asset, body, front, side, anchor):
    # Curved, overlapping tufts from below the lip to the base of the chin.
    verts, faces, colors = [], [], []
    for k in range(-8, 9):
        start = len(verts)
        q = k / 8
        t, theta = np.mgrid[0:1:10j, 0:2 * np.pi:8j].reshape(2, -1)
        reach = 65 - 26 * abs(q)**1.45 + 4 * np.cos(k * 4.1)
        x = q * (16 + 6 * np.sin(np.pi * t)) * (
            1 - .55 * t) + 2 * t + 1.2 * np.sin(k + t * 5)
        y = 1562 - 7 * abs(q) - reach * t
        z = 130 - 8 * q * q - 7 * (1 - smooth(t / .22)) + 3 * np.sin(
            5 * t) - 15 * t * t + 1.8 * np.sin(3 * k + t * 4)
        radius = (1 - t)**.7 * (1.35 + 1.86 * np.sin(np.pi * t)) + .055
        verts.extend(
            np.stack(
                [x + radius * np.sin(theta), y, z + radius * np.cos(theta)],
                axis=1))
        tone = (1 + .14 * np.cos(k * 7.4) + .12 * np.cos(3 * theta) +
                .1 * np.sin(t * 10 + k))
        colors.extend(tone[:, None] * [.228, .192, .165] +
                      (1 - smooth(t / .38))[:, None] * [.115, .083, .062])
        for row in range(9):
            for col in range(7):
                j = start + row * 8 + col
                faces.extend([[j, j + 8, j + 1], [j + 1, j + 8, j + 9]])
    pos = np.asarray(verts) * .001
    tri = np.asarray(faces)
    a, b, c = pos[tri].transpose(1, 0, 2)
    n = np.zeros_like(pos)
    for col in tri.T:
        np.add.at(n, col, np.cross(b - a, c - a))
    n /= np.linalg.norm(n, axis=1)[:, None]
    assert np.isfinite(n).all()

    def add(x):
        i = asset.add(x, "VEC3")
        asset.doc["accessors"][i].update(min=x.min(0).tolist(),
                                         max=x.max(0).tolist())
        return i

    attr = front["attributes"]
    j = asset.array(attr["JOINTS_0"])[anchor]
    joints = np.tile(j.astype("<u2"), (len(pos), 1))
    views = asset.doc["bufferViews"]
    views.append(
        dict(buffer=0,
             byteOffset=len(asset.data),
             byteLength=joints.nbytes,
             target=34962))
    asset.data.extend(joints.tobytes())
    idx = len(asset.doc["accessors"])
    asset.doc["accessors"].append(
        dict(bufferView=len(views) - 1,
             componentType=5123,
             count=len(pos),
             type="VEC4"))
    weights = np.tile(asset.array(attr["WEIGHTS_0"])[anchor], (len(pos), 1))
    uv = np.tile(np.stack([theta / (2 * np.pi), t], axis=1), (17, 1))
    attrs = dict(POSITION=add(pos),
                 TEXCOORD_0=asset.add(uv, "VEC2"),
                 NORMAL=asset.add(n, "VEC3"),
                 COLOR_0=asset.add(colors, "VEC3"),
                 JOINTS_0=idx,
                 WEIGHTS_0=asset.add(weights, "VEC4"))
    targets = []
    zero = add(np.zeros_like(pos))
    for target in front["targets"]:
        entry = asset.doc["accessors"][target["POSITION"]]
        if "sparse" in entry:
            sparse = entry["sparse"]

            def data(part, dtype, size):
                item = sparse[part]
                start = views[item["bufferView"]].get(
                    "byteOffset", 0) + item.get("byteOffset", 0)
                return np.frombuffer(asset.data,
                                     dtype,
                                     count=size * sparse["count"],
                                     offset=start).copy()

            rows = data("indices", {
                5121: "u1",
                5123: "<u2",
                5125: "<u4"
            }[sparse["indices"]["componentType"]], 1)
            match = np.flatnonzero(rows == anchor)
            follow = data("values", "<f4", 3).reshape(
                -1, 3)[match[0]] if len(match) else np.zeros(3)
        elif "bufferView" in entry:
            follow = asset.array(target["POSITION"])[anchor]
        else:
            follow = np.zeros(3)
        targets.append(
            dict(POSITION=add(np.tile(follow, (len(pos), 1))), NORMAL=zero))
    body["primitives"].append(
        dict(attributes=attrs,
             indices=indices(asset, tri),
             material=side["material"],
             targets=targets))


if __name__ == "__main__":
    import sys
    from pathlib import Path
    from runtime import Asset
    from temples import fit

    source, target = map(Path, sys.argv[1:])
    assert source.resolve() != target.resolve()
    asset = Asset(source)
    fit(asset, "shen-zhao")
    repair(asset)
    asset.save(target)
