#!/bin/bash
# Extra digital-only pairs. Each has a private cwd and a fresh archive.
set -euo pipefail
root=$PWD
for step in old2 new2 old3 new3; do
  cd "$root"
  mkdir -p ".lab/$step/.lab"
  cd ".lab/$step"
  ln -s "$root/evidence" evidence
  if [[ $step = old* ]]; then ln -s "$root/.lab/first" Leafmark; else ln -s "$root/Leafmark" Leafmark; fi
  python3 "$root/bench/watch.py" "$step" "$root/bench/run" bulk >"evidence/$step.log"
  grep -q '^10000 documents$' .lab/local.count
  du -sk .lab/base.sqlite >"evidence/$step.size"
done
