#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Runs the unit and UI tests on one simulator: scripts/test.sh <simulator id> <label> [extra xcodebuild arguments]
set -uo pipefail
source "$(dirname "$0")/env.sh"
ID="${1:?simulator id}"; LABEL="${2:?label}"; shift 2
cd "$ROOT" && python3 tools/strings.py && xcodegen generate --quiet || exit 1
LOG="$BUILD/logs/test-$LABEL.log"; RESULT="$BUILD/results-$LABEL.xcresult"; rm -rf "$RESULT"
xcodebuild test "${XC_COMMON[@]}" -derivedDataPath "$BUILD/DerivedData" -destination "platform=iOS Simulator,id=$ID" -resultBundlePath "$RESULT" \
  -parallel-testing-enabled NO "$@" > "$LOG" 2>&1
S=$?
grep -E "error:|warning:|\*\* TEST|Executed .* tests?" "$LOG" | grep -v "appintents" | sort -u | head -40
exit $S
