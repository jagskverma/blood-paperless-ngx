#!/bin/bash
# Run while the shared comparison lock is held.
set -euo pipefail
root=$PWD
export ARCHIVE_BIN="$root/../Leafmark"
export BENCH_SLICE=annotated
for i in 1 2 3;do
    cd "$root/.lab/repeat$i"
    for engine in leaf ngx; do
        tag="annotated-$i-$engine"
        if ! python3 bench/watch.py "$tag" bash "$root/load.sh" finance "$engine" >"evidence/$tag.log" 2>&1; then
            [[ $i = 1 && $engine = leaf ]] || exit 1
            mv "evidence/$tag.log" evidence/annotated-stock.log
            mv "evidence/$tag.rss" evidence/annotated-stock.rss
            cp .lab/finance-leaf.log .lab/failed.log
            for suffix in '' -shm -wal; do
                if [[ -e .lab/finance.sqlite$suffix ]]; then mv ".lab/finance.sqlite$suffix" ".lab/failed.sqlite$suffix"; fi
            done
            export ARCHIVE_BIN="$root/Leafmark-nul"
            python3 bench/watch.py "$tag" bash "$root/load.sh" finance "$engine" >"evidence/$tag.log" 2>&1
        fi
        grep -q first_search_ns "evidence/$tag.log"
        echo "$tag $ARCHIVE_BIN"
        tail -3 "evidence/$tag.log"
    done
done
