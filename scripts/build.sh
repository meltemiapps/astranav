#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Builds the app and tests for the simulator and prints errors and warnings.
source "$(dirname "$0")/env.sh"
cd "$ROOT" && python3 tools/strings.py && xcodegen generate --quiet || exit 1
xcodebuild build-for-testing "${XC_COMMON[@]}" -derivedDataPath build/DerivedData -destination "generic/platform=iOS Simulator" > build/logs/build.log 2>&1
grep -E "error:|warning:|\*\* " build/logs/build.log | sort -u | head -40
