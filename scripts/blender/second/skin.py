"""Calibrate v09 GLBs for the town's Compatibility renderer. Run once on a clean v09 tree."""
import copy
import io
from pathlib import Path
import sys

import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree

from runtime import Asset, HEIGHT


def smooth(x):
    x = np.clip(x, 0., 1.)
    return x * x * (3 - 2 * x)


def face_rgb(asset, attr):
    # Read the actual portrait texels, not the hands or the clothing swatches.
    view = asset.doc["bufferViews"][asset.doc["images"][0]["bufferView"]]
    start = view["byteOffset"]
    with Image.open(io.BytesIO(asset.data[start:start +
                                          view["byteLength"]])) as im:
        rgb = np.asarray(im.convert("RGB"), float) / 255.
    u, v = asset.array(attr["TEXCOORD_0"]).T
    h, w = rgb.shape[:2]
    return rgb, rgb[(v * h).astype(int) % h, (u * w).astype(int) % w]


def hands(asset, attr, skin, arm):
    pos = asset.array(attr["POSITION"])
    rgb = asset.array(attr["COLOR_0"])
    # Eyes share this material. Never change their colours or the material flag.
    original = rgb[arm]**(1 / 1.84)
    original = 1.055 * original**(1 / 2.4) - .055
    chroma = original - np.median(original, axis=0)
    joints = [
        asset.frame[j][:3, 3] for name, j in asset.by_name.items()
        if "_hand_" in name and name.endswith(("_1", "_2", "_3"))
    ]
    distance = cKDTree(joints).query(pos[arm])[0]
    knuckle = np.exp(-(distance / .012)**2)[:, None]
    rgb[arm] = np.clip(
        skin * .985 + 1.05 * chroma + knuckle * [.022, -.023, -.026] +
        .012 * np.sin(pos[arm, 1:2] * 310 + pos[arm, 0:1] * 148), 0, 1)
    for sign in (-1, 1):
        mask = arm & (pos[:, 0] * sign > 0)
        assert np.max(abs(np.median(rgb[mask], axis=0) - skin)) < .045
    assert np.array_equal(rgb[~arm], asset.array(attr["COLOR_0"])[~arm])
    asset.replace(attr["COLOR_0"], rgb)
    assert np.max(abs(np.median(rgb[arm], axis=0) - skin)) < .04


def indices(asset, values):
    raw = values.astype("<u2").tobytes()
    data = asset.data
    views = asset.doc["bufferViews"]
    views.append(
        dict(buffer=0, byteOffset=len(data), byteLength=len(raw),
             target=34963))
    data.extend(raw + bytes(-len(raw) % 4))
    accessors = asset.doc["accessors"]
    accessors.append(
        dict(bufferView=len(views) - 1,
             componentType=5123,
             count=values.size,
             type="SCALAR"))
    return len(accessors) - 1


def profile(asset, mesh, face, eye, skin, key, pixels, atlas):
    attr = face["attributes"]
    pos = asset.array(attr["POSITION"])
    tri = asset.array(face["indices"]).reshape(-1, 3)
    # Trace over the ear rather than through the gap behind its rim. Weld UV seams
    # only for distance calculations. Keep the original morphs and skin weights.
    unique, inverse = np.unique(pos, axis=0, return_inverse=True)
    inverse = inverse.ravel()
    edges = np.unique(np.sort(np.vstack(
        [tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]),
                              axis=1),
                      axis=0)
    i, j = np.unique(inverse[edges], axis=0).T
    graph = coo_matrix((np.linalg.norm(unique[i] - unique[j], axis=1), (i, j)),
                       shape=(len(unique), ) * 2)
    x, y, z = pos.T.copy()
    dy = y - eye[1]
    region = (abs(dy + .014) < .023) & (abs(z - .012) < .021)
    seeds = [
        inverse[np.argmax(np.where(region, sign * x, -1))] for sign in (-1, 1)
    ]
    dist = dijkstra(graph.tocsr(),
                    directed=False,
                    indices=seeds,
                    min_only=True)[inverse]
    ear = smooth((.073 - dist) / .034)
    lift = {
        "temple-keeper": .013,
        "keeper": .010,
        "elder": .007
    }.get(key, .009)
    forward = {"keeper": .011, "butcher": .010, "trader": .010}.get(key, .008)
    pos[:, 1] += lift * ear
    pos[:, 2] += forward * ear
    pos[:,
        0] += np.sign(x) * ear * (.004 if key in ("paper-artisan", "physician",
                                                  "embroiderer") else .001)
    asset.replace(attr["POSITION"], pos)
    n = asset.array(attr["NORMAL"])
    a, b, c = pos[tri].transpose(1, 0, 2)
    normals = np.zeros_like(unique)
    for col in tri.T:
        np.add.at(normals, inverse[col], np.cross(b - a, c - a))
    norms = normals[inverse]
    use = (dist < .085) & (np.linalg.norm(norms, axis=1) > 1e-10)
    n[use] = norms[use] / np.linalg.norm(norms[use], axis=1)[:, None]
    asset.replace(attr["NORMAL"], n)
    # Front/rear UV projection stretches the painted ear across the temple.
    # Use continuous vertex pigment over this patch and fade into the portrait.
    weight = smooth((z + .058) / .041) * smooth((eye[2] * .83 - z) / .032)
    weight *= smooth((dy + .094) / .036) * smooth((.052 - dy) / .035) * smooth(
        (abs(x) - .032) / .024)
    weight = np.maximum(weight, ear)
    hair = smooth((dy + .014 - .35 * z) / .013) * smooth((.073 - z) / .025)
    hair = np.maximum(hair,
                      smooth((.013 - z) / .023) * smooth((dy + .087) / .043))
    if key == "temple-keeper":
        hair *= 0
    ink = np.array([.19, .15, .135]) if key != "elder" else np.array(
        [.32, .29, .26])
    side = skin * (.94 + .04 * np.sin(110 * y + 24 * z))[:, None]
    side = side + (ink - side) * hair[:, None]
    # Darken recessed cartilage and the crease behind the helix.
    shell = smooth((.058 - dist) / .017)
    around = smooth((.079 - dist) / .025)
    rng = np.random.default_rng(19)
    grain = rng.normal(0, .022, len(unique))[inverse]
    cavity = (1. - np.abs(n[:, 0])) * .145 + .16 * np.exp(-(
        (dist - .031) / .011)**2)
    rim = .055 * np.exp(-((dist - .014) / .006)**2)
    flesh = skin * [1., .93, .915] * (.99 - cavity + rim)[:, None]
    side *= (1. - .23 * around + .045 * np.cos(189 * z + 314 * y) +
             grain)[:, None]
    side += (flesh - side) * shell[:, None]
    color = pixels + (side - pixels) * weight[:, None]
    selected = weight[tri].max(axis=1) > .001
    patch = copy.deepcopy(face)
    patch["attributes"]["COLOR_0"] = asset.add(np.clip(color, 0, 1), "VEC3")
    patch["indices"] = indices(asset, tri[selected])
    face["indices"] = indices(asset, tri[~selected])
    mat = copy.deepcopy(asset.doc["materials"][face["material"]])
    mat["name"] = "Temple and ear"
    del mat["pbrMetallicRoughness"]["baseColorTexture"]
    patch["material"] = len(asset.doc["materials"])
    asset.doc["materials"].append(mat)
    mesh["primitives"].append(patch)
    for obj in asset.doc["meshes"]:
        if obj["name"].startswith("Wisp"):
            idx = obj["primitives"][0]["attributes"]["POSITION"]
            v = asset.array(idx)
            v[:, 2] += .022
            v[:, 1] += .011
            asset.replace(idx, v)
        if obj["name"] not in ("Hair crown",
                               "Hair Coil") and not (key == "elder"
                                                     and obj["name"] == "Cap"):
            continue
        t = obj["primitives"][0]["attributes"]
        v = asset.array(t["POSITION"])
        xx, yy, zz = v.T.copy()
        arc = smooth((abs(xx) - .039) / .028) * smooth(
            (.099 - abs(zz - .015)) / .066)
        if obj["name"] != "Hair Coil":
            v[:, 1] += arc * smooth((eye[1] + .074 - yy) /
                                    .06) * (.039 if key == "elder" else .030)
        # The rear bun and the lower side of the hair shell used to sample
        # an ear or cheek from the front atlas. Sample the rear hair instead.
        uv = asset.array(t["TEXCOORD_0"])
        if obj["name"] == "Hair Coil":
            mask = np.ones(len(v), bool)
        else:
            mask = np.zeros(len(v), bool)
            # Stay on the same projection sheet to avoid seams across triangles.
            fade = smooth((abs(xx) - .022) / .035) * smooth((.09 - zz) / .036)
            ceiling = {
                "keeper": 92,
                "physician": 82,
                "paper-artisan": 74,
                "embroiderer": 88,
                "butcher": 75,
                "ferry-worker": 83,
                "elder": 74
            }[key]
            # Flowers are separate meshes. Avoid painting them a second time
            # on the scalp by using the undecorated half of each projection.
            if key in ("paper-artisan", "embroiderer"):
                sign = 1 if key == "paper-artisan" else -1
                for half in (uv[:, 0] < .34, uv[:, 0] >= .34):
                    points = np.flatnonzero(half)
                    reflected = v[points] * [-1, 1, 1]
                    other = points[cKDTree(v[points]).query(reflected)[1]]
                    chosen = sign * xx[points] > 0
                    uv[points[chosen]] = uv[other[chosen]]
            row = uv[:, 1] * atlas.shape[0]
            uv[:,
               1] -= fade * np.maximum(row - ceiling, 0) * .93 / atlas.shape[0]
            asset.replace(t["TEXCOORD_0"], uv)
        if mask.any():
            from scipy.ndimage import uniform_filter
            value = atlas[:230, 530:1020].mean(2)
            score = uniform_filter(value, size=19)
            score[(value < .045) | (value > .31)] = 2
            score[:15] = 2
            score[-15:] = 2
            score[:, :15] = 2
            score[:, -15:] = 2
            iy, ix = np.unravel_index(np.argmin(abs(score - .166)),
                                      score.shape)
            uv[mask, 0] = (530 + ix + 65 * xx[mask]) / atlas.shape[1]
            uv[mask, 1] = (iy + 85 * (yy[mask] - eye[1])) / atlas.shape[0]
            asset.replace(t["TEXCOORD_0"], uv)
        asset.replace(t["POSITION"], v)


def calibrate(asset, key):
    body, = [m for m in asset.doc["meshes"] if m["name"] == "Body"]
    face = body["primitives"][0]
    assert not any(m["name"] == "Temple and ear"
                   for m in asset.doc["materials"])
    hand, = [
        p["attributes"] for p in body["primitives"]
        if asset.doc["materials"][p["material"]]["name"] == "Hands"
    ]
    v = asset.array(hand["POSITION"])
    arm = abs(v[:, 0]) > .12
    eye = np.median(v[~arm], axis=0)
    x, y, z = asset.array(face["attributes"]["POSITION"]).T
    atlas, pixels = face_rgb(asset, face["attributes"])
    cheek = (abs(x) > .023) & (abs(x) < .049) & (y > eye[1] - .035) & (
        y < eye[1] - .013) & (z > eye[2] * .82)
    assert cheek.sum() > 90
    skin = np.median(pixels[cheek], axis=0)
    hands(asset, hand, skin, arm)
    profile(asset, body, face, eye, skin, key, pixels, atlas)
    print(key, np.rint(skin * 255).astype(int), flush=True)


if __name__ == "__main__":
    source, target = map(Path, sys.argv[1:])
    assert source.resolve() != target.resolve()
    for key in HEIGHT:
        file, = [
            f for f in source.rglob(key + ".glb") if f.parent.name != "spirits"
        ]
        asset = Asset(file)
        calibrate(asset, key)
        asset.save(target / file.relative_to(source))
