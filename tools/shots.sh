#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Exports the screenshots of a test run: tools/shots.sh <label>
source "$(dirname "$0")/../scripts/env.sh"
OUT="$BUILD/shots-$1"; rm -rf "$OUT"; mkdir -p "$OUT"
xcrun xcresulttool export attachments --path "$BUILD/results-$1.xcresult" --output-path "$OUT" >/dev/null
python3 - "$OUT" <<'P'
import json, pathlib, re, sys
d = pathlib.Path(sys.argv[1])
for t in json.loads((d / "manifest.json").read_text()):
    for a in t["attachments"]:
        n = re.sub(r"_\d+_[0-9A-F-]{36}", "", a["suggestedHumanReadableName"])
        p = d / a["exportedFileName"]
        if p.exists(): p.rename(d / n)
print(*sorted(p.name for p in d.glob("*.png")), sep="\n")
P
