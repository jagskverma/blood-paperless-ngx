#!/bin/bash
set -eu
if [[ ! -d .lab/finance-stack ]]; then bash switch.sh s4; fi
bash pair.sh s4 leaf ngx
python3 bench/watch.py s4-queries bash search.sh s4 >evidence/s4-queries.log 2>&1
bash switch.sh finance
grep -q '^first_search_ns ' evidence/finance-leaf.log
python3 bench/watch.py finance-queries bash search.sh finance >evidence/finance-queries.log 2>&1
