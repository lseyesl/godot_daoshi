"""Build v13 from v10 townspeople and v12 Shen Zhao in a separate asset tree."""
import sys
from pathlib import Path
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from runtime import Asset, HEIGHT
from skin import face_rgb, smooth, indices
from temples import fit

# Inside binding, outer lapel, shoulder and relative neck circumference.
PALETTE = {
    "shen-zhao": ("d8b898", "54463d", "514a46", 1.0),
    "keeper": ("dec29f", "714d39", "67432f", 1.13),
    "butcher": ("b39982", "654938", "6c5c53", 1.12),
    "elder": ("786361", "473337", "423038", .99),
    "embroiderer": ("ffedcf", "922730", "e6c9ad", .91),
    "ferry-worker": ("c08b6c", "8e4834", "46434a", 1.02),
    "paper-artisan": ("e9d2ba", "846a69", "766263", .92),
    "physician": ("c6ac89", "5a4934", "625f41", 1.01),
    "scholar": ("ead9c1", "c1ad93", "868578", .98),
    "temple-keeper": ("cfaa76", "614630", "9d7340", 1.03),
    "trader": ("f1dbbd", "583728", "81442a", 1.15)
}


def color(s):
    return np.array(list(bytes.fromhex(s))) / 255.


def normal(pos, tri):
    points, inverse = np.unique(pos, axis=0, return_inverse=True)
    inverse = inverse.ravel()
    out = np.zeros_like(points)
    a, b, c = pos[tri].transpose(1, 0, 2)
    for i in tri.T:
        np.add.at(out, inverse[i], np.cross(b - a, c - a))
    return (out / np.maximum(1.e-12,
                             np.linalg.norm(out, axis=1)[:, None]))[inverse]


def material(asset, name):
    mats = asset.doc["materials"]
    mats.append(
        dict(name=name,
             doubleSided=True,
             pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=.93)))
    return len(mats) - 1


def neckline(angle, j, top, unit, girth):
    sn, cs = np.sin(angle), np.cos(angle)
    forward = np.maximum(cs, 0)**2
    width = (57 * girth + 25 * j) * unit
    depth = unit * (60 * girth + 21 * j + forward * (21 - 12 * j))
    y = top - unit * (1 + 24 * j + 7 * sn**2 + (43 - j * 14) * forward)
    return np.stack([width * sn, y, depth * cs], 1)


def cloth_texture(asset, mat):
    import io
    from PIL import Image
    from scipy.ndimage import gaussian_filter
    rng = np.random.default_rng(611)
    tone = np.full((256, 256), 238.)
    for blur, contrast in [(0, 6), (1, 7), (4, 6), (16, 5)]:
        n = gaussian_filter(rng.normal(size=tone.shape), blur, mode="wrap")
        tone += n * contrast / n.std()
    tone[::3, :] -= 5
    out = io.BytesIO()
    Image.fromarray(np.clip(tone, 0, 255).astype("uint8")).convert("RGB").save(
        out, format="PNG")
    raw = out.getvalue()
    views = asset.doc["bufferViews"]
    views.append(
        dict(buffer=0, byteOffset=len(asset.data), byteLength=len(raw)))
    asset.data.extend(raw + bytes(-len(raw) % 4))
    images = asset.doc["images"]
    images.append(
        dict(name="Fabric weave",
             mimeType="image/png",
             bufferView=len(views) - 1))
    textures = asset.doc["textures"]
    textures.append(dict(source=len(images) - 1))
    asset.doc["materials"][mat]["pbrMetallicRoughness"][
        "baseColorTexture"] = dict(index=len(textures) - 1)


def band(asset, mesh, palette, top, unit, bone, skin, coat):
    # Inner return, piping, folded lapel and a turned-under lower edge.
    inside, outer, _, girth = palette
    light, dark = color(inside), color(outer)
    rows = [(-.84, .78), (-.56, .88), (-.34, .82), (-.09, .87), (0, .9),
            (.045, .94), (.19, 1.), (.23, .84), (.245, .52), (.27, -.86),
            (.32, -1.06), (.37, -.97), (.87, -.95), (.90, -.8), (.93, -1.16),
            (.98, -.89), (1, -.73), (1.05, -.49)]
    theta = np.linspace(-np.pi, np.pi, 97)
    front = np.cos(theta)
    sin = np.sin(theta)
    # Match the upper two coat rings exactly. Tuck both edges into the robe,
    # letting the portrait's crossing lapels continue below the side binding.
    rim = neckline(theta, 0, top, unit, girth)
    base = neckline(theta, 1, top, unit, girth)
    vertices, colors, uv, triangles = [], [], [], []
    for r, (t, value) in enumerate(rows):
        blend = np.clip(t, 0, 1)
        p = rim * (1 - blend) + base * blend
        outer = np.stack([sin, np.zeros_like(sin), front], 1)
        profile = np.interp(
            t, [-.34, -.09, 0, .045, .19, .245, .32, .87, .93, .98, 1, 1.05],
            [-23, -6, 0, 2.4, 3.2, 1.8, 3.5, 3., 3.5, 2., 0, -9])
        p += outer * profile * unit
        p[:, 1] += np.interp(t, [-.34, -.09, 0, .19, .87, 1, 1.05],
                             [-11, 2, 2, 2, 1, -1, -10]) * unit
        extension = smooth((front - .62) / .38)
        drop = (1 - abs(sin))**2
        p[:, 1] -= unit * (extension * 6 + drop * (22 + 9 * blend) * extension)
        p[:, 2] += unit * extension * (4 + 4 * blend + drop * 7)
        if r <= 2:
            p[:, 0] = sin * unit * girth * [23, 38, 40][r]
            p[:, 2] = unit * (front * [17, 33, 43][r] + [20, 9, 2][r])
            p[:, 1] = top + unit * [28, 5, -24][r]
        vertices.extend(p)
        shade = .98 + .025 * np.sin(8 * theta + t) + .018 * np.cos(31 * theta -
                                                                   t * 2)
        dye = (light if value > 0 else dark) if r > 3 else skin
        colors.extend(dye * abs(value) * shade[:, None])
        uv.extend(
            np.stack([theta / (2 * np.pi) + .5,
                      np.full_like(theta, t)], 1))
        if r:
            for j in range(96):
                i = (r - 1) * 97 + j
                triangles.extend([[i, i + 97, i + 1], [i + 1, i + 97, i + 98]])
    v = np.asarray(vertices)
    # Cast along Z onto the actual robe. Keep the piping just above the cloth
    # and tuck the return under the surface, including on narrow torsos.
    surface = coat["primitives"][0]
    xyz = asset.array(surface["attributes"]["POSITION"]) * 1000
    faces = xyz[np.concatenate([
        asset.array(q["indices"]).reshape(-1, 3) for q in coat["primitives"]
    ])]
    if coat["name"] == "Tailored_elder":
        mantle = next(m for m in asset.doc["meshes"]
                      if m["name"] == "Coat mantle")
        xyz = asset.array(
            mantle["primitives"][0]["attributes"]["POSITION"]) * 1000
        faces = np.concatenate([faces] + [
            xyz[asset.array(q["indices"]).reshape(-1, 3)]
            for q in mantle["primitives"]
        ])
    mask = np.tile(front > .5, len(rows)) & (np.arange(len(v)) >= 3 * 97)
    u = v[mask]
    depth = np.full(len(u), -np.inf)
    for a, b, c in faces[(faces[:, :, 1].max(1) > top - unit * 125)
                         & (faces[:, :, 2].max(1) > 0)]:
        basis = np.stack([b - a, c - a])[:, :2]
        if abs(np.linalg.det(basis)) < 1e-5:
            continue
        i, j = ((u - a)[:, :2] @ np.linalg.inv(basis)).T
        hit = (i >= -1e-4) & (j >= -1e-4) & (i + j <= 1.0001)
        depth[hit] = np.maximum(depth[hit], (a[2] + i * (b[2] - a[2]) + j *
                                             (c[2] - a[2]))[hit])
    bias = np.repeat(
        [0, 0, 0, -3, 2, 3.5, 4, 3, 2, 3, 4, 4, 3, 3, 4, 2, 1, -6], 97)[mask]
    if coat["name"] == "Tailored_keeper":
        bias += np.repeat([0] * 4 + [3] * 13 + [0], 97)[mask]
    blend = smooth((np.tile(front, len(rows))[mask] - .52) / .27)
    u[:, 2] += blend * (np.where(depth > 0, depth + unit * bias, u[:, 2]) -
                        u[:, 2])
    v[mask] = u
    v /= 1000
    tri = np.array(triangles)
    pos = asset.add(v, "VEC3")
    asset.doc["accessors"][pos].update(min=v.min(0).tolist(),
                                       max=v.max(0).tolist())
    joints = np.zeros((len(v), 4), dtype="<u2")
    joints[:, 0] = bone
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
             count=len(v),
             type="VEC4"))
    attrs = dict(POSITION=pos,
                 NORMAL=asset.add(normal(v, tri), "VEC3"),
                 TEXCOORD_0=asset.add(uv, "VEC2"),
                 COLOR_0=asset.add(np.clip(colors, 0, 1), "VEC3"),
                 JOINTS_0=idx,
                 WEIGHTS_0=asset.add(np.tile([1, 0, 0, 0], (len(v), 1)),
                                     "VEC4"))
    mesh["primitives"] = [
        dict(attributes=attrs,
             indices=indices(asset, tri),
             material=material(asset, "Folded collar"))
    ]


def shoulders(asset, mesh, palette, top, unit, skin, mantle=False):
    p, = mesh["primitives"]
    attr = p["attributes"]
    v = asset.array(attr["POSITION"]) * 1000.
    x, y, z = v.T.copy()
    tri = asset.array(p["indices"]).reshape(-1, 3)
    # Lower the two upper rings into the binding. Do not move the shoulder joints.
    if mantle:
        v[:, 1] -= unit * 29 * smooth(((y - top) / unit + 82) / 72)
    for j, yy in enumerate([] if mantle else sorted(set(y), reverse=True)[:2]):
        mask = y == yy
        assert mask.sum() == 82
        angle = np.arctan2(x[mask] / max(abs(x[mask])),
                           z[mask] / max(abs(z[mask])))
        v[mask] = neckline(angle, j, top, unit, palette[3])
    asset.replace(attr["POSITION"], v / 1000)
    n = asset.array(attr["NORMAL"])
    edit = y > top - 45 * unit
    n[edit] = normal(v, tri)[edit]
    asset.replace(attr["NORMAL"], n)
    # Shoulder and sleeve sides use a continuous lateral chart in place of
    # front/back projection. Bind to the original skin and leave cuffs alone.
    _, pixels = face_rgb(asset, attr)
    height = (top - y) / unit
    w = smooth((abs(x) / unit - 30) / 28) * smooth(
        (68 - abs(z) / unit) / 54) * smooth((310 - height) / 135)
    w = np.maximum(w,
                   smooth((-z / unit - 12) / 36) * smooth((65 - height) / 44))
    cloth = color(palette[2])
    noise = np.sin(.08 * y + .16 * z) * .022 + .042 * np.cos(
        .092 * z + .033 * x) + .04 * np.sin(x * .067 - y * .08)
    rgb = pixels + (cloth[None, :] *
                    (1.035 + noise[:, None]) - pixels) * w[:, None]
    chest = smooth((z / unit - 35) / 17) * smooth((54 - height) / 33) * smooth(
        (48 - abs(x) / unit) / 22)
    rgb += (skin * .89 - rgb) * chest[:, None]
    w = np.maximum(w, chest)
    select = w[tri].mean(1) > .085
    p["indices"] = indices(asset, tri[~select])
    chart = dict(attr)
    chart["COLOR_0"] = asset.add(np.clip(rgb, 0, 1), "VEC3")
    chart["TEXCOORD_0"] = asset.add(
        np.stack([z + .24 * x, y], 1) / 160, "VEC2")
    mat = material(asset, "Shoulder weave")
    cloth_texture(asset, mat)
    mesh["primitives"].append(
        dict(attributes=chart,
             indices=indices(asset, tri[select]),
             material=mat))


def complexion(asset, body, key, top, unit, chest):
    front = body["primitives"][0]
    side = next(
        q for q in body["primitives"]
        if asset.doc["materials"][q["material"]]["name"] == "Temple and ear")
    attr = front["attributes"]
    v = asset.array(attr["POSITION"]) * 1000.
    f, s = [asset.array(q["indices"]).reshape(-1, 3) for q in (front, side)]
    tri = np.vstack([f, s])
    x, y, z = v.T.copy()
    hand = next(q for q in body["primitives"]
                if asset.doc["materials"][q["material"]]["name"] == "Hands")
    h = hand["attributes"]
    skin = np.median(
        asset.array(h["COLOR_0"])[abs(asset.array(h["POSITION"])[:, 0]) > .12],
        0)
    pigment = side["attributes"]["COLOR_0"]
    rgb = asset.array(pigment)
    # Only the projected neck samples are replaced. Exclude the jaw and hair.
    neck = smooth(((top - y) / unit + 48) / 40) * smooth((101 - z / unit) / 22)
    neck *= smooth(((y - top) / unit + 118) / 25)
    neck *= 1 - .62 * smooth((z / unit - 42) / 25) * smooth(
        ((y - top) / unit + 15) / 24)
    shade = .83 + .055 * np.cos(x * .085) + .05 * np.sin(
        z * .06) - .14 * smooth((y - top + 20) / 40)
    rgb += ((skin * shade[:, None]) - rgb) * neck[:, None]
    change = neck > .001
    # Correct projected ear and beard streaks on the lower cheek.
    if key != "shen-zhao":
        dy = (y - top) / unit
        pigment_mask = smooth((abs(x) / unit - 36) / 14) * smooth(
            (z / unit - 40) / 28) * smooth((117 - z / unit) / 24)
        pigment_mask *= smooth((92 - dy) / 28) * smooth((dy + 16) / 22)
        if key in ("butcher", "ferry-worker", "temple-keeper", "elder",
                   "physician"):
            pigment_mask *= .66
        rgb += (skin * (.84 + .032 * np.sin(.18 * y))[:, None] -
                rgb) * pigment_mask[:, None]
        change |= pigment_mask > .03
    if key in ("physician", "keeper"):
        # Existing whiskers are disconnected components of the expression mesh.
        # Retain topology and all 24 expression targets.
        unique, inv = np.unique(v, axis=0, return_inverse=True)
        inv = inv.ravel()
        a = inv[tri]
        count, ids = connected_components(coo_matrix(
            (np.ones(a.size), (a.ravel(), np.roll(a, 1, axis=1).ravel())),
            shape=(len(unique), len(unique))),
                                          directed=False)
        assert count == (2 if key == "physician" else 3)
        beard = ids[inv] != np.argmax(np.bincount(ids))
        t = (y[beard].max() - y[beard]) / np.ptp(y[beard])
        if key == "physician":
            v[beard, 2] = 107 + (z[beard] - 131) * .54 + 22 * t + 6 * np.sin(
                np.pi * t)
            # Let the long tips slide over the chest when the head nods.
            joints = asset.array(attr["JOINTS_0"])
            weights = asset.array(attr["WEIGHTS_0"])
            follow = .94 * smooth((t - .15) / .72)
            assert np.allclose(weights[beard, 0], 1)
            joints[beard, 1] = chest
            weights[beard, 0] = 1 - follow
            weights[beard, 1] = follow
            asset.replace(attr["JOINTS_0"], joints)
            asset.replace(attr["WEIGHTS_0"], weights)
            v[beard, 0] *= 1 - .91 * t**1.45
            tone = np.array([.35, .32, .30])
        else:
            v[beard, 2] -= 7 + 22 * t**1.4
            tone = np.array([.32, .27, .245])
        rgb[beard] = tone * (
            .93 + .29 * np.sin(x[beard, None] * 1.24 + t[:, None] * 3) +
            .14 * np.sin(z[beard, None] * .67))
        original = asset.array(attr["POSITION"])
        original[beard] = v[beard] / 1000
        asset.replace(attr["POSITION"], original)
        normals = asset.array(attr["NORMAL"])
        normals[beard] = normal(v, tri)[beard]
        asset.replace(attr["NORMAL"], normals)
        change |= beard
    asset.replace(pigment, rgb)
    select = change[f].any(1)
    front["indices"] = indices(asset, f[~select])
    side["indices"] = indices(asset, np.vstack([s, f[select]]))


def build(src, dst, key):
    f, = [f for f in src.rglob(key + ".glb") if f.parent.name != "spirits"]
    asset = Asset(f)
    if key not in ("shen-zhao", "temple-keeper"):
        fit(asset, key)
    meshes = {m["name"]: m for m in asset.doc["meshes"]}
    coat = meshes["Tailored_" + key]
    t = coat["primitives"][0]["attributes"]
    x, y, z = asset.array(t["POSITION"]).T * 1000
    unit = max(abs(x[y == y.max()])) / 55
    bone = asset.array(t["JOINTS_0"])[y.argmax(), 0]
    top = y.max()
    hand = next(q for q in meshes["Body"]["primitives"]
                if asset.doc["materials"][q["material"]]["name"] ==
                "Hands")["attributes"]
    pigment = np.median(
        asset.array(
            hand["COLOR_0"])[abs(asset.array(hand["POSITION"])[:, 0]) > .12],
        0)
    shoulders(asset, coat, PALETTE[key], top, unit, pigment)
    if key == "elder":
        shoulders(asset, meshes["Coat mantle"], PALETTE[key], top, unit,
                  pigment, True)
    band(asset, meshes["Coat facing"], PALETTE[key], top, unit, bone, pigment,
         coat)
    complexion(asset, meshes["Body"], key, top, unit, bone)
    asset.save(dst / f.relative_to(src))
    print(key,
          sum(
              len(asset.array(p["indices"])) // 3 for m in meshes.values()
              for p in m["primitives"]),
          flush=True)


if __name__ == "__main__":
    src, dst = map(Path, sys.argv[1:3])
    assert src.resolve() != dst.resolve()
    for key in sys.argv[3:] or HEIGHT:
        build(src, dst, key)
