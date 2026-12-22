#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"

command -v swiftc >/dev/null 2>&1 || { echo "swiftc is required" >&2; exit 1; }
command -v plutil >/dev/null 2>&1 || { echo "plutil is required" >&2; exit 1; }

mapfile -t SWIFT_FILES < <(find "$ROOT/IPAHub" -name '*.swift' -type f | sort)
swiftc -frontend -parse "${SWIFT_FILES[@]}"
plutil -lint "$ROOT/IPAHub.xcodeproj/project.pbxproj"
echo "Swift syntax parse: PASS"
echo "Xcode project plist syntax: PASS"
