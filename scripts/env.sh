# SPDX-License-Identifier: GPL-3.0-or-later
# Shared paths: everything the build writes stays in build/ next to the source.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/build"
export TMPDIR="$BUILD/tmp/"
mkdir -p "$BUILD/logs" "$TMPDIR"
XC_COMMON=(-project "$ROOT/AstraNav.xcodeproj" -scheme AstraNav)
