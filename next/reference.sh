#!/bin/bash
set -eu
python3 bench/watch.py finance-ngx bash load.sh finance ngx >evidence/finance-ngx.log 2>&1
grep -F 'Paperless-ngx version:' .lab/up/api.log |tail -1 >evidence/upstream.txt
grep -F 'concurrency:' .lab/up/worker.log |head -1 >>evidence/upstream.txt
bash check.sh finance ngx >evidence/finance-ngx-before.txt
