#!/bin/bash
set -euo pipefail
{
    date -u
    for f in ../Leafmark run bench/run;do
        file "$f"
        shasum -a 256 "$f"
    done
    otool -L ../Leafmark
    grep 'lm_' ../app/main.blood | sed -E 's/.*"(lm_[A-Za-z_]+)".*/\1/' |sort >.lab/required
    nm -gU ../Leafmark |awk '/ _lm_/ {sub(/^_/,"",$3);print $3}'|sort >.lab/exports
    echo "Blood service symbols"
    wc -l .lab/required .lab/exports
    comm -23 .lab/required .lab/exports >.lab/missing
    cat .lab/missing
    diff -q .lab/missing <(printf "lm_capture\nlm_inject\nlm_press\n")
    echo 'Product digests against final build'
    grep -E '  \.\./(Leafmark|app/)' evidence/versions.txt |shasum -a 256 -c -
    shasum -a 256 .lab/{ref.tgz,official.tar.xz,financebench.tgz,paperrust.tgz,invoices/.lab/truth.csv}
    shasum -a 256 bench/*.blood driver/*.blood
    wc -l ../app/*.blood ../app/*.m ../app/*.h
    echo 'Loopback hosts'
    grep -hE '127\.0\.0\.1|--port ' bench/start.sh bridge.py
} >evidence/audit.txt
du -sk ../Leafmark .lab/release .lab/paperless-ngx-3.6.3/.venv .lab/tools >evidence/installed.txt
