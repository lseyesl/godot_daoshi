"""Check the actual Godot Windows ZIP, including imported files behind remaps."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import zipfile

ROOT = Path(__file__).resolve().parents[2]
RUNTIME = "assets/actors_runtime/"


def check(archive):
    catalog = json.loads((ROOT / RUNTIME / "catalog.json").read_text(encoding="utf-8"))
    files = set(archive.namelist())
    problems = []
    manifest = RUNTIME + "catalog.json"
    if manifest in files and json.loads(archive.read(manifest)) != catalog:
        problems.append("Stale actor catalog")
    expected = {"project.binary", manifest}
    expected.update(RUNTIME + part + ".scn" for part in ("shen-left", "shen-right", "shen-rig"))
    for actor, info in catalog.items():
        source = info["source"]
        remap = (ROOT / (source + ".import")).read_text(encoding="utf-8")
        imported = re.search(r'^path="res://([^"]+)"', remap, re.MULTILINE)
        if not imported:
            problems.append("Missing editor import for " + source)
        elif {source, source + ".import", imported[1]} & files:
            problems.append("Authoring model in runtime pack: " + actor)
        for texture in (ROOT / source).parent.glob(actor + "_*.png.import"):
            if texture.relative_to(ROOT).as_posix() in files:
                problems.append("Authoring texture in runtime pack: " + texture.name)
        parts = {actor + ".scn": info["sha"]}
        for tier, digest in enumerate(info["tiers"]):
            parts[f"{actor}-{tier}.res"] = digest
        for part, digest in parts.items():
            name = RUNTIME + part
            expected.add(name)
            if name in files and hashlib.sha256(archive.read(name)).hexdigest() != digest:
                problems.append("Runtime content mismatch: " + part)

    for texture in (ROOT / RUNTIME / "paint").glob("*.png.import"):
        name = texture.relative_to(ROOT).as_posix()
        expected.add(name)
        if name in files:
            paths = re.findall(rb'^path(?:\.\w+)?="res://([^"]+)"', archive.read(name), re.MULTILINE)
            if not paths or not any(path.decode() in files for path in paths):
                problems.append("Missing texture payload: " + name)
    problems.extend("Missing " + name for name in sorted(expected - files))
    if problems:
        raise SystemExit("\n".join(problems))
    print(f"PASS {len(catalog)} runtime actors, streamed tiers, paint, rig and XR hands")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pack", type=Path)
    args = parser.parse_args()
    with zipfile.ZipFile(args.pack) as pack:
        check(pack)
