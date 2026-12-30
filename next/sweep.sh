#!/bin/bash
set -euo pipefail
root=$PWD
./run cases >evidence/invoices/cases.tsv
cd .lab/invoices
source bench/read-db.sh
source bench/env.sh
[[ -e .lab/paperrust ]] || ln -s "$root/.lab/paperrust" .lab/paperrust
# The maps come from the databases whose originals and references were verified independently.
read_archive .lab/base.sqlite -separator $'\t' "select id,substr(body,instr(body,'LM'),8) from page where num=1 order by id" >evidence/map-leaf.tsv
read_archive .lab/up/data/db.sqlite3 -separator $'\t' "select id,substr(content,instr(content,'LM'),8) from documents_document order by id" >evidence/map-ngx.tsv
for engine in leaf ngx; do test "$(wc -l <"evidence/map-$engine.tsv")" -eq 10000; done
bash bench/start.sh
trap 'if [[ -n "${pid:-}" ]];then kill -TERM "$pid" || true; fi; bash bench/stop.sh' EXIT
export LEAF_BENCH_TOKEN=$(openssl rand -hex 32)
export ARCHIVE_BIN="$root/../Leafmark"
python3 "$root/bridge.py" .lab/base.sqlite >.lab/bridge.log 2>&1 &
pid=$!
sleep .4
kill -0 "$pid"
python3 "$root/sweep.py"
(cd "$root" && ./run sweep >evidence/invoices/sweep.csv)
