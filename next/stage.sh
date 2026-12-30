#!/bin/bash
set -euo pipefail
source bench/env.sh
phase=$1
group=$2
engine=$3
source_dir="$LAB/financebench/pdfs"
term=revenue
opts=(--digital)
if [[ $group = s4 ]]; then
    source_dir="$LAB/mixed"
    term=rechnung
    opts=()
fi
case "$phase" in
submit)
    if [[ $engine = ngx ]]; then
        cd "$LAB/release/src"
        exec python manage.py document_consumer --skip-checks --oneshot "$LAB/feed-$group" >"$T/feed.log" 2>&1
    else
        "${ARCHIVE_BIN:-../Leafmark}" "$LAB/$group.sqlite" import "$source_dir" ${opts[@]+"${opts[@]}"} >"$LAB/$group-leaf.log" 2>&1
    fi ;;
progress)
    sqlite3 -readonly -cmd '.timeout 5000' "$T/data/db.sqlite3" 'select count(*) from documents_paperlesstask where date_done is not null' ;;
lookup)
    if [[ $engine = ngx ]]; then
        curl -fsS -K "$LAB/auth" "$BASE/api/documents/?query=$term&fields=id&page_size=1" | jq -e .count
    else
        "${ARCHIVE_BIN:-../Leafmark}" "$LAB/$group.sqlite" count "$term"
    fi ;;
esac
