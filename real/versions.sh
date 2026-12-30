#!/bin/bash
set -eu
{
    date
    sw_vers
    sysctl hw.model hw.memsize hw.ncpu machdep.cpu.brand_string
    "$BC" version
    .lab/paperless-ngx-3.6.3/.venv/bin/python --version
    .lab/paperless-ngx-3.6.3/.venv/bin/python -c 'import importlib.metadata as m, sqlite3;print("SQLite",sqlite3.sqlite_version); print([(x,m.version(x)) for x in ("granian","celery","Pillow","ocrmypdf","django","tantivy")])'
    .lab/tools/bin/pdfinfo -v 2>&1 |head -1
    .lab/tools/bin/redis-server --version
    tesseract --version |head -2
    tesseract --list-langs
    python3 --version
    sqlite3 --version
    shasum -a256 ../Leafmark Leafmark-nul ../app/*.blood ../app/platform.m nul.patch .lab/tools/fonts/DejaVuSans.ttf
} >evidence/versions.txt
