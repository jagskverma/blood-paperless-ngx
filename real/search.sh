#!/bin/bash
set -euo pipefail
group=$1
export PAPERLESS_CONSUMER_DELETE_DUPLICATES=true
export LEAF_MODE=off
if [[ $group = finance ]]; then export ARCHIVE_BIN=${ARCHIVE_BIN:-./Leafmark-nul}; fi
# Fresh query phase, isolated from ingestion. Each client gets a persistent HTTP connection.
source bench/env.sh
bash bench/start.sh
cleanup() {
    for pid in "${leaf:-}" "${ngx:-}" "${bridge:-}"; do
        if [[ -n "$pid" ]]; then kill -TERM "$pid" 2>/dev/null || true; fi
    done
    bash bench/stop.sh
}
trap cleanup EXIT
umask 077
curl -fsS -d "username=leafbench&password=$PAPERLESS_SECRET_KEY" "$BASE/api/token/" | jq -er '"header = \"Authorization: Token "+.token+"\""' > .lab/auth
export LEAF_BENCH_TOKEN=$(openssl rand -hex 32)
python3 bridge.py ".lab/$group.sqlite" >.lab/bridge.log 2>&1 &
bridge=$!
sleep .5
kill -0 "$bridge"
for n in leaf ngx;do
    for r in 1 2 3; do rm -f ".lab/go-$n-$r" ".lab/done-$n-$r"; done
    python3 client.py "$group" "$n" >".lab/client-$n.log" 2>&1 &
    pid=$!
    if [[ $n = leaf ]]; then leaf=$pid; else ngx=$pid; fi
    until grep -q READY ".lab/client-$n.log"; do kill -0 "$pid"; sleep .2; done
done
for r in 1 2 3; do
    for n in leaf ngx; do
        echo "$group $n $r"
        touch ".lab/go-$n-$r"
        until test -e ".lab/done-$n-$r"; do kill -0 "${!n}" || test -e ".lab/done-$n-$r"; sleep .1; done
    done
done
wait "$leaf"; leaf=''
wait "$ngx"; ngx=''
