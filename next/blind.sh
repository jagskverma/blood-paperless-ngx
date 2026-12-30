#!/bin/bash
set -euo pipefail
root=$PWD
dst=$root/.lab/blind
if [[ $1 = prepare ]];then
    mkdir -p "$dst/.lab" evidence/blind
    for f in bench bridge.py client.py dependency.py;do ln -s "$root/$f" "$dst/$f";done
    ln -s "$root/evidence/blind" "$dst/evidence"
    cat search.sh revenue.sh >"$dst/search.sh"
    for f in paperrust tools paperless-ngx-3.6.3 release secret up finance.sqlite;do ln -s "$root/.lab/$f" "$dst/.lab/$f";done
    .lab/paperless-ngx-3.6.3/.venv/bin/python independent.py
    ./run independent
    cut -f1-4 "$dst/.lab/probes.tsv" >evidence/blind/truth.tsv
    cp evidence/filings.sha256 evidence/blind/
    shasum -a 256 "$dst/.lab/probes.tsv" |cut -d' ' -f1 >evidence/blind/probes.digest
else
    export ARCHIVE_BIN="$root/../Leafmark"
    cp evidence/finance-{leaf,ngx}-index.tsv evidence/blind/
    cd "$dst"
    python3 bench/watch.py blind-queries bash search.sh finance >evidence/blind-queries.log 2>&1
    "$root/run" report >evidence/summary.csv
fi
