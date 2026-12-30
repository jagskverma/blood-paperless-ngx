#!/bin/bash
set -euo pipefail
root=$PWD
mkdir -p .lab
work=$(mktemp -d "$root/.lab/invoice-report.XXXXXXXX")
trap 'rm -f "$work/evidence"; rmdir "$work"' EXIT
ln -s "$root/evidence/invoices" "$work/evidence"
(cd "$work" && "$root/bench/run" report) |grep -v 'excluding_driver samples=0' >evidence/invoices/summary.txt
./run interfaces >evidence/invoices/interfaces.csv
