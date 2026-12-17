#!/usr/bin/env bash
# Native tests (one thread: shared globals), then the real wasm build (it applies the vet flags).
set -euo pipefail
cd "$(dirname "$0")/.."
ODIN="${ODIN:-/home/yermom/ODIN/odin}"
mkdir -p build
"$ODIN" test odin -define:ODIN_TEST_THREADS=1 -out:build/odin-test -vet-shadowing -vet-unused
"$ODIN" build odin -target:js_wasm32 -out:build/check.wasm -vet-shadowing -vet-unused
rm -f build/check.wasm
