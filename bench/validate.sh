#!/bin/bash
set -euo pipefail
source bench/read-db.sh
source bench/env.sh
read_archive "$T/data/db.sqlite3" <<'SQL'
select 'documents',count(*),'distinct checksums',count(distinct checksum) from documents_document;
select status,count(*) from documents_paperlesstask group by status;
select '2 pages',count(*) from documents_document where page_count=2;
select 'distinct extracted refs',count(distinct substr(content,instr(content,'LM'),8)) from documents_document;
select 'extracted amount',count(*) from documents_document where instr(content,'USD')>0;
pragma integrity_check;
SQL
du -sk "$T"/{data,media} "$T"/data/{db.sqlite3,index,log} "$T"/media/documents/{originals,thumbnails}
