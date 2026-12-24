#!/usr/bin/env python3
"""Checks that glass moves with the content it scrolls in, on iOS.

  scroll_sync.py RECORDING.mp4 [--save DIR]

RECORDING is a screen recording of
example/integration_test/scroll_sync_app.dart. Every frame is compared,
block by block, with the page at rest at the same variant and scroll offset
(both read from the bar code): of an offset's resting frames, the one most
others agree with. A glass capsule left behind, or a row that blanks while it
scrolls, shows up as blocks far from it. Resting frames count too: the last
one before each step often catches iOS moving on in pieces. Prints one line
per variant and exits 1 when any frame is out of step.
"""

import argparse
import json
import pathlib
import subprocess
import sys

import numpy as np

VARIANTS = ["native", "batch", "shader", "native-sheet", "batch-sheet",
            "shader-sheet", "bars", "bars-batch", "bars-shader",
            "bars-shader-batch", "lag", "sheet-over-bar", "batch-mixed",
            "bars-all-shader", "mixed"]
VARIANT_BITS, OFFSET_BITS = 4, 7
CELLS = 3 + VARIANT_BITS + 1 + OFFSET_BITS + 2
BLOCK = 12
# Mean difference (of 255) over a block that counts as out of step.
LIMIT = 24
# Under a navigation bar's title the content blurs away over 200 ms once the
# page scrolls: these blocks (rows, columns) are left out on pages with bars.
EDGE = (4, 28)


def size(path):
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries",
         "stream=width,height", "-of", "json", path],
        capture_output=True, check=True, text=True).stdout
    s = json.loads(out)["streams"][0]
    return s["width"], s["height"]


def frames(path, w, h):
    p = subprocess.Popen(
        ["ffmpeg", "-v", "fatal", "-i", path, "-fps_mode", "passthrough",
         "-vf", f"scale={w}:{h}:flags=area", "-f", "rawvideo", "-pix_fmt",
         "rgb24", "-"], stdout=subprocess.PIPE)
    n = w * h * 3
    while len(b := p.stdout.read(n)) == n:
        yield np.frombuffer(b, np.uint8).reshape(h, w, 3)


def decode(row):
    """(variant, moving, offset) of a row of pixels, or None."""
    w = len(row)
    g = [row[int((i + .5) * w / CELLS)].mean() for i in range(CELLS)]
    if any(60 < x < 195 for x in g):
        return None
    b = [1 if x < 128 else 0 for x in g]
    if b[:2] != [1, 0] or b[-2:] != [0, 1] or sum(b[2:-2]) % 2:
        return None
    v = int("".join(map(str, b[2:2 + VARIANT_BITS])), 2)
    o = int("".join(map(str, b[3 + VARIANT_BITS:-3])), 2)
    return (v, b[2 + VARIANT_BITS], o) if v < len(VARIANTS) else None


def find_code(f, inset):
    """(row, code) of the first bar code in the frame, or None."""
    for y in range(50, 260, 4):
        a, b = (decode(f[i, inset:f.shape[1] - inset]) for i in (y, y + 8))
        if a and a == b:
            return y, a
    return None


def blocks(a, b):
    d = np.abs(a.astype(int) - b).mean(2)
    h, w = (n // BLOCK * BLOCK for n in d.shape)
    return d[:h, :w].reshape(h // BLOCK, BLOCK, w // BLOCK, BLOCK).mean((1, 3))


def off(a, b, bars=False):
    """How many blocks of [a] are far from [b]."""
    far = blocks(a, b) > LIMIT
    if bars:
        far[:EDGE[0], :EDGE[1]] = False
    return int(far.sum())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("recording")
    ap.add_argument("--save", type=pathlib.Path)
    a = ap.parse_args()
    w, h = size(a.recording)
    w, h = 402, round(402 * h / w)
    frames_at = {}  # (variant, offset) -> [(moving, picture)]
    for f in frames(a.recording, w, h):
        # A page's bar code spans the screen, a sheet's its inset width.
        found = find_code(f, 0) or find_code(f, 8)
        if not found:
            continue
        y, (v, m, o) = found
        # Below the bar code, above the home indicator.
        frames_at.setdefault((v, o), []).append(
            (m, f[y + 30:h - 40].copy()))
    failed, seen = False, 0
    for v, name in enumerate(VARIANTS):
        total, bad, worst = [0, 0], [0, 0], (0, None)
        bars = name.startswith("bars")
        for (fv, o), got in sorted(frames_at.items(), key=lambda i: i[0]):
            rest = [c for m, c in got if not m] if fv == v else []
            if not rest:
                continue
            # A sheet sliding in or out has its bar code elsewhere.
            shape = rest[len(rest) // 2].shape
            got = [(m, c) for m, c in got if c.shape == shape]
            rest = [c for c in rest if c.shape == shape]
            still = max(rest, key=lambda c: sum(
                off(c, d, bars) == 0 for d in rest))
            for m, c in got:
                n = off(c, still, bars)
                total[m] += 1
                bad[m] += n > 0
                if n > worst[0]:
                    worst = (n, (o, c, still))
        if not total[1]:
            continue
        seen += 1
        failed |= any(bad)
        print(f"{name}: {bad[1]} of {total[1]} moving and {bad[0]} of "
              f"{total[0]} resting frames out of step, worst {worst[0]} blocks"
              + (f" at offset {worst[1][0]}" if worst[1] else ""))
        if a.save and worst[1]:
            from PIL import Image
            a.save.mkdir(parents=True, exist_ok=True)
            Image.fromarray(np.hstack(worst[1][1:])).save(
                a.save / f"{name}.png")
    if not seen:
        sys.exit("no variant found in the recording")
    sys.exit(failed)


if __name__ == "__main__":
    main()
