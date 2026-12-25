"""Run the local ComfyUI TripoSG nodes in process, serially."""

import importlib, sys, time
from pathlib import Path

root = Path(sys.argv.pop(1))
sys.path[:0] = [str(root), str(root / "custom_nodes")]
import torch
from PIL import Image

nodes = importlib.import_module("ComfyUI-TripoSG.nodes")
w = Path(".local/recast")
(model,) = nodes.TripoSGModelLoader().load_model("VAST-AI/TripoSG")
with torch.inference_mode():
    for f in sorted(w.glob("*.png"), key=lambda x: x.stem != "shen-zhao"):
        out = f.with_suffix(".glb")
        if out.exists() or f.stem.startswith("_"):
            continue
        img = Image.open(f).convert("RGBA")
        print(f, img.getbbox())
        assert all(0 < a < 512 for a in img.getbbox())
        (x,) = nodes.TripoSGPrepareImage().prepare(nodes.pil2tensor(img))
        nodes.tensor2pil(x).save(w / ("_" + f.name))
        start = time.monotonic()
        mesh, _ = nodes.TripoSGInference().run_inference(model, x, 0, 20, 7.0)
        mesh.export(str(out))
        print(f, len(mesh.faces), mesh.bounds, time.monotonic() - start, flush=True)
