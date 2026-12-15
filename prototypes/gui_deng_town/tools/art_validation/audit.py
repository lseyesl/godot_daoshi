"""Verify the four-phase matrix across two actual renderers, including camera parity."""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageStat

PLACES = "gate market inn desk quay bridge bamboo falls upper courtyard".split()
HOURS = dict(day=15, dusk=17.6, night=0, dawn=6.55)


def audit(compat, forward, output):
    runs = []
    for folder, renderer in [(compat, "gl_compatibility"), (forward, "forward_plus")]:
        views = json.loads((folder / "views.json").read_text())
        expected = {f"{place}-{hour}" for place in PLACES for hour in HOURS}
        if set(views) != expected:
            raise ValueError(f"{renderer} missing / unexpected {expected ^ set(views)}")
        for key, row in views.items():
            if row["renderer"] != renderer or row["debug"] or row["hour"] != HOURS[key.split("-")[-1]]:
                raise ValueError(f"{key} fallback, diagnostic mode or wrong time")
            with Image.open(folder / (key + ".png")) as image:
                row["resolution"] = image.size
                grey = image.convert("L")
                row["mean"] = ImageStat.Stat(grey).mean[0]
                if ImageStat.Stat(grey).stddev[0] < 2 or row["primitives"] <= 0 or row["draw_calls"] <= 0:
                    raise ValueError(f"{renderer} {key} blank or invalid counters")
        runs.append(views)
    rows = ["|机位|Compatibility 调用|Forward+ 调用|图元 GL / Vulkan|平均灰度 GL / Vulkan|",
            "|---|---:|---:|---:|---:|"]
    for key, a in runs[0].items():
        b = runs[1][key]
        for field in ("camera", "engine", "fov", "resolution"):
            if a[field] != b[field]:
                raise ValueError(f"{key} inconsistent {field}")
        rows.append(f"|{key}|{a['draw_calls']:.0f}|{b['draw_calls']:.0f}|"
                    f"{a['primitives']:.0f} / {b['primitives']:.0f}|{a['mean']:.1f} / {b['mean']:.1f}|")
    output.write_text("\n".join(rows) + "\n", encoding="utf8")
    print("Verified 40 camera pairs at", a["resolution"])
    for run in runs:
        print(a["engine"], run["gate-day"]["renderer"],
              "peak draws", max((v["draw_calls"], k) for k, v in run.items()),
              "peak primitives", max((v["primitives"], k) for k, v in run.items()))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("compat", "forward", "output"):
        parser.add_argument(name, type=Path)
    audit(**vars(parser.parse_args()))
