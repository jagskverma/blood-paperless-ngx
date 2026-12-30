#!/bin/bash
set -eu
root=$PWD
jq -r '.evidence[].doc_name+".pdf"' .lab/financebench/data/financebench_open_source.jsonl | LC_ALL=C sort -u >.lab/targets
test "$(wc -l <.lab/targets)" -eq 84
for i in 1 2 3; do
    dst="$root/.lab/repeat$i"
    test ! -e "$dst"
    mkdir -p "$dst"/.lab/{financebench/pdfs,up/{data,media,tmp,inbox}}
    ln -s "$root/bench" "$dst/bench"
    ln -s "$root/evidence" "$dst/evidence"
    ln -s "$root/run" "$dst/run"
    ln -s "$root/stage.sh" "$dst/stage.sh"
    for f in tools paperless-ngx-3.6.3 release secret; do ln -s "$root/.lab/$f" "$dst/.lab/$f"; done
    cp .lab/empty.sqlite3 "$dst/.lab/up/data/db.sqlite3"
    while read -r f; do cp -c ".lab/financebench/pdfs/$f" "$dst/.lab/financebench/pdfs/"; done < .lab/targets
    cp -cR "$dst/.lab/financebench/pdfs" "$dst/.lab/feed-finance"
done
