#!/bin/bash
set -eu
test ! -e .lab/up/pids
if [[ "$1" = s4 ]]; then
    test ! -e .lab/finance-stack
    mv .lab/up .lab/finance-stack
    if [[ -e .lab/s4-stack ]]; then mv .lab/s4-stack .lab/up; else
        mkdir -p .lab/up/{data,media,inbox,tmp}
        cp .lab/empty.sqlite3 .lab/up/data/db.sqlite3
    fi
else
    test ! -e .lab/s4-stack
    mv .lab/up .lab/s4-stack
    mv .lab/finance-stack .lab/up
fi
