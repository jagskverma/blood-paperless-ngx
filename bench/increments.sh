#!/bin/bash
set -euo pipefail
for round in 2 3; do
    mv .lab/feed ".lab/consumed$round"
    cp -R ".lab/delta$round" .lab/feed
    INTERVAL=.05 python3 bench/watch.py "delta-leaf$round" bench/run delta leaf "$round" >"evidence/delta-leaf$round.log"
    grep -q "^10${round}00 documents" .lab/delta.count
    INTERVAL=.2 python3 bench/watch.py "delta-up$round" bench/run delta up "$round" >"evidence/delta-up$round.log"
done
