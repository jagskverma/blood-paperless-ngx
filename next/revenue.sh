#!/bin/bash
# Source from the blind run after the final timed request, before the stack stops.
page=1
: >evidence/revenue.ids
while :;do
    curl -fsS -K .lab/auth "$BASE/api/documents/?query=revenue&fields=id&page_size=100&page=$page" >.lab/revenue.json
    jq -r '.results[].id' .lab/revenue.json >>evidence/revenue.ids
    if ! jq -e .next .lab/revenue.json >/dev/null;then break;fi
    page=$((page+1))
    test "$page" -lt 12
done
sqlite3 -readonly .lab/finance.sqlite <<'SQL' >evidence/revenue-diff.tsv
.mode tabs
create temp table returned(ref integer);
.import evidence/revenue.ids returned
create temp table mapping(ref integer,digest text,n,chars,filename);
.import evidence/finance-ngx-index.tsv mapping
create temp table compared as
select d.id,d.title,ref in (select ref from returned) as ngx, d.id in (select distinct id from page p where p.rowid in (select rowid from idx where idx match 'revenue')) as leaf,
d.id in (select distinct id from page p where p.rowid in (select rowid from idx where idx match 'revenues')) as plural,
d.id in (select distinct id from page p where p.rowid in (select rowid from idx where idx match 'revenue*')) as prefix
from doc d join mapping m on m.digest=d.hash;
.headers on
select * from compared where leaf!=ngx or prefix!=ngx;
select sum(ngx),sum(leaf),sum(plural),sum(prefix),sum(ngx!=leaf),sum(ngx!=prefix) from compared;
SQL
