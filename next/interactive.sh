#!/bin/bash
# Run in scratch invoices directory under watch.py. Print an event at first visible record.
set -euo pipefail
if [[ $1 = browser ]];then
    bash bench/start.sh
    trap 'bash bench/stop.sh' EXIT
    .lab/browser/bin/python bench/browser.py
else
    ./Leafmark .lab/base.sqlite ui >.lab/ui.ready &
    pid=$!
    trap 'kill -TERM "$pid" 2>/dev/null || true' EXIT
    for tick in {1..600}; do
        if grep -q Ready .lab/ui.ready;then
            echo leaf_ready
            sleep 7
            exit 0
        fi
        sleep .01
    done
    exit 2
fi
