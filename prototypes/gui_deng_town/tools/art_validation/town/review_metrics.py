"""Compare the 41 paired main-scene views, excluding supplemental sign angles."""
import argparse
import csv
import json
import re
from pathlib import Path
from statistics import mean


def camera(row):
    return [float(n) for n in re.findall(r"-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?", row[0])] + row[1:5]


def compare(before, after, output):
    ref, new = [json.loads(path.read_text(encoding="utf-8")) for path in (before, after)]
    rows = []
    for key in sorted(ref):
        if key.startswith(("sign", "rain_")):
            continue
        a, b = ref[key], new[key]
        x, y = camera(a), camera(b)
        if len(x) != 16 or len(y) != 16:
            raise ValueError(f"Invalid camera {key}")
        error = max(abs(i-j) for i, j in zip(x, y))
        rows.append((key, a[5], b[5], b[5]-a[5], round(error, 6), error < .001,
                     b[10] if len(b) > 10 else ""))
    if len(rows) != 82 or len({r[0].rsplit("-", 1)[0] for r in rows}) != 41:
        raise ValueError("Expected 41 noon and midnight pairs")
    with output.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.writer(stream)
        writer.writerow(("view", "old_calls", "new_calls", "delta", "max_abs_error",
                         "same_camera_time_rain_exposure", "frame_primitives"))
        writer.writerows(rows)
    print("Reframed", [r[0] for r in rows if not r[5]])
    print("Over budget", [(r[0], r[2]) for r in rows if r[2] >= 1500])
    for group in (rows, [r for r in rows if r[5]]):
        if group:
            for col in (1, 2):
                values = [r[col] for r in group]
                print(len(group), col, round(mean(values), 2), max(values), sum(v >= 1500 for v in values))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("before", "after", "output"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    compare(args.before, args.after, args.output)
