"""Validate the voice manifest and emit filtered UTF-8 JSONL to stdout."""
import argparse
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[2] / "prototypes/gui_deng_town"


def read(name):
    return [json.loads(line) for line in (HERE / name).read_text(encoding="utf-8").splitlines()]


def require(ok, label):
    if not ok:
        raise ValueError(label)


def normalized(s):
    return re.sub(r"[^一-龥]", "", s)


def check(rows):
    for field in ("id", "filename"):
        require(len({r[field] for r in rows}) == len(rows), field)
    by_id = {r["id"]: r for r in rows}
    for old in read("queue.jsonl"):
        if old["workflow"] == "tts":
            require(all(old[k] == by_id[old["id"]][k]
                        for k in ("speaker", "text", "filename", "asset")), old["id"])
    profiles = {}
    sources = {}
    for r in rows:
        uid = r["id"]
        require(r["filename"] == f"tts/{uid}.wav" and r["workflow"] == "tts", uid)
        require(normalized(r["text"]) and not re.search(r"[%a-zA-Z]", r["text"]), uid)
        require(all(r[k] and r[k] in r["prompt"] for k in
                    ("timbre", "emotion", "pace")), uid)
        require(r["duration_s"] > 0 and r["speed_cps"] > 0, uid)
        require(r["timing_review"] == bool(r["window_s"] and
                r["duration_s"] > r["window_s"] - .1), uid)
        require(r["batch_default"] == (r["policy"] == "primary" and
                not r["timing_review"]), uid)
        profile = (r["reference_key"], r["timbre"])
        require(profiles.setdefault(r["speaker"], profile) == profile, uid)
        if r["policy"] == "review":
            require(not r["source"] and r["status"] == "新增建议", uid)
            continue
        path = r["source"]
        if path not in sources:
            sources[path] = (GAME / path).read_text(encoding="utf-8").splitlines()
        line = sources[path][r["source_line"] - 1].strip()
        require(line == r["source_excerpt"], f"{uid} source changed")
        text = r["text"]
        if uid.startswith("voice_door_"):
            line = line.replace("%s", ["白日", "夜里", "早晚都"][int(uid[-1])-1])
        if uid.startswith("voice_account_"):
            require(all(normalized(part) in normalized("".join(sources[path]))
                        for part in text.split("，")), uid)
        else:
            require(normalized(text) in normalized(line), uid)
    require(len({v[0] for v in profiles.values()}) == len(profiles), "reference keys")
    lots = (GAME / "scenes/interiors/residents.gd").read_text(encoding="utf-8")
    for lot, raw in re.findall(r"^\s*(\d+):(\[.*\]),", lots, re.M):
        for phase, text in zip(("day", "night"), json.loads(raw)[2:]):
            uid = f"voice_home_{int(lot):02d}_{phase}"
            require(by_id[uid]["text"] == text, uid)
    for prefix, count in (("ending", 4), ("room", 7), ("return", 4),
                          ("familiar", 4), ("dusk", 4)):
        for i in range(1, count+1):
            require(f"voice_{prefix}{i}" in by_id, prefix)
    return len(profiles)


def main():
    rows = read("voice_queue.jsonl")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    for key in ("speaker", "arc", "policy"):
        parser.add_argument("--" + key, nargs="+", choices=sorted({r[key] for r in rows}))
    args = parser.parse_args()
    if args.check:
        print(f"{len(rows)} tasks, {check(rows)} profiles")
        return
    selected = [r for r in rows
                if (r["policy"] in args.policy if args.policy else r["batch_default"])
                and (not args.speaker or r["speaker"] in args.speaker)
                and (not args.arc or r["arc"] in args.arc)]
    if not selected:
        parser.error("No matching tasks. Include --policy optional for narration.")
    for row in selected:
        sys.stdout.buffer.write((json.dumps(row, ensure_ascii=False) + "\n").encode("utf-8"))


if __name__ == "__main__":
    main()
