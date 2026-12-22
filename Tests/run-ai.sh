#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
build_dir=$(mktemp -d "${TMPDIR:-/tmp}/openkey-ai-test.XXXXXXXX")
trap 'rm -rf "$build_dir"' EXIT

mkdir -p "$build_dir/Sources/OpenKeyAI"
cp Tests/AI/Package.swift "$build_dir"
cp -R Tests/AI/Tests "$build_dir/Tests"
cp Sources/OpenKey/macOS/ModernKey/OpenKeyAI.swift "$build_dir/Sources/OpenKeyAI"
export SWIFT_MODULECACHE_PATH="$build_dir/module-cache"
export CLANG_MODULE_CACHE_PATH="$build_dir/module-cache"

# Catch any return of direct editor or keyboard writes, including branches the AX double cannot reach.
if mutation_calls=$(/usr/bin/grep -nE 'AXUIElementSetAttributeValue|AXUIElementPerformAction|CGEvent|postToPid' \
    "$build_dir/Sources/OpenKeyAI/OpenKeyAI.swift"); then
    printf 'Unexpected editor mutation API in OpenKeyAI\n%s\n' "$mutation_calls" >&2
    exit 1
else
    test "$?" -eq 1
fi

xcrun swift test --disable-sandbox --package-path "$build_dir" \
    --cache-path "$build_dir/cache" --config-path "$build_dir/config" --security-path "$build_dir/security"
