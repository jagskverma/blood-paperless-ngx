#!/bin/bash
set -eu
for trial in old2 new2 old3 new3; do
  mkdir -p ".lab/$trial/.lab"
  test ! -e ".lab/$trial/.lab/set"
  cp -cR .lab/set ".lab/$trial/.lab/set"
done
