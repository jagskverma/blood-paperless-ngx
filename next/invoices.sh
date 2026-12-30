#!/bin/bash
set -euo pipefail
source bench/read-db.sh
root=$PWD
work=$root/.lab/invoices
case "$1" in
prepare)
    test ! -e "$work"
    mkdir -p "$work"/.lab/up/{data,media,tmp,inbox} evidence/invoices
    ln -s "$root/evidence/invoices" "$work/evidence"
    ln -s "$root/bench" "$work/bench"
    ln -s "$root/../Leafmark" "$work/Leafmark"
    for f in tools paperless-ngx-3.6.3 release secret; do ln -s "$root/.lab/$f" "$work/.lab/$f"; done
    cp .lab/empty.sqlite3 "$work/.lab/up/data/db.sqlite3"
    cd "$work"
    bench/run corpus
    bench/run more
    bench/run scans
    cp .lab/truth.csv evidence/truth.csv
    cp -cR .lab/set .lab/feed ;;
reference)
    cd "$work"
    bash bench/extra.sh auth
    bash bench/repeat.sh upstream
    bash bench/validate.sh >evidence/validation.txt
    bash bench/equality.sh upstream >evidence/ngx-originals.txt ;;
paired)
    cd "$work"
    for i in 1 2 3; do
        bash bench/repeat.sh bulk "leaf-bulk$i"
        if [[ $i != 3 ]];then mv .lab/base.sqlite ".lab/first$i.sqlite"; fi
    done
    bash bench/equality.sh .lab/base.sqlite >evidence/leaf-originals.txt
    (cd "$root" && bash interfaces.sh)
    bash bench/repeat.sh batch
    bash bench/repeat.sh queries
    (cd "$root" && python3 bench/watch.py sweep bash sweep.sh >evidence/invoices/sweep.log 2>&1)
    bash bench/repeat.sh delta
    bash bench/increments.sh
    python3 bench/watch.py vision ./Leafmark .lab/ocr.sqlite import .lab/scans >evidence/vision.log 2>&1
    python3 bench/watch.py tesseract bash bench/extra.sh ocr >evidence/tesseract.log 2>&1
    ./Leafmark .lab/base.sqlite import .lab/duplicates --digital >evidence/leaf-duplicates.log
    bash bench/dedup.sh
    read_archive .lab/ocr.sqlite "select title,num,mode,substr(body,instr(body,'USD'),13) from doc join page using(id)" >evidence/ocr-leaf.txt
    bash bench/check-local.sh .lab/base.sqlite >evidence/validation-leaf.txt ;;
*) exit 2 ;;
esac
