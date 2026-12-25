"""Build playable GNM characters from V08 and the pre-migration GLBs (8e4e49f).

Usage: python runtime.py OLD_ASSETS V08_MODELS STAGING_ASSETS
All coordinates below are glTF metres, Y up. Keep the original motion tracks
in their authored local bases. Never rebuild a source file in place.
"""
import copy
import json
import struct
import sys
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation

HEIGHT = {
    "shen-zhao": 1.779,
    "keeper": 1.72,
    "ferry-worker": 1.76,
    "paper-artisan": 1.61,
    "temple-keeper": 1.61,
    "butcher": 1.76,
    "elder": 1.42,
    "trader": 1.61,
    "embroiderer": 1.67,
    "scholar": 1.89,
    "physician": 1.76
}


class Asset:

    def __init__(self, path):
        with path.open("rb") as f:
            magic, version, _, size, kind = struct.unpack("<4s4I", f.read(20))
            assert magic == b"glTF" and version == 2 and kind == 0x4e4f534a
            self.doc = json.loads(f.read(size))
            length, kind = struct.unpack("<II", f.read(8))
            assert kind == 0x004e4942
            self.data = bytearray(f.read(length))
        self.nodes = self.doc["nodes"]
        self.skin, = self.doc["skins"]
        self.joints = self.skin["joints"]
        self.by_name = {self.nodes[i]["name"]: i for i in self.joints}
        self.parent = {j: i for i, o in enumerate(self.nodes) for j in o.get("children", [])}
        self.frame = {}

        def visit(i):
            if i not in self.frame:
                o = self.nodes[i]
                assert "matrix" not in o and np.allclose(o.get("scale", 1), 1, atol=.002)
                t = np.eye(4)
                t[:3, :3] = Rotation.from_quat(o.get("rotation", [0, 0, 0, 1])).as_matrix()
                t[:3, 3] = o.get("translation", [0, 0, 0])
                self.frame[i] = visit(self.parent[i]) @ t if i in self.parent else t
            return self.frame[i]

        for i in self.joints:
            visit(i)

    def array(self, i):
        a = self.doc["accessors"][i]
        view = self.doc["bufferViews"][a["bufferView"]]
        assert "byteStride" not in view and "sparse" not in a
        size = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        offset = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(self.data,
                             dtype={
                                 5126: "<f4",
                                 5121: "u1",
                                 5123: "<u2"
                             }[a["componentType"]],
                             count=a["count"] * size,
                             offset=offset).reshape(-1, size).copy()

    def add(self, values, kind):
        a = np.ascontiguousarray(values, dtype="<f4")
        views = self.doc["bufferViews"]
        views.append(dict(buffer=0, byteOffset=len(self.data), byteLength=a.nbytes))
        self.data.extend(a.tobytes())
        entry = dict(bufferView=len(views) - 1, componentType=5126, count=len(a), type=kind)
        if kind == "SCALAR":
            entry.update(min=[float(a.min())], max=[float(a.max())])
        self.doc["accessors"].append(entry)
        return len(self.doc["accessors"]) - 1

    def replace(self, i, x):
        a = self.doc["accessors"][i]
        v = self.doc["bufferViews"][a["bufferView"]]
        offset = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        data = x.astype(self.array(i).dtype).tobytes()
        assert len(data) == v["byteLength"]
        self.data[offset:offset + len(data)] = data
        if "min" in a:
            a.update(min=x.min(0).tolist(), max=x.max(0).tolist())

    def save(self, path):
        self.doc["buffers"][0]["byteLength"] = len(self.data)
        raw = json.dumps(self.doc, separators=(",", ":"), allow_nan=False).encode()
        raw += b" " * (-len(raw) % 4)
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("wb") as f:
            f.write(
                struct.pack("<4s4I", b"glTF", 2, 28 + len(raw) + len(self.data), len(raw),
                            0x4e4f534a))
            f.write(raw)
            f.write(struct.pack("<II", len(self.data), 0x004e4942))
            f.write(self.data)


def adapt_rig(old, new, hero, scale, height, key):
    names = {
        "pelvis": "hips",
        "spine": "spine_1",
        "chest": "spine_3",
        "neck": "neck",
        "head": "head"
    }
    for suffix, side in ((".l", "left_"), (".r", "right_")):
        for role, joint in zip(
            ("clavicle", "upperarm", "forearm", "hand", "thigh", "shin", "foot", "toes"),
            ("shoulder", "arm", "elbow", "hand", "leg", "knee", "foot", "toe_base")):
            names[role + suffix] = side + joint
    root = new.parent[new.by_name["hips"]]
    new.nodes[root]["name"] = old.nodes[old.parent[old.joints[0]]]["name"]
    for frame in new.frame.values():
        frame[:3, 3] *= scale
    source_scale = 1 if hero else height
    mapping = {}
    for j in old.joints:
        name = old.nodes[j]["name"]
        role = name.lower().replace("_", "")
        if role in names:
            i = new.by_name[names[role]]
        else:
            i = len(new.nodes)
            new.nodes.append({})
            new.joints.append(i)
            new.frame[i] = old.frame[j].copy()
            new.frame[i][:3, 3] = (old.frame[j][:3, 3] + [0, 0 if hero else .5, 0]) * source_scale
        mapping[j] = i
        new.nodes[i]["name"] = name
        new.frame[i][:3, :3] = old.frame[j][:3, :3]
        if hero and (role == "pelvis" or role.startswith(("thigh", "shin", "foot", "toes"))):
            new.frame[i] = old.frame[j].copy()
    for j, i in mapping.items():
        new.parent[i] = mapping.get(old.parent[j], root)
        role = old.nodes[j]["name"].lower()
        if role.startswith(("hem.", "sleeve.", "fingers.")):
            parent = new.parent[i]
            new.frame[i][:3, 3] = new.frame[parent][:3, 3] + source_scale * (
                old.frame[j][:3, 3] - old.frame[old.parent[j]][:3, 3])
        if role.startswith("fingers."):
            side = "left" if role.endswith(".l") else "right"
            for digit in ("index", "middle", "ring", "pinky"):
                new.parent[new.by_name[side + "_hand_" + digit + "_1"]] = i
    # A weighted lift joint lets the lower edge clear steps independently of planted feet.
    if key in ("trader", "paper-artisan", "elder", "scholar", "embroiderer"):
        lift = len(new.nodes)
        new.nodes.append({"name": "SkirtLift"})
        new.joints.append(lift)
        new.parent[lift] = new.by_name["hips"]
        new.frame[lift] = new.frame[new.parent[lift]].copy()
    for i in new.joints + [root]:
        new.nodes[i].pop("children", None)
    for i, parent in new.parent.items():
        new.nodes[parent].setdefault("children", []).append(i)
    for i in new.joints:
        new.nodes[i].pop("scale", None)
        local = np.linalg.inv(new.frame[new.parent[i]]) @ new.frame[i]
        new.nodes[i].update(translation=local[:3, 3].tolist(),
                            rotation=Rotation.from_matrix(local[:3, :3]).as_quat().tolist())
    inv = np.stack([np.linalg.inv(new.frame[i]).T for i in new.joints])
    new.skin["inverseBindMatrices"] = new.add(inv, "MAT4")
    return mapping, source_scale


def clips(old, new, mapping, ratio):
    if not old.doc.get("animations"):
        return
    new.doc["animations"] = copy.deepcopy(old.doc["animations"])
    for anim in new.doc["animations"]:
        samplers = []
        times = {}
        for c in anim["channels"]:
            s = anim["samplers"][c["sampler"]].copy()
            j = c["target"]["node"]
            i = mapping[j]
            c["target"]["node"] = i
            if s["input"] not in times:
                times[s["input"]] = new.add(old.array(s["input"]), "SCALAR")
            s["input"] = times[s["input"]]
            values = old.array(s["output"])
            if c["target"]["path"] == "translation":
                values = (values - old.nodes[j].get(
                    "translation", [0, 0, 0])) * ratio + new.nodes[i]["translation"]
            s["output"] = new.add(values, "VEC4" if values.shape[1] == 4 else "VEC3")
            c["sampler"] = len(samplers)
            samplers.append(s)
        anim["samplers"] = samplers


def cloth(new, attr, height):
    pt = new.array(attr["POSITION"]) / height
    x, y, z = pt.T
    joints = new.array(attr["JOINTS_0"])
    weights = new.array(attr["WEIGHTS_0"])
    slots = {new.nodes[i]["name"]: k for k, i in enumerate(new.joints)}
    extra = []
    for side, sign in (("L", 1), ("R", -1)):
        for name, driver, mix in [("Sleeve", "forearm", np.clip((x * sign - .08) * 8, 0, .76)),
                                  ("Hem", "thigh", np.clip(
                                      (.48 - y) * 4, 0, .68) * np.clip(.5 + x * sign * 12, 0, 1))]:
            bone = name + "." + side
            if bone not in slots:
                continue
            if name == "Sleeve":
                influence = (weights * (joints == slots[driver + "." + side])).sum(1)
                mix *= influence
            extra.append((slots[bone], mix))
    if "Sash" in slots:
        extra.append((slots["Sash"], .54 * np.clip((.53 - y) * 14, 0, 1) * np.clip(
            (z - .035) * 24, 0, 1) * np.clip((.046 - abs(x)) * 50, 0, 1)))
    if "SkirtLift" in slots:
        extra.append((slots["SkirtLift"], .72 * np.clip((.38 - pt[:, 1] * height) / .17, 0, 1)))
    if not extra:
        return
    for slot, mix in extra:
        weights = np.column_stack([weights * (1 - mix[:, None]), mix])
        joints = np.column_stack([joints, np.full(len(pt), slot)])
    top = np.argsort(-weights, axis=1)[:, :4]
    weights = np.take_along_axis(weights, top, axis=1)
    joints = np.take_along_axis(joints, top, axis=1)
    new.replace(attr["JOINTS_0"], joints)
    new.replace(attr["WEIGHTS_0"], weights / weights.sum(1, keepdims=True))


def convert(source, models, destination, key, height):
    directory = {
        "shen-zhao": "",
        "keeper": "spirits/innkeeper",
        "paper-artisan": "spirits/faces",
        "temple-keeper": "spirits/faces",
        "ferry-worker": "spirits/faces"
    }.get(key, "townsfolk")
    path = source / directory / (key + ".glb")
    out = destination / path.relative_to(source)
    if out.resolve() in (path.resolve(), (models / path.name).resolve()):
        raise ValueError("Use a separate staging directory")
    old = Asset(path)
    new = Asset(models / path.name)
    assert len(new.joints) == 92, "Expected the V08 skeleton"
    faces = [m for m in new.doc["meshes"] if m.get("weights")]
    assert len(faces) == 1 and faces[0]["weights"] == [0] * 24
    if directory == "townsfolk":
        assert {a["name"]
                for a in old.doc["animations"]
                } == {"Trade", "Stride", "Run", "Bow", "Reach", "Turn", "Sit"}
    if key == "temple-keeper":
        assert "Animation" in {a["name"] for a in old.doc["animations"]}
    hero = key == "shen-zhao"
    meshes = new.doc["meshes"]
    pos = {p["attributes"]["POSITION"] for m in meshes for p in m["primitives"]}
    scale = height / max(new.array(i)[:, 1].max() for i in pos)
    mapping, ratio = adapt_rig(old, new, hero, scale, height, key)
    clips(old, new, mapping, ratio)
    for i in pos:
        new.replace(i, new.array(i) * scale)
    for m in meshes:
        for p in m["primitives"]:
            for target in p.get("targets", []):
                i = target["POSITION"]
                if "sparse" not in new.doc["accessors"][i]:
                    new.replace(i, new.array(i) * scale)
                else:
                    a = new.doc["accessors"][i]
                    v = new.doc["bufferViews"][a["sparse"]["values"]["bufferView"]]
                    arr = np.frombuffer(new.data,
                                        "<f4",
                                        count=3 * a["sparse"]["count"],
                                        offset=v["byteOffset"])
                    arr *= scale
                    del arr
                    for k in ("min", "max"):
                        if k in a: a[k] = (np.array(a[k]) * scale).tolist()
            if m["name"].startswith("Shoe"):
                attr = p["attributes"]
                points = new.array(attr["POSITION"])
                if hero:
                    # Round the leading edge so toe-off clears the floor.
                    points[:, 1] += .022 * np.clip((points[:, 2] - .142) / .045, 0, 1)**2
                    new.replace(attr["POSITION"], points)
                side = "L" if points[:, 0].mean() > 0 else "R"
                bind = new.joints.index(mapping[old.by_name[("Toes." if hero else "toes.") + side]])
                joints = new.array(attr["JOINTS_0"])
                weights = new.array(attr["WEIGHTS_0"])
                joints[:, 1] = bind
                weights[:, 1] = np.clip(
                    (points[:, 2] - new.frame[new.joints[bind]][2, 3] + .012) / .035, 0, 1)
                weights[:, 0] = 1 - weights[:, 1]
                new.replace(attr["JOINTS_0"], joints)
                new.replace(attr["WEIGHTS_0"], weights)
            if m["name"].startswith("Tailored_"):
                attr = p["attributes"]
                cloth(new, attr, height)
                if hero:
                    material = copy.deepcopy(new.doc["materials"][p["material"]])
                    material["name"] = "Blue-grey robe GNM"
                    p["material"] = len(new.doc["materials"])
                    new.doc["materials"].append(material)
                    uv = new.array(attr["POSITION"])[:, :2].copy()
                    uv[:, 1] = 1 - uv[:, 1]
                    attr["TEXCOORD_1"] = new.add(uv, "VEC2")
    for node in new.nodes:
        if node.get("name") == "Bronze bell":
            node["name"] = "Bell"
    print(key,
          len(new.joints),
          sum(len(new.array(p["indices"])) // 3 for m in meshes for p in m["primitives"]),
          flush=True)
    assert len(set(new.joints)) == len(new.joints)
    assert all(np.isfinite(new.frame[i]).all() for i in new.joints)
    new.save(out)


if __name__ == "__main__":
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    for key, height in HEIGHT.items():
        convert(*map(Path, sys.argv[1:4]), key, height)
