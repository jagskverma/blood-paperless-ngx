#!/bin/bash
# One uninterrupted alternating series. Call with python3 bench/watch.py series bash bench/series.sh
set -euo pipefail
for wait_size in {1..10}; do if test -s evidence/bulk.size; then break; fi; sleep .1; done
test -s .lab/local.count
test -s evidence/bulk.size
date
test ! -e .lab/first.sqlite
mv .lab/base.sqlite .lab/first.sqlite
cp .lab/tuned Leafmark
bash bench/repeat.sh bulk tuned
cat evidence/{bulk,tuned}.log
bash bench/repeat.sh batch
bash bench/repeat.sh queries
bash bench/repeat.sh idle
bash bench/repeat.sh delta
python3 bench/watch.py vision ./Leafmark .lab/ocr.sqlite import .lab/scans
python3 bench/watch.py tesseract bash bench/extra.sh ocr
python3 bench/watch.py duplicates bash bench/extra.sh duplicates
date
