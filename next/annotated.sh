#!/bin/bash
set -euo pipefail
root=$PWD
export ARCHIVE_BIN="$root/../Leafmark"
export BENCH_SLICE=annotated
for i in 1 2 3;do
    cd "$root/.lab/repeat$i"
    for engine in leaf ngx;do
        tag="annotated-$i-$engine"
        python3 bench/watch.py "$tag" bash "$root/load.sh" finance "$engine" >"evidence/$tag.log" 2>&1
        grep -q first_search_ns "evidence/$tag.log"
        echo "$tag"
        tail -3 "evidence/$tag.log"
    done
done
