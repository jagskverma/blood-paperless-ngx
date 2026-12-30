#!/bin/bash
# Reproduce in a fresh copy. Run from the project root after building both binaries.
set -euo pipefail
umask 077
mkdir -p .lab evidence
test ! -e .lab/up || { echo 'Use a fresh working copy for benchmark setup.'; exit 1; }
cd .lab
curl -fLsS --retry 3 https://codeload.github.com/paperless-ngx/paperless-ngx/tar.gz/refs/tags/v3.6.3 -o ref.tgz
curl -fLsS --retry 3 https://github.com/paperless-ngx/paperless-ngx/releases/download/v3.6.3/paperless-ngx-v3.6.3.tar.xz -o official.tar.xz
shasum -a 256 -c <<'SUM'
607a5a9ba48d24b8aca5beef0ce4ef60f388d10f298fcee7e5839eade76e0e2c  ref.tgz
16a613d8c1d48ab71cb5cb08aed643d16c1c055867c0bd5c00499b90fe277d44  official.tar.xz
SUM
tar -xzf ref.tgz
mkdir release
tar xf official.tar.xz -C release --strip-components 1
(cd paperless-ngx-3.6.3 && uv sync --frozen --no-dev --extra webserver --python 3.13)
curl -fsSL https://micro.mamba.pm/api/micromamba/osx-arm64/latest | tar -xj bin/micromamba
MAMBA_ROOT_PREFIX=$PWD/mamba bin/micromamba create -y -p "$PWD/tools" -c conda-forge poppler=26.12.0 libmagic=5.48 redis-server=8.12.2 ghostscript=10.08.0
uv venv --python 3.13 browser
uv pip install --python browser/bin/python playwright==1.66.1
if [ ! -d "$HOME/Library/Caches/ms-playwright/chromium_headless_shell-1228" ]; then
    PLAYWRIGHT_BROWSERS_PATH="$PWD/browsers" browser/bin/playwright install chromium --only-shell
fi
openssl rand -hex 40 >secret
echo leafbench >user
cd ..
source bench/env.sh
mkdir -p "$T"/{data,media,inbox,tmp}
(cd "$REF/src" && python manage.py migrate --noinput && DJANGO_SUPERUSER_PASSWORD="$PAPERLESS_SECRET_KEY" python manage.py createsuperuser --noinput --username leafbench --email archive@example.invalid)
cp "$T/data/db.sqlite3" "$LAB/empty.sqlite3"
bench/run corpus
bench/run scans
cp -R .lab/set .lab/feed
