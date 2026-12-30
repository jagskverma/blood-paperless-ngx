#!/bin/bash
set -euo pipefail
bash audit-84.sh >evidence/annotated-check.txt
bash results.sh
grep -E 'recovered|Added [0-9]+ · Duplicates' .lab/finance-leaf.log >evidence/import.txt
bash replay.sh
