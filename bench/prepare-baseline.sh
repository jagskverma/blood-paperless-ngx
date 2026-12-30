#!/bin/bash
set -euo pipefail
# Build the pre-batching variant from a private copy. Never patch the app in place.
test ! -e .lab/before
cp -R app .lab/before
(cd .lab/before && patch -R -p0 < ../../bench/group-commits.patch && "$BC" build --release -o ../first)
cp Leafmark .lab/tuned
cp .lab/first Leafmark
