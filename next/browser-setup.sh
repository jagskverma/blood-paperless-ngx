#!/bin/bash
set -euo pipefail
export XDG_CACHE_HOME="$PWD/.lab/cache"
root=$PWD
cd .lab/invoices/.lab
echo leafbench >user
sed -n '/^uv venv --python/,/^fi$/p' "$root/bench/setup.sh" | bash -eu
