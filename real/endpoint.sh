# Sourced by load.sh and search.sh.
begin_service() {
    if [[ $engine = ngx ]]; then
        source bench/env.sh
        bash bench/start.sh
        trap 'bash bench/stop.sh' EXIT
        umask 077
        curl -fsS -d "username=leafbench&password=$PAPERLESS_SECRET_KEY" "$BASE/api/token/" | jq -er '"header = \"Authorization: Token "+.token+"\""' > .lab/auth
        sleep 2
    else
        export LEAF_BENCH_TOKEN=$(openssl rand -hex 32)
        python3 bridge.py ".lab/$group.sqlite" >.lab/bridge.log 2>&1 &
        local bridge=$!
        trap "kill -TERM $bridge 2>/dev/null || true" EXIT
        sleep .3
        kill -0 "$bridge"
    fi
}
