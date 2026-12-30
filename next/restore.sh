#!/bin/bash
# Restore the serial pre-fix sources only in a new comparison directory.
set -euo pipefail
dst=${1:-.lab/old-app}
mkdir "$dst"
for f in archive.blood main.blood search.blood tests.blood window.blood platform.m window.h package.blood;do
    cp "../app/$f" "$dst/"
done
patch -d "$dst" -p0 <ranking.patch
patch -d "$dst" -p0 <previous.patch
