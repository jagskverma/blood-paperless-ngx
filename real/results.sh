#!/bin/bash
set -euo pipefail
bash check.sh finance ngx >evidence/finance-ngx-check.txt
bash check.sh finance leaf >evidence/finance-leaf-check.txt
bash check.sh s4 ngx .lab/s4-stack >evidence/s4-ngx-check.txt
bash check.sh s4 leaf >evidence/s4-leaf-check.txt
python3 s4_quality.py .lab/s4-stack >evidence/s4-summary.txt
python3 bench/roles.py evidence/{finance-ngx,finance-stock,finance-leaf,s4-ngx,s4-leaf,annotated-{1,2,3}-{leaf,ngx}}.rss
./run report >evidence/summary.csv
./run resources >evidence/resources.csv
