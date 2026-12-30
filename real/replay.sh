#!/bin/bash
set -euo pipefail
root=$PWD
mkdir -p .lab
temp=$(mktemp -d "$root/.lab/replay.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
./run resources >"$temp/resources.csv"
diff -q evidence/resources.csv "$temp/resources.csv"
for folder in evidence evidence/matched;do
    mkdir -p "$temp/evidence"
    cp "$folder"/{truth.tsv,filings.sha256,finance-*.tsv} "$temp/evidence/"
    (cd "$temp" && "$root/run" report >summary.csv)
    diff -q "$temp/summary.csv" "$folder/summary.csv"
    diff -q "$temp/evidence/scores.csv" "$folder/scores.csv"
done
echo 'All summaries and per-probe scores reproduce.'
