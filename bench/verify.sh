#!/bin/bash
set -euo pipefail
# Scratch copy with a hostile filename, invalid PDF and unsupported extension.
tmp=$(mktemp -d "$PWD/.lab/verify.XXXXXX")
cp .lab/delta/invoice-1.pdf "$tmp/Field's.pdf"
cp .lab/delta/invoice-1.pdf "$tmp/copy.PDF"
echo plain >"$tmp/skip.csv"
echo bad >"$tmp/bad.pdf"
db="$tmp.sqlite"
./Leafmark "$db" import "$tmp" --digital | tee "$tmp.log"
grep -q 'Added 1 · Duplicates 1 · Skipped 2' "$tmp.log"
./Leafmark "$db" edit 1 'Travel' "O'Reilly" "Paid,  May"
./Leafmark "$db" search 380037.93 "O'Reilly" may |grep -q 'Travel'
./Leafmark "$db" export 1 "$tmp.out"
cmp "$tmp.out" .lab/delta/invoice-1.pdf
echo 'original bytes identical'
cp .lab/delta/invoice-0.pdf "$tmp/copy.PDF"
./Leafmark "$db" import "$tmp" --digital |tail -1
./Leafmark "$db" index 1 --digital
./Leafmark "$db" rebuild
test "$(./Leafmark "$db" count maintenance)" = "2 documents"
test "$(sqlite3 "$db" 'pragma integrity_check')" = ok
echo 'changed source, reindex, restart and rebuild verified'
db="$tmp.crash.sqlite"
./Leafmark "$db" import .lab/delta --digital >"$tmp.progress" &
pid=$!
while kill -0 "$pid" 2>/dev/null; do
    n=$(sqlite3 -readonly "$db" 'select count(*) from doc' 2>/dev/null || true)
    if [[ ${n:-0} -gt 4 ]]; then kill -9 "$pid"; break; fi
    sleep .01
done
wait "$pid" 2>/dev/null || true
test "$(sqlite3 "$db" 'select count(*) from pending')" = 1
echo "interrupted after $(sqlite3 "$db" 'select count(*) from doc') committed"
./Leafmark "$db" import .lab/delta --digital | tail -1
test "$(./Leafmark "$db" count maintenance)" = '100 documents'
test "$(sqlite3 "$db" 'select count(*) from pending')" = 0
test "$(sqlite3 "$db" 'select count(*) from page')" = 200
test "$(sqlite3 "$db" 'pragma integrity_check')" = ok
echo 'crash, retry, search and integrity verified'
