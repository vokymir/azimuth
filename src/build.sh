#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

cp "$(odin root)/core/sys/wasm/js/odin.js" web/odin.js
odin build azimuth -target:js_wasm32 -o:speed -out:web/app.wasm
