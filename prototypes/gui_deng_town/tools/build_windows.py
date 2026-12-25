"""Build with the runtime extensions, without loading editor-only tools."""
import argparse
from pathlib import Path
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument("out", type=Path)
args = parser.parse_args()
out = args.out.resolve()
out.mkdir(parents=True, exist_ok=True)
if root in out.parents or root == out:
    parser.error("Build outside the project directory")
if not (root / "addons/terrain_3d/terrain.gdextension").exists():
    parser.error("First run python3 tools/install_terrain3d.py")
with tempfile.TemporaryDirectory() as tmp:
    stage = Path(tmp)
    for source in root.iterdir():
        if source.name.startswith(".") or source.name == "project.godot":
            continue
        (stage / source.name).symlink_to(source, target_is_directory=source.is_dir())
    config = (root / "project.godot").read_text()
    # Terrain3D's editor export hook expects an active edited scene in headless mode.
    config = "\n".join(line for line in config.splitlines() if not line.startswith("enabled=PackedStringArray("))
    (stage / "project.godot").write_text(config+"\n")
    cmd = ["godot", "--headless", "--path", tmp]
    subprocess.run(cmd+["--import"], check=True)
    subprocess.run(cmd+["--export-release", "Windows Desktop", str(out / "GuiDeng.exe")], check=True)
