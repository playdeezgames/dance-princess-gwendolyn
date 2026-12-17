#!/usr/bin/env bash
# Builds the browser game into build/web. Pass --size for the shipping build.
# Every file URL the page loads carries ?v=<build id> (the __BUILD__ placeholder), so a CDN never pairs a
# new page with an old wasm (the vault's Gotchas: "GitHub Pages serves a new page with an old wasm").
set -euo pipefail
cd "$(dirname "$0")/.."
ODIN="${ODIN:-/home/yermom/ODIN/odin}"
opt=speed
[[ "${1:-}" == "--size" ]] && opt=size
rm -rf build/web
mkdir -p build/web
"$ODIN" build odin -target:js_wasm32 -out:build/web/game.wasm -o:$opt -vet-shadowing -vet-unused
cp "$("$ODIN" root)/core/sys/wasm/js/odin.js" build/web/
cp odin/web/lootlocker.js build/web/
cp assets/dinobyte/dbyte_1x.png build/web/
cp assets/dinobyte/dbyte-LICENSE.txt build/web/NOTICE-dinobyte.txt
id="$(cat build/web/game.wasm odin/web/index.html | sha1sum | cut -c1-10)"
sed "s/__BUILD__/$id/g" odin/web/index.html > build/web/index.html
echo "built build/web ($opt, $id)"
