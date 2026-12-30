#!/bin/bash
set -euo pipefail
for port in 18639 18640 18641; do if lsof -nP -iTCP:$port -sTCP:LISTEN; then exit 2; fi; done
bash reference.sh
bash versions.sh
python3 bench/watch.py series bash measure.sh >.lab/measure.log
bash finish.sh
