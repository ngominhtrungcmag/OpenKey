#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."
build_dir=$(mktemp -d "${TMPDIR:-/tmp}/openkey-engine-test.XXXXXXXX")
trap 'rm -rf "$build_dir"' EXIT

engine=Sources/OpenKey/engine
clang++ -std=c++17 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined -I"$engine" Tests/engine_test.cpp \
    "$engine"/{Engine,Vietnamese,Macro,SmartSwitchKey,ConvertTool}.cpp \
    -o "$build_dir/engine_test"
"$build_dir/engine_test"
