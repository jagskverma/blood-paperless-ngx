#!/bin/bash
set -eu
cd ../app
"$BC" build --release -o "../next/.lab/${1:-dev}" >../next/.lab/build.log 2>&1 || { head -30 ../next/.lab/build.log; exit 1; }
