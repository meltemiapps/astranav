#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Builds Localizable.xcstrings from tools/strings/*.txt and checks that every language is complete."""
import json, pathlib, re, shutil, sys
ROOT = pathlib.Path(__file__).resolve().parent.parent
FIELDS = {"card": ["term", "def"], "quiz": ["q", "o0", "o1", "o2", "o3", "e"], "lesson": ["title", "summary", "p1", "p2", "p3"], "skill": ["title", "body"]}

def load(lang):
    out = {}
    for n, line in enumerate((ROOT / f"tools/strings/{lang}.txt").read_text("utf-8").splitlines(), 1):
        if not line.strip(): continue
        key, *texts = [p.strip() for p in line.split("|")]
        head = key.split(".")[0]
        if len(texts) == 1: names = [key]
        else:
            if len(FIELDS.get(head, [])) != len(texts): sys.exit(f"{lang}:{n} wrong number of fields: {key}")
            names = [f"{key}.{f}" for f in FIELDS[head]]
        for k, t in zip(names, texts):
            if not t or k in out: sys.exit(f"{lang}:{n} empty or repeated: {k}")
            if "—" in t or "–" in t: sys.exit(f"{lang}:{n} long dash in text: {k}")
            out[k] = t
    return out

langs = {l: load(l) for l in ["en", "el", "it", "es", "zh-Hans", "ja"]}
mx = {k: re.sub(r"(\d),(\d)", r"\1.\2", v) for k, v in langs["es"].items()}   # Mexico writes decimals with a point
over = load("es-MX")
assert over.keys() <= mx.keys(), over.keys() - mx.keys()
langs["es-MX"] = {**mx, **over}
spec = lambda s: sorted(re.findall(r"%(?:\d\$)?(?:@|lld)", s))
for l, t in langs.items():
    if t.keys() != langs["en"].keys(): sys.exit(f"{l}: {t.keys() ^ langs['en'].keys()}")
    for k in t:
        if spec(t[k]) != spec(langs["en"][k]): sys.exit(f"{l}: placeholders differ in {k}")
        if k.startswith("quiz.") and k.endswith(".o0") and len({t[k[:-1] + str(i)] for i in range(4)}) < 4: sys.exit(f"{l}: repeated option {k}")
cat = {"sourceLanguage": "en", "version": "1.0", "strings": {
    k: {"extractionState": "manual", "localizations": {l: {"stringUnit": {"state": "translated", "value": t[k]}} for l, t in sorted(langs.items())}} for k in sorted(langs["en"])}}
(ROOT / "App/Resources/Localizable.xcstrings").write_text(json.dumps(cat, ensure_ascii=False, indent=1), "utf-8")
shutil.copy(ROOT / "LICENSE", ROOT / "App/Resources/LICENSE.txt")
print(len(langs["en"]), "texts in", len(langs), "languages")
