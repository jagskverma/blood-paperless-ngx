#!/bin/bash
set -euo pipefail
group=$1
engine=$2
export LEAF_MODE=off PAPERLESS_CONSUMER_DELETE_DUPLICATES=true
if [[ $group = s4 ]]; then
    export LEAF_MODE=auto PAPERLESS_OCR_LANGUAGE=eng PAPERLESS_OCR_CLEAN=none PAPERLESS_OCR_DESKEW=false PAPERLESS_OCR_ROTATE_PAGES=false PAPERLESS_OCR_OUTPUT_TYPE=pdf
fi
source "$(dirname "$0")/endpoint.sh"
if [[ $engine = leaf ]]; then test ! -e ".lab/$group.sqlite"; fi
if [[ $engine = ngx || $group = s4 ]]; then begin_service; fi
if [[ $group = s4 ]]; then
    python3 probe.py "$engine" &
    pid=$!
fi
status=0
./run ingest "$group" "$engine" "${BENCH_SLICE:-all}" || status=$?
if [[ $group = s4 ]]; then
    kill -TERM "$pid"
    wait "$pid"
fi
if [[ $status -ne 0 ]]; then exit "$status"; fi
sleep 1
