#!/usr/bin/env python3
"""summary.py LOG...: every number in the logs as its middle value and spread, per framework and measure.

Reads the lines the other scripts print: TIME and SEEN (series.sh), REL (release.sh), RUN (run.sh) and DEV
(devloop.js) and FRAMES. A round that was run again replaces the one before it, so give the reruns after the first log.
Give it one benchmark's file at a time: two may use the same names.

summary.py --frames frames-FRAMEWORK-ROUND.txt...  makes the FRAMES lines from SurfaceFlinger's frame statistics.
"""
import math, re
import statistics
import sys

values = {}


def put(key, round_, value):
    values.setdefault(key, {})[round_] = float(value)


def fields(words):
    return dict(w.split("=", 1) for w in words if "=" in w)


def frames(path):
    """The app's own layer: how many frames it showed in the eight flicks, and the time between two of them."""
    layer = histogram = None
    for line in open(path):
        if line.startswith("layerName"):
            layer = "com.example" in line or "com.anonymous" in line
        elif layer and line.startswith("present2present histogram"):
            histogram = []
        elif histogram == [] and "ms=" in line:
            histogram = [(int(a), int(b)) for a, b in re.findall(r"(\d+)ms=(\d+)", line)]
            count = sum(n for _, n in histogram)
            if not count:
                return ""
            found = [f"shown={count}"]
            for share, name in ((0.5, "middle"), (0.9, "p90")):
                seen = 0
                for ms, n in histogram:
                    seen += n
                    # The last bins hold the pauses between two flicks; the shares below them do not.
                    if seen >= share * count:
                        found.append(f"{name}={ms}")
                        break
            return " ".join(found)
    return ""


if sys.argv[1:2] == ["--frames"]:
    for path in sys.argv[2:]:
        fw, round_ = re.search(r"frames-(\w+)-(\d+)\.txt$", path).groups()
        print(f"FRAMES {fw} {round_} {frames(path)}")
    sys.exit()

for path in sys.argv[1:]:
    for line in open(path):
        w = line.split()
        if not w:
            continue
        f = fields(w)
        if w[0] == "TIME" and len(w) > 3:
            fw, mode, n = w[1], w[2], w[3]
            put((fw, mode, "new: build s"), n, f["build"])
            put((fw, mode, "new: downloaded MB"), n, int(f["bytes"]) / 1e6)
            put((fw, mode, "load"), n, f["load"])
        elif w[0] == "SEEN" and len(w) > 3:
            fw, mode, n = w[1], w[2], w[3]
            put((fw, mode, "new: on screen s"), n, f["run"])
            if "bytes" in f:
                put((fw, mode, "new: downloaded on device MB"), n, int(f["bytes"]) / 1e6)
        elif w[0] == "REL":
            put((w[1], w[2], "release s"), w[3], f["seconds"])
        elif w[0] == "RUN":
            for k, name in (("total", "start ms"), ("content", "start to content ms"), ("pss_kb", "memory MB"),
                            ("pss_after_kb", "memory after scrolling MB")):
                if re.fullmatch(r"\d+", f.get(k, "")):
                    put((w[1], "run", name), w[2], int(f[k]) / (1024 if k.startswith("pss") else 1))
        elif w[0] == "FRAMES":
            for k, name in (("shown", "frames shown"), ("middle", "frame time, middle ms"), ("p90", "frame time, 9 in 10 ms")):
                if k in f:
                    put((w[1], "run", name), w[2], f[k])
        elif w[0] in ("DEV", "FIRST"):
            # DEV [word|logic] framework where n; the oldest logs say no kind, and changed a word.
            kind, fw, where = w[1:4] if w[1] in ("word", "logic") else ["word"] + w[1:3]
            if w[0] == "FIRST":
                put((fw, where, f"first save, changed {kind}, s"), "1", f["seconds"])
            else:
                put((fw, where, f"changed {kind}, s"), w[4] if w[1] in ("word", "logic") else w[3], f["seconds"])

# New app to running: what was built, then what it took to see it.
for (fw, mode, name), rounds in list(values.items()):
    if name == "new: build s":
        seen = values.get((fw, mode, "new: on screen s"), {})
        for n, v in rounds.items():
            if n in seen:
                put((fw, mode, "new: total s"), n, v + seen[n])

for fw, mode, name in sorted(values, key=lambda k: (k[2], k[1], k[0])):
    v = sorted(values[(fw, mode, name)].values())
    p95 = f", 95 in 100 under {v[math.ceil(.95 * len(v)) - 1]:.2f}" if len(v) >= 20 else ""
    print(f"{name:32} {mode:8} {fw:14} {statistics.median(v):10.2f}  ({min(v):.2f} to {max(v):.2f}{p95}, n={len(v)})")
