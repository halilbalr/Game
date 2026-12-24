#!/usr/bin/env python3
"""Hears the mouth's shapes in every recorded line and writes them beside
its lip track.

    python3 tools/audio/make_lips.py --rhubarb PATH [--mission duel] [--only duel/paris_1]

For each line of assets/data/missions/*.json that has a recording, Rhubarb
Lip Sync (Daniel S. Wolf, MIT; https://github.com/DanielSWolf/rhubarb-lip-sync)
listens to assets/audio/voice/<mission>/<key>.wav with the line's own words
to go by, and its timed mouth cues are written into
assets/audio/voice/<mission>/lips.json as a third channel after the open and
wide digits: one letter per 1/30 s, A to H and X (see src/actors/viseme.gd).

Run it after tools/audio/make_voices.py. A line is heard again only when its
recording or its words have changed, unless --all is given: what was heard
is remembered by checksum under --cache. Only the letters ship with the
game; Rhubarb itself does not. Build it from source with CMake, or take a
release, and point --rhubarb at the program (its res/ folder beside it).
"""

import argparse
import hashlib
import json
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MISSIONS = ROOT / "assets" / "data" / "missions"
VOICE = ROOT / "assets" / "audio" / "voice"
RATE = 30
# The mouth is ahead of the sound it makes: letters are moved this many
# steps forward, as make_voices.py moves its digits.
LEAD = 2


def hear(rhubarb: str, wav: Path, words: str) -> list:
    """Rhubarb's cues for one recording: [[start, end, letter], ...]."""
    with tempfile.TemporaryDirectory() as d:
        said = Path(d) / "said.txt"
        said.write_text(words, encoding="utf-8")
        run = subprocess.run([rhubarb, "-q", "-f", "json", "-d", str(said), "--threads", "1",
                              "--extendedShapes", "GHX", str(wav)], capture_output=True, text=True)
    if run.returncode:
        raise RuntimeError(f"{wav.name}: {run.stderr.strip()[-300:]}")
    return [[c["start"], c["end"], c["value"]] for c in json.loads(run.stdout)["mouthCues"]]


def letters(cues: list, count: int) -> str:
    """The cues as [count] letters, each the shape that holds the middle of
    its step, but no shape lost for being shorter than a step."""
    out = ["X"] * count
    for start, end, value in cues:
        a = int(round(start * RATE)) - LEAD
        b = max(int(round(end * RATE)) - LEAD, a + 1)
        for i in range(max(a, 0), min(b, count)):
            out[i] = value
    return "".join(out)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--rhubarb", required=True, help="the rhubarb program")
    ap.add_argument("--mission", default="")
    ap.add_argument("--only", default="", help="mission/key")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--cache", default=str(Path(tempfile.gettempdir()) / "rhubarb_heard"))
    ap.add_argument("--all", action="store_true", help="hear every line again")
    opts = ap.parse_args()
    cache = Path(opts.cache)
    cache.mkdir(parents=True, exist_ok=True)

    jobs = []
    for path in sorted(MISSIONS.glob("*.json")):
        lines = json.loads(path.read_text(encoding="utf-8")).get("lines", {})
        for key, entry in lines.items():
            wav = VOICE / path.stem / f"{key}.wav"
            if not wav.exists() or (opts.mission and opts.mission != path.stem) \
                    or (opts.only and opts.only != f"{path.stem}/{key}"):
                continue
            mark = hashlib.sha256(wav.read_bytes() + entry[1].encode("utf-8")).hexdigest()[:24]
            jobs.append((path.stem, key, wav, entry[1], cache / f"{mark}.json"))

    def one(job):
        mission, key, wav, words, kept = job
        if opts.all or not kept.exists():
            kept.write_text(json.dumps(hear(opts.rhubarb, wav, words)))
        return mission, key, json.loads(kept.read_text())

    with ThreadPoolExecutor(opts.jobs) as pool:
        heard = list(pool.map(one, jobs))
    tracks: dict = {}
    for mission, key, cues in heard:
        path = VOICE / mission / "lips.json"
        if mission not in tracks:
            tracks[mission] = json.loads(path.read_text())
        parts = tracks[mission][key].split("|")
        tracks[mission][key] = "|".join(parts[:2] + [letters(cues, len(parts[0]))])
    for mission, data in tracks.items():
        (VOICE / mission / "lips.json").write_text(json.dumps(data, indent=0) + "\n")
    print(f"{len(heard)} lines in {len(tracks)} missions")


if __name__ == "__main__":
    sys.exit(main())
