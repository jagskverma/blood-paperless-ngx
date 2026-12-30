#!/bin/bash
set -eu
. bench/env.sh
{
  date -u; uname -msr; sw_vers; sysctl hw.memsize hw.ncpu machdep.cpu.brand_string
  "$BC" -V; shasum -a 256 "$BC" Leafmark .lab/ref.tgz .lab/official.tar.xz .lab/truth.csv
  echo 'binaries'; otool -L Leafmark
  python -V; uv --version; redis-server --version; sqlite3 --version; tesseract --version | head -1
  pdftotext -v 2>&1; gs --version
  echo 'disk allocated KiB'
  du -sk Leafmark .lab/release .lab/tools "$REF/.venv" .lab/empty.sqlite3 .lab/set
  echo 'Logical bytes originals'
  find .lab/set -name '*.pdf' -exec stat -f %z {} + | awk '{sum+=$1}END{print sum}'
  echo 'load'; uptime
} >evidence/inventory.txt
