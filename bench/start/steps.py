"""The start cut into steps, median and range.

steps.py DIR        over the logs in DIR (first-N.log, later-N.log), as starts.sh leaves them
steps.py DIR --raw  the same logs as one line per start
steps.py FILE       the table again from such lines, as in raw.tsv
"""
import glob, os, re, statistics, sys


def read(path):
    at, sums, events, marks, extra = {}, [], [], {}, {}
    compile_ms = link_ms = 0.0
    for line in open(path):
        head = re.match(r"\s*([\d.]+)\s", line)
        clock = float(head.group(1)) * 1000 if head else 0
        if "BloodTrace: " in line:
            words = line.split("BloodTrace: ")[1].split()
            kind, name, value = words[0], words[1], float(words[2])
            if kind == "at":
                at.setdefault(name, []).append(value)
            elif kind == "sum":
                sums.append((name, value))
            elif kind == "base":
                extra["base"] = value
            elif kind == "compile":
                compile_ms += value
            elif kind == "link":
                link_ms += value
        elif "BloodStart: " in line:
            w = line.split("BloodStart: ")[1].split()
            marks = {w[i]: float(w[i + 1]) for i in range(0, len(w) - 1, 2)}
        elif "START u0" in line and "com.example.bench" in line:
            extra["start"] = clock
        elif "Displayed com.example.bench" in line:
            extra["displayed"] = clock
    base = extra["base"]
    t = lambda n, i=0: at[n][i] - base
    m = marks
    steps = [
        ("am start -> process exists", base - extra["start"]),
        ("process -> onCreate (Android, ART)", m["oncreate"]),
        ("activity, app.json", m["hostlib-in"] - m["oncreate"]),
        ("load libveinhost (first arm64 library)", m["hostlib"] - m["hostlib-in"]),
        ("fonts, views", m["content"] - m["hostlib"]),
        ("load libblood", t("dlopen-out") - t("dlopen-in")),
        ("open the app (Blood), plugins", m["plugins"] - m["code"]),
        ("wait for the surface (Android)", m["window"] - m["plugins"]),
        ("EGL: initialize, context", t("context") - t("egl-in")),
        ("window surface, make current", t("current") - t("context")),
        ("shaders: compile", compile_ms),
        ("shaders: link", link_ms),
        ("atlases, buffers", t("setup-out") - t("shaders")),
        ("frame 1: Blood draws (with its events)", t("present-in") - t("setup-out")),
    ]
    for i, label in ((0, "frame 1"), (1, "frame 2")):
        if i == 1:
            steps.append(("frame 2: Blood draws again", t("present-in", 1) - t("swapped", 0)))
        steps += [
            (label + ": finish what waits", t("idle", i) - t("present-in", i)),
            (label + ": clear", t("cleared", i) - t("idle", i)),
            (label + ": GL calls, with letters", t("drawn", i) - t("cleared", i)),
            (label + ": GPU draws (glFinish)", t("finished", i) - t("drawn", i)),
            (label + ": swap", t("swapped", i) - t("finished", i)),
        ]
    steps += [
        ("frame 2 swapped -> Displayed", extra["displayed"] - base - t("swapped", 1)),
        ("TOTAL am start -> Displayed", extra["displayed"] - extra["start"]),
    ]
    return steps


def table(rows):
    for kind in ("first", "later"):
        runs = [r for k, r in rows if k == kind]
        print(f"== {kind} ({len(runs)} starts)")
        for i, (name, _) in enumerate(runs[0]):
            v = [r[i][1] for r in runs]
            print(f"{name:42s} {statistics.median(v):6.0f}  ({min(v):.0f}-{max(v):.0f})")


if os.path.isfile(sys.argv[1]):
    lines = [l.rstrip("\n").split("\t") for l in open(sys.argv[1]) if "\t" in l]
    names = lines[0][1:]
    table([(l[0], list(zip(names, map(float, l[1:])))) for l in lines[1:]])
else:
    rows = [(k, read(p)) for k in ("first", "later") for p in sorted(glob.glob(f"{sys.argv[1]}/{k}-*.log"))]
    if "--raw" in sys.argv:
        print("\t".join(["start"] + [n for n, _ in rows[0][1]]))
        for k, r in rows:
            print("\t".join([k] + [f"{v:.1f}" for _, v in r]))
    else:
        table(rows)
