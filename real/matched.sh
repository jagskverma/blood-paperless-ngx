#!/bin/bash
# Third trial, same 84 documents in both databases. Execute after the import jobs.
set -euo pipefail
root=$PWD
dst="$root/.lab/matched"
mkdir -p "$dst/.lab" evidence/matched
for f in bench bridge.py client.py dependency.py search.sh check.sh run;do ln -sf "$root/$f" "$dst/$f"; done
ln -s "$root/evidence/matched" "$dst/evidence"
for f in paperrust probes.tsv tools paperless-ngx-3.6.3 release secret;do ln -s "$root/.lab/$f" "$dst/.lab/$f"; done
ln -s "$root/.lab/repeat3/.lab/up" "$dst/.lab/up"
ln -s "$root/.lab/repeat3/.lab/finance.sqlite" "$dst/.lab/finance.sqlite"
cp evidence/{filings.sha256,truth.tsv} evidence/matched/
export ARCHIVE_BIN="$root/../Leafmark"
if test -e evidence/annotated-stock.log; then export ARCHIVE_BIN="$root/Leafmark-nul"; fi
cd "$dst"
python3 bench/watch.py matched-queries bash search.sh finance >evidence/matched-queries.log 2>&1
for engine in leaf ngx; do
    grep -Ff "$root/.lab/targets" evidence/filings.sha256 >.lab/subset
    sed 's/files=evidence\/filings.sha256/files=.lab\/subset/' check.sh >.lab/check.sh
    bash .lab/check.sh finance "$engine" >"evidence/matched-$engine-check.txt"
done
./run report >evidence/summary.csv
