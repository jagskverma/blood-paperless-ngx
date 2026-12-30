#!/bin/bash
# Additional destructive tests use disposable databases only.
set -euo pipefail
bin=$PWD/../Leafmark
prefix=$(mktemp -d "$PWD/.lab/stress.XXXXXX")
mkdir -p "$prefix/source/deep"
cp -c .lab/financebench/pdfs/{INTEL_2023_8K_dated-2023-02-10,INTEL_2023_8K_dated-2023-08-16,BESTBUY_2023_8K_dated-2023-04-12,AMERICANEXPRESS_2022_10K}.pdf "$prefix/source"
cp -c "$prefix/source/BESTBUY_2023_8K_dated-2023-04-12.pdf" "$prefix/source/deep/Eve's copy.PDF"
printf '%%PDF-1.5\n1 0 obj\n' >"$prefix/source/deep/corrupt.pdf"
printf 'skip' >"$prefix/source/deep/ignore.png"
mkfile -n 129m "$prefix/source/deep/oversize.pdf"
db=$prefix/stress.sqlite
"$bin" "$db" import "$prefix/source" --digital >"$prefix/results" 2>&1
grep 'Added 4 · Duplicates 1 · Skipped 3' "$prefix/results"
before=$(sqlite3 -readonly "$db" 'select group_concat(hash) from doc order by id')
for id in 1 2 3 4;do
    "$bin" "$db" export "$id" "$prefix/original-$id.pdf"
    cmp "$(sqlite3 -readonly "$db" "select path from doc where id=$id")" "$prefix/original-$id.pdf"
    if "$bin" "$db" export "$id" "$prefix/original-$id.pdf" 2>/dev/null; then exit 2; fi
done
mv "$prefix/source" "$prefix/offline"
for id in 1 2 3 4;do "$bin" "$db" index "$id" --digital; done
"$bin" "$db" rebuild
test "$before" = "$(sqlite3 -readonly "$db" 'select group_concat(hash) from doc order by id')"
test "$(sqlite3 -readonly "$db" 'select count(*) from page')" = 627
test "$(sqlite3 -readonly "$db" 'select count(*) from page where instr(body,char(0))')" = 0
sqlite3 "$db" "insert into idx(idx,rank) values('integrity-check',1);pragma integrity_check;select title,count,sum(length(body)) from doc join page using(id) group by id;"
# Race two writers against one WAL archive, then retry the same paths.
db=$prefix/concurrent.sqlite
"$bin" "$db" count
"$bin" "$db" import ../.lab/delta --digital >"$prefix/a.log" &
first=$!
"$bin" "$db" import ../.lab/delta --digital >"$prefix/b.log" &
second=$!
wait "$first"
wait "$second"
"$bin" "$db" import ../.lab/delta --digital >"$prefix/c.log"
tail -2 "$prefix/c.log"
test "$(sqlite3 -readonly "$db" 'select count(*) from doc')" = 100
test "$(sqlite3 -readonly "$db" 'select sum(bytes=readfile(path)) from doc join original using(id)')" = 100
sqlite3 "$db" "insert into idx(idx,rank) values('integrity-check',1);pragma quick_check;"
echo "All stress checks passed"
# Exercise the transactional upgrade on scratch state with pre-existing metadata.
"$bin" "$db" edit 1 'Migration test' "Baker's" 'paid, travel'
sqlite3 "$db" <<'SQL'
BEGIN IMMEDIATE;
DROP TRIGGER ai;
DROP TRIGGER ad;
DROP TABLE idx;
CREATE VIRTUAL TABLE idx USING fts5(body,content='page',tokenize='trigram');
INSERT INTO idx(idx) VALUES('rebuild');
PRAGMA user_version=0;
COMMIT;
SQL
test "$("$bin" "$db" count maintenance)" = "100 documents"
test "$(sqlite3 "$db" 'pragma user_version')" = 2
test "$(sqlite3 "$db" 'select title,party,tags from doc where id=1')" = "Migration test|Baker's|paid, travel"
test "$(sqlite3 "$db" 'select sum(bytes=readfile(path)) from doc join original using(id)')" = 100
sqlite3 "$db" "insert into idx(idx,rank) values('integrity-check',1);pragma quick_check;"
echo 'Trigram migration, metadata and 100 originals verified'
