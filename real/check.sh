#!/bin/bash
set -euo pipefail
# A cleanly closed WAL database may have no -shm. Darwin's read-only shell
# cannot create it. Use immutable mode only after services stop and without WAL.
read_db(){
    local physical
    physical=$(realpath "$db")
    if test ! -s "$physical-wal"; then
        local args=()
        while [[ "$1" != "$db" ]]; do args+=("$1"); shift; done
        shift
        sqlite3 -readonly ${args[@]+"${args[@]}"} "file:$physical?immutable=1" "$@"
    else
        sqlite3 -readonly "$@"
    fi
}
group=$1
engine=$2
stack="${3:-.lab/up}"
if [[ $engine == ngx ]]; then
    db=$stack/data/db.sqlite3
    dir="$PWD/$stack/media/documents/originals"
    read_db -separator $'\t' "$db" "select id,checksum,page_count,length(content),original_filename from documents_document order by id" >evidence/$group-ngx-index.tsv
    (cd "$dir" && shasum -a 256 *.pdf) >evidence/$group-ngx-bytes.txt
    read_db "$db" 'select status,count(*) from documents_paperlesstask group by status; select count(*),sum(page_count),count(distinct checksum),sum(length(content)),count(archive_checksum) from documents_document;pragma quick_check;'
    du -sk "$stack"/{media,data,data/db.sqlite3,data/index,data/log}
else
    db=.lab/$group.sqlite
    read_db -separator $'\t' "$db" "select id,hash,count,sum(length(body)),path from doc join page using(id) group by id order by id" |awk -F '\t' 'BEGIN{OFS=FS}{sub(/^.*\//,"",$5);print}' >evidence/$group-leaf-index.tsv
    read_db "$db" "select count(*),sum(count),count(distinct hash) from doc; select mode,count(*),sum(length(body)) from page group by mode;select count(*) from warning;select count(*) from pending;select count(*),sum(length(bytes)),sum(bytes=readfile(path)) from original join doc using(id);select sum(pgsize) from dbstat where name like 'idx_%';pragma quick_check;"
    du -sk "$(realpath "$db")"
fi
if [[ $group == finance ]]; then files=evidence/filings.sha256; else files=evidence/s4.sha256; fi
cut -d' ' -f1 "$files"|sort -u >.lab/expected
cut -f2 "evidence/$group-$engine-index.tsv"|sort >.lab/observed
diff -q .lab/expected .lab/observed && echo "Complete, unique input digests"
if [[ "$engine" = ngx ]]; then
    cut -d' ' -f1 "evidence/$group-ngx-bytes.txt"|sort >.lab/stored
    diff -q .lab/expected .lab/stored && echo "All originals verified"
fi
