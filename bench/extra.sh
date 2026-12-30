#!/bin/bash
set -euo pipefail
source bench/env.sh
case "$1" in
auth)
  umask 077
  bash bench/start.sh
  trap 'bash bench/stop.sh' EXIT
  curl -fsS -d "username=leafbench&password=$PAPERLESS_SECRET_KEY" "$BASE/api/token/" | jq -er '"header = \"Authorization: Token "+.token+"\""' > .lab/auth ;;
duplicates)
  ./Leafmark .lab/base.sqlite import .lab/duplicates --digital >evidence/leaf-duplicates.log
  bash bench/start.sh
  trap 'bash bench/stop.sh' EXIT
  cp -R .lab/duplicates .lab/copies
  (cd "$LAB/release/src" && python manage.py document_consumer --skip-checks --oneshot "$LAB/copies") >.lab/duplicates.feed 2>&1
  for i in {1..120}; do
    [ "$(sqlite3 "$T/data/db.sqlite3" "select count(*) from documents_paperlesstask where input_data like '%copy-%' and date_done IS NOT NULL;")" -ge 100 ] && break
    sleep 1
  done
  sqlite3 "$T/data/db.sqlite3" "select count(*) from documents_document;select status,count(*) from documents_paperlesstask where input_data like '%copy-%' group by status;select result_data from documents_paperlesstask where input_data like '%copy-%' limit 2;" >evidence/up-duplicates.log ;;
ocr)
  export LEAF_MODE=auto PAPERLESS_OCR_MODE=auto PAPERLESS_OCR_LANGUAGE=eng PAPERLESS_OCR_CLEAN=none
  export PAPERLESS_OCR_DESKEW=false PAPERLESS_OCR_ROTATE_PAGES=false PAPERLESS_OCR_OUTPUT_TYPE=pdf
  bash bench/start.sh
  trap 'bash bench/stop.sh' EXIT
  cp -R .lab/scans .lab/scan-feed
  (cd "$LAB/release/src" && python manage.py document_consumer --skip-checks --oneshot "$LAB/scan-feed") >.lab/ocr.feed 2>&1
  for i in {1..80}; do
    count=$(sqlite3 "$T/data/db.sqlite3" "select count(*) from documents_document where title like 'scan-%'")
    if [ "$count" -eq 6 ]; then break; fi
    sleep 1
  done
  sqlite3 "$T/data/db.sqlite3" "select title,substr(content,instr(content,'USD'),13) from documents_document where title like 'scan-%';" >evidence/ocr-up.txt
  test "$count" = 6 ;;
esac
