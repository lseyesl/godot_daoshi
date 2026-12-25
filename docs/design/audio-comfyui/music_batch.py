"""Check the score list, select ComfyUI batches or render melody guides."""
import argparse
import json
from pathlib import Path
import struct
import sys
import wave

HERE = Path(__file__).resolve().parent
GAME = HERE.parent.parent.parent / "prototypes/gui_deng_town"


def load(name):
    return [json.loads(line) for line in (HERE / name).read_text(encoding="utf-8").splitlines()]


def validate(rows):
    def check(ok, label):
        if not ok:
            raise ValueError(label)

    for key in ("id", "filename", "prompt", "seed"):
        check(len(set(r[key] for r in rows)) == len(rows), key)
    ids = {r["id"]: r for r in rows}
    masters = [r for r in rows if r["is_master"]]
    check(len(masters) == len({r["theme_id"] for r in rows})
          == len({r["reference_audio"] for r in rows})
          == len({json.dumps(r["motif"]) for r in masters}), "motif collision")
    if (HERE / "voice_queue.jsonl").exists():
        check({r["arc"] for r in rows} == {r["arc"] for r in load("voice_queue.jsonl")}, "arc coverage")
    if (HERE / "queue.jsonl").exists():
        for old in load("queue.jsonl"):
            if old["workflow"] == "music":
                check(all(ids[old["id"]][k] == old[k] for k in
                          ("duration_s", "loop", "filename")), old["id"])
    for r in rows:
        uid = r["id"]
        m = ids[r["theme_master"]]
        check(m["is_master"] and m["bpm"] == r["reference_bpm"], uid)
        check(all(r[k] == m[k] for k in ("theme_id", "arc", "theme", "motif",
                  "reference_audio", "reference_midi", "meter", "mode")), uid)
        beats = int(r["meter"][0])
        check(sum(note["beats"] for note in r["motif"]) == beats, uid)
        check(r["mode"][0] in {n["note"][0] for n in r["motif"]}, uid)
        check(all(note["note"][0] in "CDEGA" for note in r["motif"]), uid)
        check(all(r[k] for k in ("trigger", "stop", "instruments", "variation",
                                 "protect", "prompt", "negative_prompt")), uid)
        times = [c["at_s"] for c in r["emotion_curve"]]
        check(len(times) == 3 and 0 == times[0] < times[1] < times[2] < r["duration_s"], uid)
        check(r["loop"] == (r["loop_mode"] == "seamless"), uid)
        if r["loop"]:
            cut = 60 * r["loop_bars"] * beats / r["bpm"]
            check(abs(cut - r["loop_end_s"]) < 1e-5 and cut <= r["duration_s"], uid)
        else:
            check(r["loop_end_s"] is None and r["loop_bars"] is None, uid)
        if GAME.is_dir():
            check((GAME / r["source"]).is_file(), r["source"])
    return len(masters)


def delta(value):
    data = [value & 127]
    while value > 127:
        value >>= 7
        data.insert(0, 128 | (value & 127))
    return bytes(data)


def render(r, root):
    # One measure twice, no accompaniment. MIDI quarter note = 480 ticks.
    import numpy as np
    bpm = r["bpm"]
    beat = 60 / bpm
    rate = 48000
    meter = int(r["meter"][0])
    track = bytearray(b'\x00\xff\x51\x03' + round(beat * 1e6).to_bytes(3, "big"))
    track.extend([0, 255, 88, 4, meter, 2, 24, 8])
    pcm = np.zeros(round(rate * (2 * meter * beat + .4)))
    offset = 0
    for note in r["motif"] * 2:
        name = note["note"]
        pitch = 12 * (int(name[1]) + 1) + "C D EF G A B".index(name[0])
        track.extend([0, 144, pitch, 76])
        track.extend(delta(round(480 * note["beats"])))
        track.extend([128, pitch, 0])
        length = beat * note["beats"]
        start = round(offset * rate)
        t = np.arange(round((length + .25) * rate)) / rate
        phase = 2 * np.pi * 440 * 2 ** ((pitch - 69) / 12) * t
        envelope = (1 - np.exp(-t / .006)) * np.exp(-1.6 * t / length)
        envelope *= np.clip(1 - (t - length) / .25, 0, 1) ** 2
        pcm[start:start + len(t)] += envelope * (np.sin(phase) + .19 * np.sin(2 * phase)
                                                 + .08 * np.sin(3 * phase))
        offset += length
    track.extend([0, 255, 47, 0])
    midi = root / r["reference_midi"]
    midi.parent.mkdir(parents=True, exist_ok=True)
    midi.write_bytes(struct.pack(">4sIHHH4sI", b"MThd", 6, 0, 1, 480, b"MTrk", len(track)) + track)
    with wave.open(str(root / r["reference_audio"]), "wb") as w:
        w.setparams((1, 2, rate, 0, "NONE", "not compressed"))
        w.writeframes((pcm * (15000 / np.max(np.abs(pcm)))).astype("<i2").tobytes())


def main():
    rows = load("music_queue.jsonl")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--guides", type=Path, help="Write MIDI and WAV references (needs numpy)")
    parser.add_argument("--masters", action="store_true")
    parser.add_argument("--policy", nargs="+", default=["game"],
                        choices=["game", "review", "disabled", "showcase", "all"])
    parser.add_argument("--arc", nargs="+", choices=sorted({r["arc"] for r in rows}))
    args = parser.parse_args()
    count = validate(rows)
    if args.guides:
        for r in rows:
            if r["is_master"]:
                render(r, args.guides)
    if args.check or args.guides:
        print(f"{count} themes, {len(rows)} cues validated")
        return
    batch = [r for r in rows if ("all" in args.policy or r["policy"] in args.policy)
             and (not args.arc or r["arc"] in args.arc) and (not args.masters or r["is_master"])]
    if not batch:
        parser.error("Empty selection. Check --policy.")
    for r in sorted(batch, key=lambda r: not r["is_master"]):
        sys.stdout.buffer.write((json.dumps(r, ensure_ascii=False) + "\n").encode("utf-8"))


if __name__ == "__main__":
    main()
