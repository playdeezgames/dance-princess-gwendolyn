#!/usr/bin/env bash
# Renders the itch.io screenshots from real game frames: a test (built with SHOTS) dumps the
# grids, tools/render_grid.py draws them with the page's palette and the DINOBYTE sheet.
set -euo pipefail
cd "$(dirname "$0")/.."
ODIN="${ODIN:-/home/yermom/ODIN/odin}"
rm -rf build/shots assets/screenshots
mkdir -p build/shots assets/screenshots
"$ODIN" test odin -define:ODIN_TEST_THREADS=1 -define:SHOTS=true -define:ODIN_TEST_NAMES=dpg.screenshots -out:build/odin-shots >/dev/null
for f in build/shots/*.grid; do
	python3 tools/render_grid.py "$f" "assets/screenshots/$(basename "${f%.grid}").png"
done
ls assets/screenshots
