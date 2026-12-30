#!/bin/bash
# One representative pass to inspect query plans and quality before the frozen rerun.
set -euo pipefail
bin=$1
db=$2
name=$3
out=.lab/$name
mkdir -p "$out/evidence"
cp evidence/{truth.tsv,filings.sha256} "$out/evidence/"
cp ../real/evidence/matched/finance-ngx-{index,1,2,3}.tsv "$out/evidence/"
# Compare by digest against the previously scored reference results, for development only.
sqlite3 -readonly "$db" -separator $'\t' 'select id,hash from doc' >"$out/evidence/finance-leaf-index.tsv"
python3 - "$bin" "$db" "$out" <<'PY'
import time,subprocess,sys
bin,db,out=sys.argv[1:]
with open(out+'/evidence/finance-leaf-1.tsv','w') as log:
    queries=open('.lab/probes.tsv').read().splitlines()
    for line in open(out+'/evidence/finance-ngx-1.tsv'):
        i=int(line.split()[0])
        q=queries[i].split('\t')[4]
        t=time.perf_counter_ns()
        rows=subprocess.check_output([bin,db,'search',q],text=True)
        elapsed=time.perf_counter_ns()-t
        ids={}
        for r in rows.splitlines():
            d,n,*_=r.split('\t')
            ids.setdefault(d,n)
        print(i,elapsed,200,','.join(list(ids)[:5]) or '-',','.join(list(ids.values())[:5]) or '-',sep='\t',file=log,flush=True)
PY
# Use a single actual pass. Only display that pass. No trial data from here enters the report.
cd "$out"
../../run report single
