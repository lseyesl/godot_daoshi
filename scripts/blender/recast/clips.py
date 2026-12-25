"""Copy the original sampled bone tracks only after validating the bind transforms."""

import json
from pathlib import Path
from struct import pack, unpack_from
import numpy as np

w = Path(".local/recast")
a = Path("prototypes/gui_deng_town/assets")


def read(f):
    data = f.read_bytes()
    assert data[:4] == b"glTF"
    end = 20 + unpack_from("<I", data, 12)[0]
    return json.loads(data[20:end]), data[end + 8 :]


def chunk(kind, blob, pad):
    blob += pad * (-len(blob) % 4)
    return pack("<I", len(blob)) + kind + blob


def restore(f):
    source, raw = read(f)
    dest = w / "delivery" / f.name
    if not dest.exists() or not source.get("animations"):
        return
    g, buf = read(dest)
    if g.get("animations"):
        assert [x["name"] for x in g["animations"]] == [
            x["name"] for x in source["animations"]
        ]
        return
    buf = bytearray(buf)
    lookup = {n["name"]: i for i, n in enumerate(g["nodes"])}

    def parent(data):
        return {
            child: n["name"] for n in data["nodes"] for child in n.get("children", [])
        }

    before, after = parent(source), parent(g)
    cache = {}

    def copy(index):
        if index in cache:
            return cache[index]
        accessor = source["accessors"][index].copy()
        view = source["bufferViews"][accessor["bufferView"]].copy()
        assert view["buffer"] == 0 and "sparse" not in accessor
        offset = view.get("byteOffset", 0)
        view["byteOffset"] = len(buf)
        buf.extend(raw[offset : offset + view["byteLength"]])
        buf.extend(bytes(-len(buf) % 4))
        accessor["bufferView"] = len(g["bufferViews"])
        g["bufferViews"].append(view)
        cache[index] = len(g["accessors"])
        g["accessors"].append(accessor)
        return cache[index]

    for clip in source["animations"]:
        for channel in clip["channels"]:
            target = channel["target"]
            i = target["node"]
            old = source["nodes"][i]
            j = lookup[old["name"]]
            new = g["nodes"][j]
            assert before.get(i) == after.get(j), (
                old["name"],
                before.get(i),
                after.get(j),
            )
            for k, d in [
                ("translation", [0] * 3),
                ("rotation", [0, 0, 0, 1]),
                ("scale", [1] * 3),
            ]:
                x = np.array(old.get(k, d))
                y = np.array(new.get(k, d))
                if k == "rotation" and x @ y < 0:
                    y = -y
                assert np.allclose(x, y, atol=2e-4), (f.name, old["name"], k, x, y)
            target["node"] = j
        for sampler in clip["samplers"]:
            for key in ("input", "output"):
                sampler[key] = copy(sampler[key])
    g["animations"] = source["animations"]
    g["buffers"][0]["byteLength"] = len(buf)
    payload = chunk(
        b"JSON", json.dumps(g, separators=(",", ":")).encode(), b" "
    ) + chunk(b"BIN\0", bytes(buf), b"\0")
    temp = dest.with_suffix(".tmp")
    temp.write_bytes(b"glTF" + pack("<II", 2, 12 + len(payload)) + payload)
    assert read(temp)[0]["animations"] == g["animations"]
    temp.replace(dest)
    print(dest, len(g["animations"]))


if __name__ == "__main__":
    for f in [
        a / "shen-zhao.glb",
        a / "spirits/faces/temple-keeper.glb",
        *(w / a / "townsfolk").glob("*.glb"),
    ]:
        restore(f)
