#!/bin/bash
set -euo pipefail
root=$PWD
mkdir -p .lab
temp=$(mktemp -d "$root/.lab/replay.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
./run resources >"$temp/resources.csv"
diff -q evidence/resources.csv "$temp/resources.csv"
for folder in evidence evidence/matched evidence/blind;do
    if [[ "$folder" = evidence/blind && ! -e "$folder/summary.csv" ]]; then continue; fi
    mkdir -p "$temp/evidence"
    cp "$folder"/{truth.tsv,filings.sha256,finance-*.tsv} "$temp/evidence/"
    (cd "$temp" && "$root/run" report >summary.csv)
    diff -q "$temp/summary.csv" "$folder/summary.csv"
    diff -q "$temp/evidence/scores.csv" "$folder/scores.csv"
done
if [[ -s evidence/invoices/sweep.csv ]]; then
    for task in cases sweep interfaces;do
        if [[ $task = interfaces && ! -e evidence/invoices/interfaces.csv ]];then continue;fi
        out="$task.csv"
        if [[ $task = cases ]];then out=cases.tsv;fi
        ./run "$task" >"$temp/$out"
        diff -q "$temp/$out" "evidence/invoices/$out"
    done
fi
echo 'Saved resource summaries and retrieval scores reproduce.' 
