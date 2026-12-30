#!/bin/bash
set -euo pipefail
source bench/read-db.sh
read_archive "$1" <<'SQL'
select 'documents',count(*),'distinct hashes',count(distinct hash) from doc;
select 'originals',count(*),'bytes',sum(length(bytes)) from original;
select 'pages',mode,count(*) from page group by mode;
select 'skips',count(*) from warning;
select 'pending',count(*) from pending;
select 'integrity',* from pragma_integrity_check;
select 'allocated',page_count*page_size from pragma_page_count,pragma_page_size;
select name,sum(pgsize) as bytes from dbstat group by name order by 2 desc;
SQL
