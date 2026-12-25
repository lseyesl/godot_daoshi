"""Read-only consistency check for the project index, addons and live GLB inventory."""
import hashlib
import json
import re
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "prototypes/gui_deng_town"
DOCS = ROOT / "docs"
CATALOG = DOCS / "architecture/plugin-catalog.md"


def read(path):
    return path.read_text(encoding="utf-8")


def check_links(errors):
    pages = [ROOT / "README.md", ROOT / "AGENTS.md", DOCS / "README.md", CATALOG,
             DOCS / "architecture/reuse.md", DOCS / "standards/README.md",
             DOCS / "decisions/README.md", DOCS / "validation/audit.md",
             DOCS / "validation/actor-lod.md", DOCS / "validation/checks.md"]
    pages.extend([GAME / "README.md", GAME / "examples/README.md",
                  GAME / "scripts/bridge_study/README.md",
                  ROOT / "scripts/blender/environment/README.md",
                  ROOT / "scripts/blender/second/likeness.md"])
    for page in pages:
        if not page.is_file():
            errors.append(f"Missing page {page}")
            continue
        for link in re.findall(r'\]\(([^)]+)\)', read(page)):
            if "://" in link or link.startswith("#"):
                continue
            if not (page.parent / link.split("#")[0]).exists():
                errors.append(f"{page.name} -> {link}")


def check_catalog(errors):
    rows = re.findall(r'^\|\[([\w-]+)\]\([^)]+\)\|([^|]+)\|', read(CATALOG), re.M)
    versions = dict(rows)
    if len(rows) != len(versions):
        errors.append("Duplicate addon in catalog")
    installed = {p.name for p in (GAME / "addons").iterdir() if p.is_dir() and not p.name.startswith(".")}
    config = read(GAME / "project.godot").split("[editor_plugins]")[1].split("\n[")[0]
    enabled = set(re.findall(r'res://addons/([^/]+)/plugin.cfg', config))
    for name in sorted(installed | enabled | versions.keys()):
        if name not in installed or name not in versions:
            errors.append(f"{name}: installed={name in installed}, listed={name in versions}")
            continue
        cfg = GAME / "addons" / name / "plugin.cfg"
        if cfg.is_file() != (name in enabled):
            errors.append(f"{name}: registration differs from enabled list")
        version = "-"
        if cfg.is_file():
            match = re.search(r'(?m)^version\s*=\s*"?([^"\n]+)', read(cfg))
            version = match[1].strip() if match else "unknown"
        if version != versions[name]:
            errors.append(f"{name}: catalog {versions[name]}, installed {version}")
    print(f"addons {len(installed)}, enabled {len(enabled)}, catalog {len(rows)}")


def live_models():
    for key in ("shen_zhao", "innkeeper", "ferry_worker", "paper_artisan", "temple_keeper"):
        profile = read(GAME / "characters" / (key + ".tres"))
        model = re.search(r'model_scene = ExtResource\("([^"]+)"\)', profile)[1]
        refs = dict((i, p) for p, i in re.findall(r'path="res://([^"]+)" id="([^"]+)"', profile))
        yield GAME / refs[model], False
    actor = read(GAME / "scripts/characters/resident.gd")
    ids = json.loads(re.search(r'const IDS := (\[.*?\])', actor)[1])
    for key in ids:
        yield GAME / "assets/actors_runtime" / (key + ".scn"), True


def check_models(errors):
    clips = read(GAME / "characters/townsfolk.tres")
    required = set(json.loads(re.search(r'clips = .*?(\{.*\})', clips)[1]).values())
    audit = DOCS / "validation/audit.md"
    inventory = read(audit) if audit.exists() else ""
    names = set()
    channels = None
    packed = json.loads(read(GAME / "assets/actors_runtime/catalog.json"))
    report = read(DOCS / "validation/actor-lod.md")
    for path, resident in live_models():
        names.add(path)
        if not path.is_file():
            errors.append(f"Missing {path}")
            continue
        if path.suffix == ".scn":
            record = packed.pop(path.stem, None)
            if not record or hashlib.sha256(path.read_bytes()).hexdigest() != record["sha"]:
                errors.append(f"Run actor_lod.gd and refresh catalog for {path}")
                continue
            for level in (0, 1):
                bundle = path.with_name(f"{path.stem}-{level}.res")
                if not bundle.exists() or hashlib.sha256(bundle.read_bytes()).hexdigest() != record["tiers"][level]:
                    errors.append(f"Review streamed bundle {bundle}")
            row = "|" + path.stem + "|" + "|".join(f"{n:,}" for n in record["triangles"]) + "|"
            if row not in report:
                errors.append(f"Review runtime LOD counts {row}")
            path = GAME / record["source"]
            if not path.exists() or hashlib.sha256(path.read_bytes()).hexdigest() != record["source_sha"]:
                errors.append(f"Rebuild runtime model for {path}")
                continue
        with path.open("rb") as stream:
            magic, version, total, size, kind = struct.unpack("<4sIII4s", stream.read(20))
            if (magic, version, total, kind) != (b"glTF", 2, path.stat().st_size, b"JSON"):
                errors.append(f"Invalid GLB {path}")
                continue
            data = json.loads(stream.read(size))
        parts = [p for m in data["meshes"] for p in m["primitives"]]
        tris = sum(data["accessors"][p.get("indices", p["attributes"]["POSITION"])]["count"] // 3
                   for p in parts if p.get("mode", 4) == 4)
        keys = {k for m in data["meshes"] for k in m.get("extras", {}).get("targetNames", [])}
        if channels is None:
            channels = keys
        if len(keys) != 24 or keys != channels:
            errors.append(f"Check facial channels {path}")
        actions = {a["name"] for a in data.get("animations", [])}
        if resident and (len(required) != 7 or required - actions):
            errors.append(f"Check native clips {path}: {required - actions}")
        row = f"|{path.relative_to(GAME / 'assets')}|{tris:,}|"
        if row not in inventory:
            errors.append(f"Live inventory changed, review the baseline: {row}")
        print(path.relative_to(GAME), tris, len(parts), len(keys), len(actions))
    if packed:
        errors.append(f"Unused runtime entries {list(packed)}")
    if len(names) != 11:
        errors.append("Live cast changed, review the audit inventory")


if __name__ == "__main__":
    problems = []
    check_links(problems)
    if CATALOG.exists():
        check_catalog(problems)
    check_models(problems)
    if subprocess.run([sys.executable, "-B", "tools/sync_terraces.py", "--check"], cwd=GAME).returncode:
        problems.append("Check street parcel dimensions and generated plan")
    for problem in problems:
        print("CHECK", problem)
    raise SystemExit(int(bool(problems)))
