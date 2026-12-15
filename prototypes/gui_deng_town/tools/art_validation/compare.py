"""Compare two matching capture.gd folders. Requires Pillow."""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat


def compare(before, after, output):
    old, new = [json.loads((p / "views.json").read_text()) for p in (before, after)]
    if not old or old.keys() != new.keys():
        raise ValueError(f"Missing or unmatched views: {old.keys() ^ new.keys()}")
    rows = ["|机位|绘制调用（前 → 后）|变化|图元（前 → 后）|平均灰度差（0–255）|",
            "|---|---:|---:|---:|---:|"]
    output.mkdir(exist_ok=True, parents=True)
    for key in sorted(old):
        a, b = old[key], new[key]
        for field in ("camera", "hour", "fov", "debug", "renderer", "engine"):
            if field in a and field in b and a[field] != b[field]:
                raise ValueError(f"{key}: mismatched {field}")
            if field in ("camera", "hour", "fov", "debug") and field not in a.keys() & b.keys():
                raise ValueError(f"{key}: missing {field}")
        images = [Image.open(p / f"{key}.png").convert("RGB") for p in (before, after)]
        w, h = images[0].size
        if images[1].size != (w, h) or any(im.convert("L").getextrema()[1] -
                im.convert("L").getextrema()[0] < 3 for im in images):
            raise ValueError(f"{key}: inconsistent size or empty image")
        diff = ImageChops.difference(*(im.convert("L") for im in images))
        d1, d2 = int(a["draw_calls"]), int(b["draw_calls"])
        rows.append(f'|{key}|{d1} → {d2}|{d2/d1-1:+.1%}|{int(a["primitives"])} → '
                    f'{int(b["primitives"])}|{ImageStat.Stat(diff).mean[0]:.2f}|')
        pair = Image.new("RGB", (2*w, h+40), "#191d23")
        for i, label in enumerate(("Before", "After")):
            pair.paste(images[i], (w*i, 40))
            ImageDraw.Draw(pair).text((w*i+18, 12), f"{label}    {key}    {d1 if not i else d2} draws",
                                      fill="white", font_size=17)
        pair.save(output / f"{key}.jpg", quality=94)
        diff.point(lambda v: min(255, v*4)).save(output / f"{key}-delta.png")
    (output / "metrics.md").write_text("\n".join(rows) + "\n", encoding="utf8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("before", "after", "output"):
        parser.add_argument(name, type=Path)
    compare(**vars(parser.parse_args()))
