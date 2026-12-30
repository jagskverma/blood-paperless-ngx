set -eu
if [ "$1" = up ]; then
    bash bench/start.sh
    trap 'bash bench/stop.sh' EXIT
    sleep 5
    .lab/browser/bin/python bench/browser.py
else
    ./Leafmark .lab/base.sqlite ui >.lab/ui.ready &
    pid=$!
    trap 'kill -TERM "$pid" || true' EXIT
    for i in {1..150}; do
        if grep -q Ready .lab/ui.ready; then echo ready; break; fi
        sleep .05
    done
    sleep 7
fi
