#!/bin/bash
set -eu
if test -f .lab/repeat1/.lab/failed.log;then
    {
        grep 'Archive error' .lab/repeat1/.lab/failed.log |cut -c1-78
        sqlite3 -readonly .lab/repeat1/.lab/failed.sqlite "select count(*) as committed from doc;select count(*) as pending from pending;"
        .lab/inspect .lab/financebench/pdfs/AMERICANEXPRESS_2022_10K.pdf
    } >evidence/annotated-stock-error.txt
fi
