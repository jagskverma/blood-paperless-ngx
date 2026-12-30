#!/bin/bash
# Requires fresh scratch databases and free ports. Hold the advisory lock only for timed phases.
set -euo pipefail
for port in 18639 18640 18641; do if lsof -nP -iTCP:$port -sTCP:LISTEN; then exit 2; fi; done
python3 bench/watch.py finance-ngx bash load.sh finance ngx >evidence/finance-ngx.log 2>&1
if ! python3 bench/watch.py finance-stock bash load.sh finance leaf >evidence/finance-stock.log 2>&1; then
    head -3 .lab/finance-leaf.log >evidence/stock-failure.log
fi
for suffix in '' -shm -wal; do
    if [[ -e .lab/finance.sqlite$suffix ]]; then mv ".lab/finance.sqlite$suffix" ".lab/failed.sqlite$suffix"; fi
done
ARCHIVE_BIN=./Leafmark-nul python3 bench/watch.py finance-leaf bash load.sh finance leaf >evidence/finance-leaf.log 2>&1
grep -F "Paperless-ngx version:" .lab/up/api.log |tail -1 >evidence/upstream.txt
grep -F "concurrency:" .lab/up/worker.log |head -1 >>evidence/upstream.txt
bash check.sh finance ngx >evidence/finance-ngx-before.txt
bash check.sh finance leaf >evidence/finance-leaf-before.txt
bash diagnose.sh
python3 bench/watch.py series bash annotated.sh >.lab/annotated.log
bash audit-84.sh >evidence/annotated-check.txt
python3 bench/watch.py series bash s4.sh
bash results.sh
bash matched.sh
bash annotated-diagnose.sh
