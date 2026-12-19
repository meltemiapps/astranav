#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Full test round: each device in turn, with only one simulator running at a time. scripts/round.sh iphone ipad
cd "$(dirname "$0")/.."
FAIL=0
for K in "$@"; do
  U=$(cat build/$K-udid); xcrun simctl boot "$U" 2>/dev/null; xcrun simctl bootstatus "$U" -b >/dev/null
  echo "== $K"; scripts/test.sh "$U" "$K" || FAIL=1
  xcrun simctl shutdown "$U"
done
exit $FAIL
