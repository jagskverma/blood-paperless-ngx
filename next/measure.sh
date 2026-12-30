#!/bin/bash
set -euo pipefail
test -e evidence/finance-ngx-before.txt
python3 bench/watch.py finance-leaf bash load.sh finance leaf >evidence/finance-leaf.log 2>&1
tail -3 evidence/finance-leaf.log
grep -q 'Added 363 · Duplicates 5 · Skipped 0' .lab/finance-leaf.log
du -sk .lab/finance.sqlite >evidence/finance-leaf-size.txt
bash annotated.sh
bash s4.sh
bash matched.sh
