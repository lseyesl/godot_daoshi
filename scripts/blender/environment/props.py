"""Offline v02 -> game. python props.py <downloaded models> <scratch directory>."""

import json, struct, sys
from pathlib import Path
import numpy as np
import meshoptimizer

from craft import PROFILES as profiles

jar, sack, basin, basket, cart, barrel, lamp = (
    "prop_ceramic_jar prop_grain_sack prop_wash_basin prop_woven_basket prop_handcart barrel lantern".split()
)
names = [jar, sack, basin, basket, cart, barrel, lamp]


def read(f, selection=names, colors=False):
    b = Path(f).read_bytes()
    l = struct.unpack_from("<I", b, 12)[0]
    g = json.loads(b[20 : 20 + l])

    def arr(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(
            b,
            {5123: "<u2", 5125: "<u4", 5126: "<f4", 5121: "u1"}[a["componentType"]],
            count=n * a["count"],
            offset=28 + l + v.get("byteOffset", 0) + a.get("byteOffset", 0),
        ).reshape(-1, n)

    for n in g["nodes"]:
        if "mesh" not in n or (selection is not None and n["name"] not in selection):
            continue
        if any(k in n for k in ("translation", "matrix", "rotation", "scale")):
            raise ValueError(f"Apply transforms before exporting {n['name']}")
        ps = g["meshes"][n["mesh"]]["primitives"]
        yield n, [
            (
                arr(p["attributes"]["POSITION"]),
                arr(p["indices"]).reshape(-1, 3),
                g["materials"][p["material"]],
                *((arr(p["attributes"]["COLOR_0"]),) if colors else ()),
            )
            for p in ps
        ]


# Profile sample numbers, retaining base, waist, lip and closures at all levels.
levels = {
    jar: [list(range(13)), [0, 1, 3, 5, 7, 8, 10, 11, 12], [0, 3, 5, 7, 8, 11, 12]],
    sack: [list(range(13)), [0, 2, 4, 5, 7, 8, 9, 10, 12], [0, 2, 4, 5, 7, 9, 12]],
    basin: [list(range(8)), [0, 1, 3, 4, 5, 6, 7], [0, 4, 5, 6, 7]],
    barrel: [list(range(10)), [0, 1, 3, 5, 6, 7, 9], [0, 3, 6, 7, 9]],
    lamp: [
        list(range(17)),
        [0, 2, 4, 6, 8, 10, 11, 13, 15, 16],
        [0, 4, 6, 8, 10, 11, 15, 16],
    ],
}


def turned(name, lod):
    # Bake the individual staves, reeds, ribs and bindings into painted UV space.
    profile = profiles[name]
    rings = levels[name][lod]
    segments = (20, 14, 10)[lod] if name != lamp else (20, 16, 12)[lod]
    out = []

    def strip(z, r):
        a = np.arange(segments + 1) * 2 * np.pi / segments
        if name == sack:
            r = r * (1 + 0.035 * (np.sin(7 * a + 2 * z) + 0.6 * np.sin(5 * a - z)))
        return np.column_stack([np.cos(a) * r, np.full_like(a, z), -np.sin(a) * r])

    def revolve(rows, slot):
        for j, ((z, r), (h, s)) in enumerate(zip(rows, rows[1:])):
            a, b = strip(z, r), strip(h, s)
            for i in range(segments):
                mat = slot if slot is not None else (0 if z >= 0.135 and h <= 0.88 else 1)
                if r:
                    out.append(([a[i], a[i + 1], b[i]], mat))
                if s:
                    out.append(([b[i], a[i + 1], b[i + 1]], mat))

    rows = [(0, 0)] + [profile[k] for k in rings]
    if name == jar:
        rows.extend([(0.995, 0.51), (1, 0)])
    revolve(rows, None if name == lamp else 0)
    if lod == 0 and name in (basin, barrel):
        for z, r in (
            [(0.16, 0.91), (0.54, 0.98), (0.88, 0.90)]
            if name == barrel
            else [(0.15, 0.80), (0.86, 0.966)]
        ):
            revolve(
                [
                    (z - 0.035, r - 0.045),
                    (z - 0.032, r + 0.014),
                    (z + 0.032, r + 0.014),
                    (z + 0.035, r - 0.045),
                ],
                2 if name == barrel else 1,
            )
    return out


def reduced(parts, level, name):
    # Weld split normals before reducing. Protect separate wooden rails and wheel spokes.
    out = []
    for slot, (vertices, faces, mat) in enumerate(parts):
        v, index = np.unique(vertices.round(6), axis=0, return_inverse=True)
        idx = index.reshape(-1)[faces].astype(np.uint32).flatten()
        dst = np.empty_like(idx)
        ratio = (0.86, 0.48, 0.27)[level] if name == cart else (0.87, 0.52, 0.31)[level]
        n = meshoptimizer.simplify(
            dst,
            idx,
            np.ascontiguousarray(v),
            target_index_count=int(len(faces) * ratio) * 3,
            target_error=(0.002, 0.018, 0.045)[level],
        )
        out.extend((tri, slot) for tri in v[dst[:n].reshape(-1, 3)])
    return out


def paint(name):
    # Seamless washes, rubbed edges and dry-brush fibres in object space.
    v, u = np.mgrid[0:128, 0:256] / np.array([128, 256])[:, None, None]
    a = u * 2 * np.pi
    sin = np.sin
    rng = np.random.default_rng(721)
    grain = sin(a * 31 + sin(v * 10 + a * 3) * 0.85) + 0.35 * sin(a * 68 + v * 6) + 0.18 * sin(a * 104 + v * 11)
    wash = (
        0.92
        + 0.045 * sin(5 * a + 8 * v)
        + 0.035 * sin(13 * a - 3 * v)
        + 0.025 * grain
        + 0.02 * rng.normal(size=u.shape)
    )
    wash -= 0.19 * np.exp(-v * 9) + 0.08 * np.exp((v - 1) * 18)
    rgb = wash[:, :, None] * [1.0, 0.995, 0.96]

    def stripe(y, w, ink):
        rgb[abs(v - y + 0.0025 * sin(a * 4)) < w] = ink

    if name in (barrel, basin):
        plank = (u * 16) % 1
        rgb *= np.where(plank < 0.07, 0.54, np.where(plank < 0.16, 1.14, 1.0))[
            ..., None
        ]
        for y in ([0.16, 0.54, 0.88] if name == barrel else [0.15, 0.86]):
            stripe(y, 0.038, [0.45, 0.50, 0.53])
            stripe(y + 0.024, 0.006, [1.18, 1.18, 1.12])
    elif name == jar:
        for y in [0.74, 0.795]:
            stripe(y, 0.009, [1.23, 1.32, 1.37])
        stripe(0.77, 0.011, [0.58, 0.55, 0.55])
        stripe(0.945, 0.025, [0.56, 0.6, 0.61])
    elif name == lamp:
        rgb *= np.where((u * 16) % 1 < 0.09, 0.31, 0.97)[..., None]
        rgb *= np.where((v * 26) % 1 < 0.24, 0.87, 1.0)[..., None]
        for y in [0.15, 0.86]:
            stripe(y, 0.018, [0.29, 0.2, 0.11])
    elif name == sack:
        rgb *= np.where((u * 73 + v * 6) % 1 < 0.25, 0.84, 1.0)[..., None]
        for y in [0.85, 0.875, 0.9]:
            stripe(y, 0.009, [0.52, 0.49, 0.42])
        stripe(0.31, 0.011, [0.56, 0.53, 0.42])
    elif name == basket:
        rgb *= np.where((v * 21 + 0.24 * sin(24 * a)) % 1 < 0.28, 0.58, 1.0)[..., None]
    else:
        rgb *= (0.98 + 0.09 * sin(95 * v + sin(4 * a)))[..., None]
    return (rgb.clip(0, 1) * 255).astype("uint8").tobytes()


def bake(name, parts):
    all_v = np.vstack([v for v, i, m in parts])
    lo, hi = all_v.min(0), all_v.max(0)
    records = []
    for level in range(3):
        raw = turned(name, level) if name in levels else reduced(parts, level, name)
        pos = np.asarray([t for t, m in raw])
        a, b = pos.min((0, 1)), pos.max((0, 1))
        verts = (pos - a) / (b - a)
        coords = verts * (hi - lo) + lo
        result = [[] for _ in range(2 if name == lamp else 1)]
        for tri, unit, (_, slot) in zip(coords, verts, raw):
            normal = np.cross(tri[1] - tri[0], tri[2] - tri[0])
            if np.linalg.norm(normal) < 1e-9:
                continue
            normal /= np.linalg.norm(normal)
            u = np.arctan2(0.5 - unit[:, 2], unit[:, 0] - 0.5) / (2 * np.pi) + 0.5
            if np.ptp(u) > 0.5:
                u[u < 0.5] += 1
            v = unit[:, 1]
            if name == cart:
                u, v = unit[:, [k for k in range(3) if k != np.abs(normal).argmax()]].T
            color = np.array(
                parts[slot][2]["pbrMetallicRoughness"]["baseColorFactor"][:3]
            ) ** (1 / 2.2)
            color = np.minimum(color * 1.12, 1.0)
            if name == lamp and slot == 0:
                color = np.ones(3)
            if name == jar and v.min() >= 0.994:
                color = np.array([0.37, 0.26, 0.18])
            # Godot clockwise winding. Flat normals retain the painted facets.
            for j in (0, 2, 1):
                result[int(name == lamp and slot != 0)].append(
                    [*tri[j], *normal, u[j], v[j], *color]
                )
        records.append(result)
    return records


def main(src, out):
    out.mkdir(parents=True, exist_ok=True)
    manifest = {}
    for kit in ["town-kit", "east-bank-kit"]:
        for node, parts in read(src / (kit + ".glb")):
            name = node["name"]
            records = bake(name, parts)
            counts = []
            for i in range(len(records[0])):
                data = [r[i] for r in records]
                vertices, indices = np.unique(
                    np.vstack(data).round(6), axis=0, return_inverse=True
                )
                counts.append([len(x) // 3 for x in data])
                with (out / f"{name}-{i}.bin").open("wb") as f:
                    f.write(struct.pack("<4I", len(vertices), *[len(x) for x in data]))
                    vertices.astype("<f4").tofile(f)
                    indices.astype("<i4").tofile(f)
            (out / (name + ".rgb")).write_bytes(paint(name))
            manifest[name] = dict(
                kit=kit,
                source=sum(len(i) for v, i, m in parts),
                lod=np.sum(counts, axis=0).tolist(),
                surfaces=len(counts),
            )
            print(name, manifest[name])
    assert set(manifest) == set(names)
    (out / "props.json").write_text(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    main(*map(Path, sys.argv[1:]))
