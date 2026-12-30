#!/bin/bash
# Offline validation. The two SQLite files are read-only.
set -euo pipefail
source bench/read-db.sh
if [ "$1" = upstream ]; then
  read_archive .lab/up/data/db.sqlite3 <<'SQL'
CREATE TEMP TABLE truth(path,amount,page,ref,duplicate);
.mode csv
.import --skip 1 .lab/truth.csv truth
CREATE INDEX temp.byRef ON truth(ref);
SELECT 'Paperless-ngx',count(*),sum(instr(d.content,t.amount)>0),sum(readfile('.lab/up/media/documents/originals/'||d.filename)=readfile('.lab/'||t.path)) FROM documents_document d JOIN truth t ON substr(d.content,instr(d.content,'LM'),8)=t.ref WHERE t.path LIKE 'set/%';
SQL
else
  read_archive "$1" <<'SQL'
CREATE TEMP TABLE truth(path,amount,page,ref,duplicate);
.mode csv
.import --skip 1 .lab/truth.csv truth
CREATE INDEX temp.byRef ON truth(ref);
SELECT 'Leafmark',count(*),sum(instr(p.body,t.amount)>0),sum(o.bytes=readfile('.lab/'||t.path)) FROM page p JOIN original o USING(id) JOIN truth t ON substr(p.body,instr(p.body,'LM'),8)=t.ref WHERE t.path LIKE 'set/%' AND p.num=cast(t.page AS INTEGER);
SQL
fi
