#!/usr/bin/env python3
"""Writes pkg/ui/ext/plurals.blood from the Unicode CLDR's plural rules, for whole numbers:

    python3 -I scripts/data/plurals.py PATH/plurals.json > pkg/ui/ext/plurals.blood

plurals.json is cldr-json/cldr-core/supplemental/plurals.json of https://github.com/unicode-org/cldr-json
"""
import json, re, sys

FORMS = {"zero": 0, "one": 1, "two": 2, "few": 3, "many": 4, "other": 5}


def relation(text):
    """A relation such as `i % 10 = 2..4,9` for a whole number n: True, False, or a Blood expression."""
    m = re.fullmatch(r"([nivftce])(?: % (\d+))? (=|!=) ([\d.,]+)", text.strip())
    operand, modulus, sign, ranges = m.groups()
    ranges = [tuple(int(x) for x in r.split("..")) for r in ranges.split(",")]
    if operand in "vftce":
        # A whole number has no decimals and is not written with an exponent.
        inside = any(r[0] <= 0 <= r[-1] for r in ranges)
        return inside if sign == "=" else not inside
    x = f"n % {modulus}" if modulus else "n"
    parts = []
    for r in ranges:
        if len(r) == 1:
            parts.append(f"{x} == {r[0]}")
        elif r[0] == 0:
            parts.append(f"{x} <= {r[1]}")
        else:
            parts.append(f"{x} >= {r[0]} && {x} <= {r[1]}")
    out = " || ".join(parts)
    if sign == "=":
        return f"({out})" if len(parts) > 1 else out
    if len(parts) == 1 and len(ranges[0]) == 1:
        return f"{x} != {ranges[0][0]}"
    return f"!({out})"


def condition(text):
    either = []
    for clause in text.split(" or "):
        all_of = []
        for part in clause.split(" and "):
            r = relation(part)
            if r is False:
                break
            if r is not True:
                all_of.append(r)
        else:
            if not all_of:
                return True
            either.append(" && ".join(all_of))
    return " || ".join(either) if either else False


def body(rules):
    out = []
    for name, rule in rules.items():
        form = FORMS[name.split("-")[-1]]
        if form == 5:
            continue
        c = condition(rule.split("@")[0].strip())
        if c is not False:
            out.append((c, form))
    text = ""
    for c, form in out:
        if c is True:
            return f"{text}{form}u32"
        text += f"if {c} {{ {form}u32 }} else "
    return text + "{ 5u32 }" if out else "5u32"


def main():
    data = json.load(open(sys.argv[1]))["supplemental"]
    by_body = {}
    for tag, rules in data["plurals-type-cardinal"].items():
        by_body.setdefault(body(rules), []).append(tag)
    by_body.pop("5u32", None)
    print(f"""/// Which form of a counted sentence a language uses for a whole number: the Unicode CLDR's rules, version
/// {data["version"]["_cldrVersion"]}. Made by scripts/data/plurals.py; see pkg/THIRD-PARTY-NOTICES.md.
namespace ui

pub const ZERO: u32 = 0u32
pub const ONE: u32 = 1u32
pub const TWO: u32 = 2u32
pub const FEW: u32 = 3u32
pub const MANY: u32 = 4u32
pub const OTHER: u32 = 5u32

/// `tag` as a words file is named: "de", "pt-PT". A language with one form for every number answers `OTHER`.
pub fn plural_form(tag: str, n: u64) -> u32 {{
    match tag {{""")
    for text, tags in sorted(by_body.items(), key=lambda x: x[1]):
        names = " | ".join(f'"{t}"' for t in sorted(tags))
        print(f"        {names} => {text}")
    print("""        _ => {
            // "de-AT" counts as "de" does.
            let end = tag.find("-") ?? 0u64
            if end > 0u64 { plural_form(tag[0..end].clone(), n) } else { OTHER }
        }
    }
}""")


main()
