#!/bin/bash
set -euo pipefail
root=$PWD
cd .lab/invoices
for i in 1 2 3; do
    for name in ui browser;do
        INTERVAL=.12 python3 bench/watch.py "$name$i" zsh -f "$root/ui-time.zsh" "$name" >"evidence/$name$i.log" 2>&1
        grep -Eq 'leaf_ready|browser_ready_ns' "evidence/$name$i.log"
    done
done
python3 bench/roles.py evidence/{ui,browser}?.rss
