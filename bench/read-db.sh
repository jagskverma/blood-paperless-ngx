# Offline checks only. On Darwin a read-only SQLite connection cannot create
# a missing -shm. Use immutable only for a closed database with no live WAL.
read_archive() {
    local file
    file=$(realpath "$1")
    shift
    if [[ -s "$file-wal" ]];then
        sqlite3 -readonly "$file" "$@"
    else
        sqlite3 -readonly "file:$file?immutable=1" "$@"
    fi
}
