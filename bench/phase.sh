set -eu
. bench/env.sh
case $1 in
queue)
    cd "$LAB/release/src"
    exec python manage.py document_consumer --skip-checks --oneshot "$LAB/feed" >"$T/feed.log" 2>&1 ;;
count)
    curl -fsS -u "leafbench:$PAPERLESS_SECRET_KEY" "$BASE/api/documents/?query=maintenance&page_size=1" | jq '.count' >.lab/count ;;
size)
    du -sk "$T" "$T"/{data,media} "$T"/data/{index,db.sqlite3} ;;
esac
