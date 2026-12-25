"""Bake v01 indoor parts and local-space tabletop inserts for Godot rooms."""

import json, struct, sys
from pathlib import Path
import numpy as np
import meshoptimizer
from props import read, paint, cart

KITS = {
    "town-kit": ["table", "stool", "shelf"],
    "east-bank-kit": ["prop_oil_lamp"],
    "furniture": None,
    "keepsakes": None,
}


def above_support(vertices, faces, kind):
    # A v01 lot includes a sample support and rug. Keep complete connected
    # components above the tabletop, including floor-length frame posts.
    parent = list(range(len(vertices)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for a, b, c in faces:
        parent[root(b)] = root(a)
        parent[root(c)] = root(a)
    high = np.zeros(len(vertices))
    roots = np.array([root(i) for i in range(len(vertices))])
    np.maximum.at(high, roots, vertices[:, 1])
    top = 0.48 if kind in ("meal", "mill", "cradle") else 0.76
    keep = high[roots[faces[:, 0]]] > top + 0.003
    assert keep.any() and not keep.all()
    return faces[keep]


def reduce(v, idx, lod, name):
    src = idx.astype("uint32").ravel()
    dest = np.empty_like(src)
    n = meshoptimizer.simplify(
        dest,
        src,
        np.ascontiguousarray(v),
        target_index_count=3
        * int(len(idx) * (0.81, 0.68 if name == "seat_6" else 0.54, 0.34)[lod]),
        target_error=(0.004, 0.013, 0.031)[lod],
    )
    return dest[:n].reshape(-1, 3)


def build_part(name, parts):
    rows = [[], [], []]
    bounds = []
    working = 0
    for points, faces, mat, colors in parts:
        v, first, remap = np.unique(
            points.round(6), axis=0, return_index=True, return_inverse=True
        )
        idx = remap.ravel()[faces]
        if name.startswith("lot_"):
            idx = above_support(v, idx, name.split("_", 2)[2])
        working += len(idx)
        bounds.append(v[np.unique(idx)])
        color = colors[first, :3] / 65535.0
        base = mat["pbrMetallicRoughness"].get("baseColorFactor")
        if base:
            color *= np.asarray(base[:3]) ** (1 / 2.2)
        for l in range(3):
            tri = reduce(v, idx, l, name)
            rows[l].append((v[tri], color[tri]))
    lo = np.vstack(bounds).min(0)
    hi = np.vstack(bounds).max(0)
    result = []
    for chunks in rows:
        p = np.vstack([x[0] for x in chunks])
        c = np.vstack([x[1] for x in chunks])
        # Small bevels may be removed, but never move a foot or the writing plane.
        a, b = p.min((0, 1)), p.max((0, 1))
        p = (p - a) / (b - a) * (hi - lo) + lo
        normals = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
        lengths = np.linalg.norm(normals, axis=1)
        valid = lengths > 1e-10
        p, c, normals = p[valid], c[valid], normals[valid] / lengths[valid, None]
        xyz = (p - lo) / (hi - lo)
        # Pale edge scuffs on beveled end grain, cool stain at the foot.
        edge = (abs(normals).max(1) < 0.99)[:, None, None]
        c = c * (0.96 + 0.12 * xyz[:, :, 1:2] + 0.13 * edge)
        c *= 1 - 0.16 * np.exp(-xyz[:, :, 1:2] * 13) * [0.6, 0.85, 1.0]
        uv = np.stack(
            (xyz[:, :, 0] + xyz[:, :, 2] * 0.67, xyz[:, :, 1] + xyz[:, :, 2] * 0.27),
            axis=2,
        )
        data = np.concatenate(
            (p, np.repeat(normals[:, None, :], 3, axis=1), uv, c.clip(0, 1)), axis=2
        )
        result.append(data[:, [0, 2, 1]].reshape(-1, 11))
    return result, working


def main(src, out):
    out.mkdir(parents=True, exist_ok=True)
    catalog = {}
    for kit, keys in KITS.items():
        for node, parts in read(src / (kit + ".glb"), keys, True):
            name = node["name"]
            groups = [parts]
            if name == "prop_oil_lamp":
                groups = [
                    [p for p in parts if "emissiveFactor" not in p[2]],
                    [p for p in parts if "emissiveFactor" in p[2]],
                ]
            retained = 0
            counts = np.zeros(3, dtype=int)
            for i, group in enumerate(groups):
                data, working = build_part(name, group)
                retained += working
                vertices, index = np.unique(
                    np.vstack(data).round(6), axis=0, return_inverse=True
                )
                counts += [len(x) // 3 for x in data]
                with (out / f"{name}-{i}.bin").open("wb") as f:
                    f.write(struct.pack("<4I", len(vertices), *[len(x) for x in data]))
                    vertices.astype("<f4").tofile(f)
                    index.astype("<i4").tofile(f)
            if keys:
                (out / (name + ".rgb")).write_bytes(paint(cart))
            catalog[name] = dict(
                kit=kit,
                working=retained,
                source=sum(len(p[1]) for p in parts),
                surfaces=len(groups),
                lod=counts.tolist(),
                insert=not keys,
            )
            print(name, catalog[name]["source"], counts)
    assert len(catalog) == 62
    (out / "props.json").write_text(json.dumps(catalog, indent=2))


if __name__ == "__main__":
    main(*map(Path, sys.argv[1:]))
