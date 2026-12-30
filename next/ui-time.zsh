#!/bin/zsh -f
set -euo pipefail
zmodload zsh/datetime
typeset -F 9 start=$EPOCHREALTIME
bash "${0:h}/interactive.sh" "$1" | while IFS= read -r event;do
    if [[ $event == leaf_ready || $event == browser_ready_ns* ]];then
        printf 'usable_ns %.0f\n' $((1000000000 * (EPOCHREALTIME - start)))
    fi
    print -r -- "$event"
done
