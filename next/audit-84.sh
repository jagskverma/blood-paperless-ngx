#!/bin/bash
set -euo pipefail
root=$PWD
inspect_db(){
    if [[ -s "$1-wal" ]]; then sqlite3 -readonly "$@"; else sqlite3 -readonly "file:$1?immutable=1" "$2"; fi
}
for i in 1 2 3; do
    cd "$root/.lab/repeat$i"
    echo "Trial $i"
    inspect_db .lab/finance.sqlite "select 'Leafmark',count(*),sum(count),sum(bytes=readfile(path)),sum(length(bytes)),(select sum(length(body)) from page), (select count(*) from warning) from doc join original using(id);pragma quick_check;"
    inspect_db .lab/up/data/db.sqlite3 "select 'Paperless',count(*),sum(page_count),sum(readfile('$PWD/.lab/up/media/documents/originals/'||filename)=readfile('$PWD/.lab/financebench/pdfs/'||original_filename)),sum(length(readfile('$PWD/.lab/up/media/documents/originals/'||filename))),sum(length(content)),sum(length(content)=0) from documents_document;pragma quick_check;"
    inspect_db .lab/finance.sqlite 'select hash from doc order by hash' >.lab/observed
    inspect_db .lab/up/data/db.sqlite3 'select checksum from documents_document order by checksum' >.lab/expected
    diff -q .lab/expected .lab/observed && echo 'Matching hash sets'
    du -sk .lab/finance.sqlite .lab/up/{media,data,data/db.sqlite3,data/index,data/log}
done
