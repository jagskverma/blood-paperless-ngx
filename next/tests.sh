#!/bin/bash
set -euo pipefail
export LEAF_UI_TEST="$PWD/evidence"
cd ../app
"$BC" lint
"$BC" test --release >../next/.lab/tests.log 2>&1 || { tail -12 ../next/.lab/tests.log;exit 1;}
cp ../next/.lab/tests.log ../next/evidence/test.log
cd ..
bash bench/verify.sh >next/evidence/restart.log 2>&1
