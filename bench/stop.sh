set -eu
. bench/env.sh
while read -r pid name; do
 if [ "$name" != broker ]; then kill -TERM "$pid" 2>/dev/null || true; fi
done < "$T/pids"
for i in {1..60}; do
    if ! kill -0 "$(awk '$2=="worker"{print $1}' "$T/pids")" 2>/dev/null; then break; fi
    sleep .5
done
kill -TERM "$(awk '$2=="broker"{print $1}' "$T/pids")" || true
# Redis handles SIGTERM on its next event-loop tick. Wait for our listener to exit.
broker_pid=$(awk '$2=="broker"{print $1}' "$T/pids")
for tick in {1..40}; do
    kill -0 "$broker_pid" 2>/dev/null || break
    sleep .05
done
mv "$T/pids" "$T/last-pids"
