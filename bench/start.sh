set -eu
. bench/env.sh
cd "$LAB/release/src"
[ ! -s "$T/pids" ] || exit 2
start() {
    label=$1; shift
    "$@" >"$T/$label.log" 2>&1 &
    echo "$! $label" >>"$T/pids"
}
start broker redis-server --port 18639 --bind 127.0.0.1 --dir "$T" --save ""
sleep .12
kill -0 "$!" || exit 2
start api granian --interface asginl --ws --loop uvloop --host 127.0.0.1 --port 18640 paperless.asgi:application
start worker celery --skip-checks --app paperless worker --max-tasks-per-child=500 --loglevel INFO --without-mingle --without-gossip
start consumer python manage.py document_consumer --skip-checks
for i in {1..180}; do
  if grep -q ' ready\.' "$T/worker.log" && grep -q 'Watching' "$T/consumer.log" && curl -sf -u "leafbench:$PAPERLESS_SECRET_KEY" "$BASE/api/documents/?page_size=1" -o "$T/ready.json"; then echo ready; exit 0; fi
  sleep .5
done
exit 1
