#!/bin/bash
# Import the same real archive into another empty file using the final search executable.
set -euo pipefail
root=$PWD
dst="$root/.lab/recheck"
test ! -e "$dst"
mkdir -p "$dst/.lab" evidence/recheck
for f in bench check.sh stage.sh run;do ln -s "$root/$f" "$dst/$f";done
ln -s "$root/evidence/recheck" "$dst/evidence"
for f in tools paperless-ngx-3.6.3 secret financebench;do ln -s "$root/.lab/$f" "$dst/.lab/$f";done
cp evidence/filings.sha256 evidence/recheck/
export ARCHIVE_BIN="$root/../Leafmark"
cd "$dst"
python3 bench/watch.py finance-leaf bash "$root/load.sh" finance leaf >evidence/finance-leaf.log 2>&1
grep -q 'Added 363 · Duplicates 5 · Skipped 0' .lab/finance-leaf.log
bash check.sh finance leaf >evidence/finance-leaf-check.txt
diff -q "$root/evidence/finance-leaf-index.tsv" evidence/finance-leaf-index.tsv
# Compare every page, including text and provenance.
sqlite3 .lab/finance.sqlite "ATTACH DATABASE '$root/.lab/finance.sqlite' AS earlier;
select count(*) from page a join earlier.page b using(id,num) where a.body=b.body and a.mode=b.mode and a.boxes=b.boxes;
insert into idx(idx,rank) values('integrity-check',1);pragma integrity_check;" >evidence/matched-pages.txt
grep -q '^53803$' evidence/matched-pages.txt
