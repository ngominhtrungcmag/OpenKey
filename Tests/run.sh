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

if [[ $(uname) == Darwin ]]; then
    clang++ -std=c++14 -fobjc-arc -framework Foundation -framework ApplicationServices \
        -ISources/OpenKey/macOS/ModernKey Tests/safari_input_test.mm -o "$build_dir/safari_input_test"
    "$build_dir/safari_input_test"
fi
