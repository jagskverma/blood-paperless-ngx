#!/bin/bash
set -eu
test ! -f .lab/baseline.sqlite
python3 bench/watch.py baseline .lab/profile-bin .lab/baseline.sqlite import .lab/repeat1/.lab/financebench/pdfs --digital >evidence/baseline.log 2>&1
grep 'pages=' evidence/baseline.log
