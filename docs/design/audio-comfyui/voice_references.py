"""Verify casting metadata or attach approved local reference files to a TTS batch."""
import argparse
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def read(path):
    return [json.loads(line) for line in path.read_text(encoding="utf-8-sig").splitlines()
            if line.strip()]


def validate(tasks):
    designs = read(HERE / "voice_design.jsonl")
    auditions = read(HERE / "voice_audition.jsonl")
    by_key = {r["reference_key"]: r for r in designs}
    sources = {r["id"]: r for r in tasks}
    keys = set(by_key)
    if not (len(designs) == len(auditions) == len(keys) == 18
            and keys == {r["reference_key"] for r in auditions}
            and keys == {r["reference_key"] for r in tasks}):
        raise ValueError("Unexpected number of voices or unmatched reference keys")
    for field in ("speaker", "reference_audio", "transcript_file", "text"):
        if len({d[field] for d in designs}) != len(keys):
            raise ValueError("Duplicate design field " + field)
    for row in tasks + auditions:
        design = by_key[row["reference_key"]]
        if any(row[k] != design[k] for k in ("speaker", "timbre")):
            raise ValueError(row["id"])
    for row in auditions:
        d = by_key[row["reference_key"]]
        src = sources[row["source_id"]]
        if (row["reference_text"] != d["text"] or row["reference_audio"] != d["reference_audio"]
                or any(row[k] != src[k] for k in ("text", "policy", "speaker", "reference_key"))
                or not all(d[k] and row[k] for k in ("prompt", "performance_prompt", "text"))):
            raise ValueError(row["id"])
    return by_key


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--check", action="store_true")
    group.add_argument("--root", type=Path, help="ComfyUI input directory")
    parser.add_argument("--queue", type=Path, help="Filtered JSONL from voice_batch.py")
    args = parser.parse_args()
    tasks = read(HERE / "voice_queue.jsonl")
    designs = validate(tasks)
    if args.check:
        print(f"{len(designs)} voices, {len(tasks)} matching tasks. Metadata only.")
        return
    selected = read(args.queue) if args.queue else [r for r in tasks if r["batch_default"]]
    if not selected:
        parser.error("Empty batch")
    # Check the entire selection before writing any output.
    for row in selected:
        d = designs.get(row.get("reference_key"))
        if not d or row.get("speaker") != d["speaker"] or row.get("workflow") != "tts":
            parser.error("Unexpected TTS task " + str(row.get("id")))
        audio = args.root / d["reference_audio"]
        transcript = args.root / d["transcript_file"]
        if not audio.is_file() or not transcript.is_file():
            parser.error(f"Need both {audio} and {transcript}")
        with audio.open("rb") as stream:
            header = stream.read(12)
        if header[:4] != b"RIFF" or header[8:] != b"WAVE" or audio.stat().st_size <= 44:
            parser.error(f"Expected a nonempty WAV file at {audio}")
        text = transcript.read_text(encoding="utf-8-sig").strip()
        if not text:
            parser.error(f"Empty transcript at {transcript}")
        row.update(reference_audio=d["reference_audio"], reference_text=text)
    for row in selected:
        sys.stdout.buffer.write((json.dumps(row, ensure_ascii=False) + "\n").encode("utf-8"))


if __name__ == "__main__":
    main()
