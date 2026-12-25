"""Extract four nested index sets from v13. Only intermediate GLBs go to staging."""

import copy
import hashlib
import io
from PIL import Image
import sys
from pathlib import Path
import numpy as np
import meshoptimizer as opt
from runtime import Asset

SOURCES = (
    "shen-zhao",
    "spirits/innkeeper/keeper",
    "townsfolk/scholar",
    "townsfolk/elder",
    "spirits/faces/ferry-worker",
    "spirits/faces/paper-artisan",
    "spirits/faces/temple-keeper",
    "townsfolk/physician",
    "townsfolk/butcher",
    "townsfolk/trader",
    "townsfolk/embroiderer",
)


def integer(a, data, kind):
    data = np.asarray(data, dtype="<u2")
    assert len(data) and data.max() < 65535
    views = a.doc["bufferViews"]
    views.append(dict(buffer=0, byteOffset=len(a.data), byteLength=data.nbytes))
    a.data.extend(data.tobytes())
    a.data.extend(b"\0" * (-len(a.data) % 4))
    a.doc["accessors"].append(
        dict(bufferView=len(views) - 1, componentType=5123, count=len(data), type=kind)
    )
    return len(a.doc["accessors"]) - 1


def simplify(p, xyz, target, level):
    src = np.ascontiguousarray(p, dtype=np.uint32).ravel()
    dst = np.empty_like(src)
    # Preserve welded borders between skin charts and avoid crossing UV islands.
    count = opt.simplify(
        dst,
        src,
        xyz,
        target_index_count=3 * max(4, int(target)),
        target_error=(0.013, 0.035, 0.08, 0.16)[level],
        options=0 if level < 2 else opt.SIMPLIFY_PRUNE,
    )
    if count < 12:
        return src
    return dst[:count]


def delta(a, i):
    item = a.doc["accessors"][i]
    if "bufferView" in item:
        return a.array(i)
    result = np.zeros((item["count"], 3), np.float32)
    if "sparse" in item:
        spec = item["sparse"]

        def read(part, dtype, n):
            v = spec[part]
            view = a.doc["bufferViews"][v["bufferView"]]
            return np.frombuffer(
                a.data,
                dtype,
                n * spec["count"],
                view.get("byteOffset", 0) + v.get("byteOffset", 0),
            )

        idx = read(
            "indices",
            {5121: "u1", 5123: "<u2", 5125: "<u4"}[spec["indices"]["componentType"]],
            1,
        )
        result[idx] = read("values", "<f4", 3).reshape(-1, 3)
    return result


# The belt bell is hidden when the same bell is held during rituals.
# Boots remain separately measurable for stance and sole-contact regression.
HERO_PARTS = ("Bell", "Shoe0", "Shoe1", "Hair Coil")


def unpack(a, hero):
    pieces = []
    for node in a.nodes:
        if "mesh" not in node:
            continue
        assert node["skin"] == 0 and not set(node).intersection(
            ["translation", "scale", "rotation", "matrix"]
        )
        mesh = a.doc["meshes"][node["mesh"]]
        for part in mesh["primitives"]:
            attrs = {key: a.array(i) for key, i in part["attributes"].items()}
            mat = a.doc["materials"][part["material"]]
            params = mat["pbrMetallicRoughness"]
            tex = params.get("baseColorTexture", {}).get("index", -1)
            # FireAppearance recolours the four locks together at runtime.
            if hero and node["name"].startswith(("Temple lock", "Wisp")):
                tex = -2
            n = len(attrs["POSITION"])
            color = attrs.get("COLOR_0", np.ones((n, 4), np.float32))
            if color.dtype.kind == "u":
                color = color.astype("f") / np.iinfo(color.dtype).max
            # glTF factors are linear. Godot Compatibility multiplies material
            # albedo in sRGB by the model's already painted vertex pigments.
            factor = np.array(params.get("baseColorFactor", [1] * 4)[:3], np.float32)
            if tex == -2:
                factor = np.ones(3, np.float32)
            attrs["COLOR_0"] = color[:, :3] * np.where(
                factor <= 0.0031308, 12.92 * factor, 1.055 * factor ** (1 / 2.4) - 0.055
            )
            attrs.setdefault("TEXCOORD_0", np.zeros((n, 2), np.float32))
            face = "targets" in part
            if face:
                assert len(part["targets"]) == 24
                for j, t in enumerate(part["targets"]):
                    for key, i in t.items():
                        attrs[(j, key)] = delta(a, i)
            tri = a.array(part["indices"]).astype(np.uint32).ravel()
            # Simplification never interpolates skinning or replaces a shape delta.
            ratio = (
                (0.6, 0.32, 0.145, 0.065)
                if face and tex == 0
                else (0.42, 0.19, 0.079, 0.026)
            )
            if mat["name"] in ["Mouth", "Ivory", "Loose hair"]:
                ratio = (0.22, 0.078, 0.025, 0.006)
            if node["name"].split(".")[0] in [
                "Keys",
                "Book satchel",
                "Hairpin",
                "Bell",
                "Folded paper",
                "Talisman pouch",
                "Gourd",
                "Gourd neck",
                "Medicine chest",
                "Embroidery hoop",
                "Abacus",
                "Sheath",
                "Folded paper bloom",
                "Thread",
            ]:
                ratio = (0.85, 0.46, 0.22, 0.1)
            levels = []
            idx = tri
            for j, f in enumerate(ratio):
                idx = simplify(idx, attrs["POSITION"], len(tri) * f / 3, j)
                levels.append(idx)
            slot = int(face)
            if hero and node["name"] in HERO_PARTS:
                slot = 2 + HERO_PARTS.index(node["name"])
            pieces.append(
                ((slot, tex, mat["name"].startswith("Blue-grey robe")), attrs, levels)
            )
    return pieces


def build(src, folder):
    a = Asset(src)
    # Export opaque atlases once, shared by content across meshes and tiers.
    textures = Path("assets/actors_runtime/paint")
    textures.mkdir(parents=True, exist_ok=True)
    for i, image in enumerate(a.doc["images"]):
        view = a.doc["bufferViews"][image["bufferView"]]
        off = view.get("byteOffset", 0)
        im = Image.open(io.BytesIO(a.data[off : off + view["byteLength"]]))
        assert all(m.get("alphaMode", "OPAQUE") == "OPAQUE" for m in a.doc["materials"])
        im = im.convert("RGB")
        name = hashlib.sha256(im.tobytes()).hexdigest()[:16]
        out = textures / (name + ".png")
        if not out.exists():
            im.save(out)
        preset = out.with_suffix(".png.import")
        if not preset.exists():
            preset.write_text(
                '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=2\nmipmaps/generate=true\n'
            )
        # Bake the texture name into the temporary material, not a runtime path dependency.
        for tex in a.doc["textures"]:
            if tex["source"] == i:
                tex["name"] = name
    hero = src.stem == "shen-zhao"
    parts = unpack(a, hero)
    doc = a.doc
    face = next(m for m in doc["meshes"] if "weights" in m)
    mats = []
    for tex in sorted(set(k[1] for k, _, _ in parts)):
        if tex == -2:
            hair = {
                p["material"]
                for node in a.nodes
                if node["name"].startswith(("Temple lock", "Wisp"))
                for p in doc["meshes"][node["mesh"]]["primitives"]
            }
            assert len(hair) == 1
            mats.append((tex, copy.deepcopy(doc["materials"][hair.pop()])))
            continue
        mat = copy.deepcopy(
            next(
                m
                for m in doc["materials"]
                if m["pbrMetallicRoughness"]
                .get("baseColorTexture", {})
                .get("index", -1)
                == tex
            )
        )
        mat["name"] = "Paint" + doc["textures"][tex]["name"] if tex >= 0 else "Pigment"
        mat["pbrMetallicRoughness"].pop("baseColorFactor", None)
        mats.append((tex, mat))
    doc["materials"] = [m for _, m in mats]
    seen = set()
    for node in a.nodes:
        if "mesh" not in node:
            continue
        key = int(node["name"].endswith("Face"))
        if hero and node["name"] in HERO_PARTS:
            key = 2 + HERO_PARTS.index(node["name"])
        if key in seen:
            del node["mesh"], node["skin"]
        else:
            seen.add(key)
            node["mesh"] = key
            if key == 0:
                node["name"] = "Wardrobe"
    assert len(seen) == (2 + len(HERO_PARTS) if hero else 2)
    for level in range(4):
        b = copy.deepcopy(a)
        meshes = [
            dict(name="Wardrobe", primitives=[]),
            dict(
                name="Face",
                primitives=[],
                weights=face["weights"],
                extras=face["extras"],
            ),
        ]
        if hero:
            meshes.extend(dict(name=name, primitives=[]) for name in HERO_PARTS)
        b.doc["meshes"] = meshes
        total = 0
        # The ritual grip probe reads the hero's untextured hands at face surface 1.
        for group in sorted(
            set(k for k, _, _ in parts),
            key=lambda k: (k[0], -k[1] if hero and k[0] == 1 else k[1], k[2]),
        ):
            chunks = {}
            indices = []
            start = 0
            for k, attrs, levels in parts:
                if k != group:
                    continue
                used, remap = np.unique(levels[level], return_inverse=True)
                indices.append(start + remap.ravel())
                for key, values in attrs.items():
                    chunks.setdefault(key, []).append(values[used])
                start += len(used)
            assert start < 65535
            tri = np.concatenate(indices)
            total += len(tri) // 3
            prim = dict(
                attributes={},
                indices=integer(b, tri, "SCALAR"),
                material=[t for t, m in mats].index(group[1]),
            )
            if group[0] == 1:
                prim["targets"] = [{} for _ in range(24)]
            for key, blocks in chunks.items():
                arr = np.vstack(blocks)
                assert len(arr) == start
                kind = "VEC" + str(arr.shape[1])
                i = integer(b, arr, kind) if key == "JOINTS_0" else b.add(arr, kind)
                if isinstance(key, tuple):
                    prim["targets"][key[0]][key[1]] = i
                else:
                    prim["attributes"][key] = i
                if key == "POSITION" or isinstance(key, tuple) and key[1] == "POSITION":
                    b.doc["accessors"][i].update(
                        min=arr.min(0).tolist(), max=arr.max(0).tolist()
                    )
            meshes[int(group[0])]["primitives"].append(prim)
        print(src.stem, level, total, flush=True)
        b.save(folder / (src.stem + str(level) + ".glb"))


if __name__ == "__main__":
    for name in sys.argv[2:] or SOURCES:
        assert name in SOURCES
        build(Path("assets") / (name + ".glb"), Path(sys.argv[1]))
