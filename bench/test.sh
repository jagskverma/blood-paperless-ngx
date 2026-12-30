#!/bin/bash
set -euo pipefail
export LEAF_UI_TEST=$(mktemp -d "$PWD/.lab/ui.XXXXXX")
cd app
"$BC" build --release -o ../Leafmark
"$BC" test --release --show-output
cd ..
cp "$LEAF_UI_TEST/window.png" evidence/window.png
bash bench/verify.sh >evidence/verify.log 2>&1
