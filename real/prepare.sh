#!/bin/bash
# Run inside real/, on a fresh copy with the stock ../Leafmark executable.
set -euo pipefail
export XDG_CACHE_HOME="$PWD/../.lab/cache"
mkdir -p .lab evidence "$XDG_CACHE_HOME"
test -e bench || ln -s ../bench bench
test ! -e .lab/up
sed '/^uv venv --python/,/^fi$/d; /^bench\/run corpus/,$d' bench/setup.sh >.lab/provision.sh
bash .lab/provision.sh >.lab/setup.log 2>&1
(
  cd .lab
  curl --retry 3 -fsSL https://codeload.github.com/patronus-ai/financebench/tar.gz/cc39aeb4afdf33909ee1412188bf89035950c2eb -o financebench.tgz
  curl --retry 3 -fsSL https://codeload.github.com/paperrust/paperrust/tar.gz/af41551730e880f9547ff5fd22898a000aab4013 -o paperrust.tgz
  shasum -a 256 -c <<'SUM'
e7700be6ece29f855de95e2053d1e152bd99671299e97c489eb46592fd530bea  financebench.tgz
d67948c6199e9fa04b7fe1ffc190e89a9d401a3c92a091f17a406c5306459f03  paperrust.tgz
SUM
  for set in financebench paperrust; do
      mkdir "$set"
      tar -xzf "$set.tgz" --strip-components 1 -C "$set"
  done
  find financebench/pdfs -name '*.pdf' -exec shasum -a 256 {} + >../evidence/filings.sha256
  sed 's@/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf@tools/fonts/DejaVuSans.ttf@' paperrust/tools/bench-arm/gen_docs.py >gen.py
  paperless-ngx-3.6.3/.venv/bin/python gen.py pr
)
bash stage-input.sh
bash prompts.sh
(cd driver && "$BC" test --release && "$BC" build --release -o ../run)
./run prompts
cut -f1-4 .lab/probes.tsv >evidence/truth.tsv
cp -R ../app .lab/candidate
(cd .lab/candidate && patch -p0 < ../../nul.patch && "$BC" build --release -o ../../Leafmark-nul)
bash annotated-stage.sh
bash versions.sh
