"""Install the pinned Terrain3D release, without overwriting an existing add-on."""
from pathlib import Path
from hashlib import sha256
from tempfile import TemporaryDirectory
from urllib.request import urlopen
from zipfile import ZipFile
import sys

URL = "https://github.com/TokisanGames/Terrain3D/releases/download/v1.1.0-stable/Terrain3D_v1.1.0-stable.zip"
DIGEST = "51b78bc758f5759cbc8eaaab14e5cf4e8661717e265fdd760f5abf945f15b243"
target = Path(__file__).resolve().parents[1] / "addons" / "terrain_3d"
if target.exists():
    raise SystemExit(f"Already present, leaving untouched: {target}")
with TemporaryDirectory(dir=target.parent) as stage:
    archive = Path(stage) / "terrain.zip"
    if len(sys.argv) > 1:
        archive = Path(sys.argv[1])
    else:
        with urlopen(URL, timeout=120) as response:
            archive.write_bytes(response.read())
    if sha256(archive.read_bytes()).hexdigest() != DIGEST:
        raise SystemExit("Terrain3D release checksum mismatch")
    with ZipFile(archive) as src:
        src.extractall(stage)
    plugin = Path(stage) / "addons" / "terrain_3d"
    # Godot 4.7 headless editor may not provide this legacy display setting.
    slider = plugin / "src" / "double_slider.gd"
    old = 'var ds: int = es.get_setting("interface/editor/display_scale")'
    new = old + ' if es.has_setting("interface/editor/display_scale") else 0'
    slider.write_text(slider.read_text().replace(old, new))
    plugin.rename(target)
print("Installed Terrain3D v1.1.0 in", target)
