#!/bin/bash
set -euo pipefail
# Timed phases are separate lock acquisitions. Start each stack on its own.
watch_run() {
  local name=$1
  shift
  python3 bench/watch.py "$name" "$@" >"evidence/$name.log" 2>&1
}
case "${1:-}" in
upstream)
  test ! -e .lab/up/pids
  python3 bench/watch.py upstream bench/run ingest >evidence/up.log 2>&1
  grep -q ' 10000$' evidence/up.log ;;
bulk)
  test ! -e .lab/base.sqlite
  watch_run "${2:-bulk}" bench/run bulk
  grep -q '^10000 documents$' .lab/local.count
  du -sk .lab/base.sqlite >"evidence/${2:-bulk}.size" ;;
queries)
  for round in 1 2 3; do
    for id in leaf up; do
      INTERVAL=.12 watch_run "$id$round" bench/run queries "$id" "$round"
      test "$(grep -c '^query ' "evidence/$id$round.log")" = 120
    done
  done ;;
batch)
  awk -F, '$1~/^set\// {print $2}' .lab/truth.csv >.lab/amounts
  python3 bench/watch.py batch ./Leafmark .lab/base.sqlite batch .lab/amounts >evidence/batch.tsv
  test "$(wc -l < evidence/batch.tsv)" -eq 10000 ;;
idle)
  INTERVAL=.15 watch_run ui bash bench/idle.sh leaf
  INTERVAL=.2 watch_run browser bash bench/idle.sh up ;;
delta)
  mv .lab/feed .lab/consumed
  cp -R .lab/delta .lab/feed
  INTERVAL=.05 watch_run delta-leaf bench/run delta leaf
  grep -q '^10100 documents$' .lab/delta.count
  INTERVAL=.2 watch_run delta-up bench/run delta up ;;
*) exit 2 ;;
esac
