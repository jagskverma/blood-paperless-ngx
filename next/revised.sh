#!/bin/bash
# Query-only developer rerun after changes to scoring and amount matching.
# Reuse the exact ingested archives. Run under the comparison lock.
set -euo pipefail
root=$PWD
export ARCHIVE_BIN="$root/../Leafmark"
for c in '' matched blind;do
    files="evidence/$c"
    stage="evidence/initial-queries/$c"
    mkdir -p "$stage"
    cp "$files"/{summary.csv,scores.csv,finance-*-?.tsv,*-queries.log,*-queries.rss} "$stage/"
done
cp evidence/{s4-*-?.tsv,s4-*-load.jsonl,s4-summary.txt} evidence/initial-queries/
bash switch.sh s4
python3 bench/watch.py s4-queries bash search.sh s4 >evidence/s4-queries.log 2>&1
bash switch.sh finance
python3 s4_quality.py .lab/s4-stack >evidence/s4-summary.txt
for c in finance matched blind;do
    if [[ $c != finance ]]; then cd "$root/.lab/$c"; fi
    python3 bench/watch.py "$c-queries" bash search.sh finance >"evidence/$c-queries.log" 2>&1
    "$root/run" report >evidence/summary.csv
done
cd "$root"
bash replay.sh
bash recheck.sh
