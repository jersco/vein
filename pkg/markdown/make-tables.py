#!/usr/bin/env python3
"""Writes entities.blood and punct.blood, the two tables the parser needs. Run it in this folder."""
import html.entities, sys, unicodedata

def rows(items, per):
    return "".join("    " + ", ".join(items[i:i + per]) + ",\n" for i in range(0, len(items), per))

names = sorted((n[:-1] for n in html.entities.html5 if n.endswith(";")), key=lambda n: n.encode())
packed = []
for n in names:
    value = html.entities.html5[n + ";"]
    packed.append("0x%X" % (ord(value[0]) | (ord(value[1]) << 32 if len(value) > 1 else 0)))
open("entities.blood", "w").write(
    "/// Every named character reference of HTML, by name in byte order. Made by make-tables.py; do not edit.\n"
    "namespace markdown\n\n"
    f"priv const ENTITY_NAMES: [str; {len(names)}] = [\n" + rows(['"%s"' % n for n in names], 8) + "]\n\n"
    "/// The first scalar in the low half, the second, if the name stands for two, in the high half.\n"
    f"priv const ENTITY_VALUES: [u64; {len(names)}] = [\n" + rows(packed, 8) + "]\n")

ranges = []
for cp in range(0x80, sys.maxunicode + 1):
    if unicodedata.category(chr(cp))[0] in "PS":
        if ranges and ranges[-1][1] == cp - 1: ranges[-1][1] = cp
        else: ranges.append([cp, cp])
open("punct.blood", "w").write(
    f"/// The code points past ASCII that Unicode {unicodedata.unidata_version} calls punctuation or symbols, as pairs of\n"
    "/// first and last. Made by make-tables.py; do not edit.\n"
    "namespace markdown\n\n"
    f"priv const PUNCT_RANGES: [u32; {2 * len(ranges)}] = [\n" + rows(["0x%X" % x for r in ranges for x in r], 10) + "]\n")
print(len(names), len(ranges))
