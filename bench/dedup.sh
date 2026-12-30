#!/bin/bash
set -euo pipefail
source bench/env.sh
export PAPERLESS_CONSUMER_DELETE_DUPLICATES=true
mkdir .lab/matched
for i in {0..99}; do cp ".lab/duplicates/copy-$i.pdf" ".lab/matched/rejected-$i.pdf"; done
bash bench/start.sh
trap 'bash bench/stop.sh' EXIT
(cd "$LAB/release/src" && python manage.py document_consumer --skip-checks --oneshot "$LAB/matched") >.lab/matched.feed 2>&1
for i in {1..60}; do
    done_count=$(sqlite3 "$T/data/db.sqlite3" "select count(*) from documents_paperlesstask where input_data like '%rejected-%' and date_done IS NOT NULL;")
    if [ "$done_count" = 100 ]; then break; fi
    sleep 1
done
sqlite3 "$T/data/db.sqlite3" "select count(*),count(distinct checksum) from documents_document;select status,count(*) from documents_paperlesstask where input_data like '%rejected-%' group by status;select result_data from documents_paperlesstask where input_data like '%rejected-%' limit 2;" >evidence/dedup.log
test "$done_count" = 100
