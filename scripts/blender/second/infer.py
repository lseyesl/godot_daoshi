"""Feed isolated RGBA wardrobe regions to the local ComfyUI nodes, one at a time."""

import os
import importlib
import sys
import time
from pathlib import Path

root = Path(sys.argv.pop(1))
sys.path[:0] = [str(root), str(root / "custom_nodes")]
import torch
from PIL import Image

nodes = importlib.import_module("ComfyUI-TripoSG.nodes")
w = Path(os.environ.get("RECAST_DIR",".local/recast/v02"))
(model,) = nodes.TripoSGModelLoader().load_model("VAST-AI/TripoSG")
with torch.inference_mode():
    for _ in range(1200):
        rows = (w / "parts.txt").read_text().splitlines()
        for line in rows:
            name, sheet, x0, y0, x1, y1 = line.split()
            out = w / "raw" / (name + ".glb")
            if out.exists():
                continue
            rgba = nodes.pil2tensor(
                Image.open(w / "refs" / (sheet + ".png")).convert("RGBA")
            )[:, int(y0) : int(y1), int(x0) : int(x1)].clone()
            rgba[..., 3][rgba[..., 3] < 0.13] = 0
            (x,) = nodes.TripoSGPrepareImage().prepare(rgba)
            nodes.tensor2pil(x).save(w / "raw" / (name + ".png"))
            start = time.monotonic()
            mesh, _ = nodes.TripoSGInference().run_inference(model, x, 0, 20, 7.0)
            mesh.export(str(out))
            print(
                name, len(mesh.faces), mesh.bounds, time.monotonic() - start, flush=True
            )
        if rows and len(rows) >= int(os.environ.get("RECAST_COUNT","11")):
            break
        time.sleep(4)
