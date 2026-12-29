#!/usr/bin/env python3
"""Puts the Korean words together: tools/korean/*.txt -> data/ko.json, and cuts the Korean letters
out of Noto Sans KR (OFL): python3 tools/build_korean.py [NotoSansKR_400Regular.ttf]"""
import json, os, sys

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
read = lambda n: [l for l in open(os.path.join(HERE, "tools/korean", n), encoding="utf-8").read().splitlines() if l]
data = lambda n: json.load(open(os.path.join(HERE, "data", n), encoding="utf-8"))["species"]
ko = {}


def put(a, b):
    assert ko.setdefault(a, b) == b, f"two Korean lines for {a!r}: {ko[a]} / {b}"


for l in read("screens.txt"):
    put(*l.split("=", 1))
kinds, groups, notes = data("species.json"), data("food_web.json"), {}
for g in groups:
    for e in g["eats"]:
        if e["note"]:
            notes[e["note"]] = 1
for name, rows, said in [("species.txt", kinds, "difference"), ("groups.txt", groups, "fact")]:
    lines = read(name)
    assert len(lines) == len(rows), f"{name}: {len(lines)} lines for {len(rows)}"
    for r, l in zip(rows, lines):
        en, a, b = l.split("|")
        assert en == r["name"], f"{name}: {en!r} stands where {r['name']!r} should"
        put(en, a)
        put(r[said], b)
for l in read("notes.txt"):
    en, b = l.split("|")
    notes.pop(en)
    put(en, b)
assert not notes, f"no Korean for {list(notes)}"
json.dump(ko, open(os.path.join(HERE, "data/ko.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=0, sort_keys=True)
print(len(ko), "Korean lines")

if len(sys.argv) > 1:
    from fontTools import subset
    common = {bytes([a, b]).decode("euc-kr") for a in range(0xB0, 0xC9) for b in range(0xA1, 0xFF)}   # the 2350 everyday syllables, for typing
    jamo = {chr(c) for c in range(0x3131, 0x3164)}
    letters = common | jamo | {c for v in ko.values() for c in v if ord(c) > 126}
    out = os.path.join(HERE, "assets/fonts/NotoSansKR-part.ttf")
    subset.main([sys.argv[1], "--text=" + "".join(sorted(letters)), "--output-file=" + out, "--layout-features=", "--no-hinting", "--desubroutinize"])
    print(os.path.getsize(out) // 1024, "KB of letters")
